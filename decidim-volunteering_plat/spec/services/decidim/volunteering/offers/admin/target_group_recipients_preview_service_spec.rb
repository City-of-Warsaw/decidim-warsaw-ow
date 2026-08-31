# frozen_string_literal: true

require "spec_helper"

module Decidim::Volunteering::Offers::Admin
  describe TargetGroupRecipientsPreviewService do
    let(:organization) { create(:organization, available_locales: [:pl, :en]) }
    let(:institution) { create(:institution, :confirmed, organization: organization) }
    let(:offer) { create(:offer, organization: organization, institution: institution, status: :active, positions_enabled: true) }
    let(:volunteer) { create(:user, :confirmed, organization: organization) }
    let!(:application) do
      Decidim::Volunteering::Offers::OfferApplication.create!(
        offer: offer,
        user: volunteer,
        application_type: "individual",
        application_status: "accepted",
        first_name: "Jan",
        last_name: "Kowalski"
      )
    end
    let!(:position) do
      Decidim::Volunteering::Position.create!(
        offer: offer,
        title: { en: "Coordinator", pl: "Koordynator" }
      )
    end
    let!(:second_position) do
      Decidim::Volunteering::Position.create!(
        offer: offer,
        title: { en: "Logistics", pl: "Logistyka" }
      )
    end

    around do |example|
      I18n.with_locale(:pl) { example.run }
    end

    describe ".call" do
      context "when context is repository_share and share is none" do
        let(:params) { { share: "none" } }

        it "returns zero count and none messages" do
          result = described_class.call(offer: offer, context: "repository_share", params: params)

          expect(result[:context]).to eq("repository_share")
          expect(result[:share]).to eq("none")
          expect(result[:state]).to eq("ready")
          expect(result[:count]).to eq(0)
          expect(result[:title]).to eq("Odbiorcy: brak")
          expect(result[:description]).to eq("Element nie będzie widoczny dla wolontariuszy.")
          expect(result[:details]).to be_nil
        end
      end

      context "when context is repository_share and share is all" do
        let(:params) { { share: "all" } }

        it "returns structured scope details" do
          result = described_class.call(offer: offer, context: "repository_share", params: params)

          expect(result[:state]).to eq("ready")
          expect(result[:count]).to eq(1)
          expect(result[:title]).to eq("Odbiorcy: 1 osoba")
          expect(result[:description]).to be_nil
          expect(result[:details][:sections]).to eq([
            {
              heading: "Zakres:",
              items: ["osoby w statusie: Przyjęty"]
            }
          ])
          expect(result[:details][:footer]).to eq(
            "Jeśli ktoś później spełni te warunki, dostęp pojawi się automatycznie."
          )
        end

        context "when nobody matches" do
          before { application.update!(application_status: "rejected") }

          it "returns the empty recipients warning" do
            result = described_class.call(offer: offer, context: "repository_share", params: params)

            expect(result[:state]).to eq("empty")
            expect(result[:count]).to eq(0)
            expect(result[:title]).to eq("Odbiorcy: brak")
            expect(result[:title]).not_to include("0 osób")
          end
        end
      end

      context "when context is repository_share, share is narrow and criteria are empty" do
        let(:params) do
          {
            share: "narrow",
            position_ids: [],
            task_team_ids: [],
            offer_tag_ids: []
          }
        end

        it "returns zero count and select criteria message" do
          result = described_class.call(offer: offer, context: "repository_share", params: params)

          expect(result[:state]).to eq("criteria_required")
          expect(result[:count]).to eq(0)
          expect(result[:description]).to eq(
            "Wybierz co najmniej jedno stanowisko, zespół zadaniowy lub tag, aby zobaczyć liczbę odbiorców."
          )
          expect(result[:details]).to be_nil
        end
      end

      context "when context is repository_share and share is narrow with position criteria" do
        before do
          Decidim::Volunteering::Offers::OfferApplicationPosition.create!(
            application: application,
            position: position
          )
        end

        let(:params) do
          {
            share: "narrow",
            position_ids: [position.id, second_position.id],
            task_team_ids: [],
            offer_tag_ids: []
          }
        end

        it "returns matching recipients count and structured additional conditions" do
          result = described_class.call(offer: offer, context: "repository_share", params: params)

          expect(result[:state]).to eq("ready")
          expect(result[:count]).to eq(1)
          expect(result[:title]).to eq("Odbiorcy: 1 osoba")
          expect(result[:details][:sections].first).to eq(
            heading: "Zakres:",
            items: ["osoby w statusie: Przyjęty"]
          )
          expect(result[:details][:sections].second).to eq(
            heading: "Dodatkowe warunki:",
            items: ["stanowisko: Koordynator, Logistyka"]
          )
        end
      end

      context "when context is survey and target group is all" do
        let(:params) { { target_group: "all" } }

        it "returns accepted recipients count and scope details" do
          result = described_class.call(offer: offer, context: "survey", params: params)

          expect(result[:context]).to eq("survey")
          expect(result[:target_group]).to eq("all")
          expect(result[:state]).to eq("ready")
          expect(result[:count]).to eq(1)
          expect(result[:title]).to eq("Odbiorcy: 1 osoba")
          expect(result[:details][:sections]).to eq([
            {
              heading: "Zakres:",
              items: ["osoby w statusie: Przyjęty"]
            }
          ])
        end

        context "when nobody matches" do
          before { application.update!(application_status: "rejected") }

          it "returns the empty recipients warning" do
            result = described_class.call(offer: offer, context: "survey", params: params)

            expect(result[:state]).to eq("empty")
            expect(result[:count]).to eq(0)
            expect(result[:title]).to eq("Odbiorcy: brak")
            expect(result[:title]).not_to include("0 osób")
          end
        end
      end

      context "when context is survey, target group is narrow and criteria are empty" do
        let(:params) do
          {
            target_group: "narrow",
            position_ids: [],
            task_team_ids: [],
            offer_tag_ids: []
          }
        end

        it "returns zero count and select criteria message" do
          result = described_class.call(offer: offer, context: "survey", params: params)

          expect(result[:state]).to eq("criteria_required")
          expect(result[:count]).to eq(0)
          expect(result[:title]).to eq("Odbiorcy: wybierz kryteria")
          expect(result[:description]).to eq(
            "Wybierz co najmniej jedno stanowisko, zespół zadaniowy lub tag, aby zobaczyć liczbę odbiorców."
          )
          expect(result[:details]).to be_nil
        end
      end

      context "when context is survey and target group is narrow with tag criteria" do
        let!(:offer_tag) do
          Decidim::Volunteering::Offers::OfferTag.create!(
            offer: offer,
            name: "English"
          )
        end

        before do
          Decidim::Volunteering::Offers::OfferApplicationTag.create!(
            offer_application: application,
            offer_tag: offer_tag
          )
        end

        let(:params) do
          {
            target_group: "narrow",
            position_ids: [],
            task_team_ids: [],
            offer_tag_ids: [offer_tag.id]
          }
        end

        it "returns matching recipients count and tag conditions" do
          result = described_class.call(offer: offer, context: "survey", params: params)

          expect(result[:state]).to eq("ready")
          expect(result[:count]).to eq(1)
          expect(result[:details][:sections].second).to eq(
            heading: "Dodatkowe warunki:",
            items: ["tag: English"]
          )
        end
      end

      context "when context is survey and target group is narrow with unmatched criteria" do
        let!(:offer_tag) do
          Decidim::Volunteering::Offers::OfferTag.create!(
            offer: offer,
            name: "English"
          )
        end
        let(:params) do
          {
            target_group: "narrow",
            position_ids: [],
            task_team_ids: [],
            offer_tag_ids: [offer_tag.id]
          }
        end

        it "returns the empty recipients warning" do
          result = described_class.call(offer: offer, context: "survey", params: params)

          expect(result[:state]).to eq("empty")
          expect(result[:count]).to eq(0)
          expect(result[:title]).to eq("Odbiorcy: brak")
          expect(result[:title]).not_to include("0 osób")
        end
      end

      context "when context is offer_event and target group is all" do
        let(:params) { { target_group: "all" } }

        it "returns eligible recipients count and scope details for both statuses" do
          result = described_class.call(offer: offer, context: "offer_event", params: params)

          expect(result[:context]).to eq("offer_event")
          expect(result[:target_group]).to eq("all")
          expect(result[:state]).to eq("ready")
          expect(result[:count]).to eq(1)
          expect(result[:title]).to eq("Odbiorcy: 1 osoba")
          expect(result[:details][:sections]).to eq([
            {
              heading: "Zakres:",
              items: ["osoby w statusie: Przyjęty, W trakcie rekrutacji"]
            }
          ])
          expect(result[:details][:footer]).to eq(
            "Jeśli ktoś później spełni te warunki, dostęp pojawi się automatycznie."
          )
        end

        context "when nobody matches" do
          before { application.update!(application_status: "rejected") }

          it "returns the empty recipients warning" do
            result = described_class.call(offer: offer, context: "offer_event", params: params)

            expect(result[:state]).to eq("empty")
            expect(result[:count]).to eq(0)
            expect(result[:title]).to eq("Odbiorcy: brak")
            expect(result[:title]).not_to include("0 osób")
          end
        end
      end

      context "when context is offer_event, target group is narrow and criteria are empty" do
        let(:params) do
          {
            target_group: "narrow",
            allowed_application_statuses: [],
            position_ids: [],
            task_team_ids: [],
            offer_tag_ids: []
          }
        end

        it "returns zero count and select criteria message" do
          result = described_class.call(offer: offer, context: "offer_event", params: params)

          expect(result[:state]).to eq("criteria_required")
          expect(result[:count]).to eq(0)
          expect(result[:title]).to eq("Odbiorcy: wybierz kryteria")
          expect(result[:description]).to eq(
            "Wybierz co najmniej jeden status, stanowisko, zespół zadaniowy lub tag, aby zobaczyć liczbę odbiorców."
          )
          expect(result[:details]).to be_nil
        end
      end

      context "when context is offer_event and target group is narrow with status and position criteria" do
        before do
          Decidim::Volunteering::Offers::OfferApplicationPosition.create!(
            application: application,
            position: position
          )
        end

        let(:params) do
          {
            target_group: "narrow",
            allowed_application_statuses: ["accepted"],
            position_ids: [position.id],
            task_team_ids: [],
            offer_tag_ids: []
          }
        end

        it "returns matching recipients count and structured conditions" do
          result = described_class.call(offer: offer, context: "offer_event", params: params)

          expect(result[:state]).to eq("ready")
          expect(result[:count]).to eq(1)
          expect(result[:details][:sections].first).to eq(
            heading: "Zakres:",
            items: ["osoby w statusie: Przyjęty"]
          )
          expect(result[:details][:sections].second).to eq(
            heading: "Dodatkowe warunki:",
            items: ["stanowisko: Koordynator"]
          )
        end
      end

      context "when context is repository_inherited_share" do
        let(:admin) { create(:user, :confirmed, organization: organization) }
        let!(:task_team) do
          Decidim::Volunteering::Offers::OfferTaskTeam.create!(
            offer: offer,
            name: "Zaplecze"
          )
        end

        def create_catalog(name:, share:)
          Decidim::Volunteering::Offers::OfferCatalog.create!(
            name: name,
            offer: offer,
            user: admin,
            share: share
          )
        end

        context "when share is none" do
          let(:catalog) do
            create_catalog(
              name: "Szkolenia",
              share: {
                "share" => "none",
                "position_ids" => [],
                "task_team_ids" => [],
                "offer_tag_ids" => []
              }
            )
          end
          let(:params) { { catalog_id: catalog.id } }

          it "returns catalog title and none access description" do
            result = described_class.call(offer: offer, context: "repository_inherited_share", params: params)

            expect(result[:context]).to eq("repository_inherited_share")
            expect(result[:state]).to eq("ready")
            expect(result[:count]).to eq(0)
            expect(result[:title]).to eq("Ustawienia dziedziczone z katalogu „Szkolenia”")
            expect(result[:description]).to eq("Dostęp: brak")
            expect(result[:details]).to be_nil
          end
        end

        context "when share is all" do
          let(:catalog) do
            create_catalog(
              name: "Szkolenia",
              share: {
                "share" => "all",
                "position_ids" => [],
                "task_team_ids" => [],
                "offer_tag_ids" => []
              }
            )
          end
          let(:params) { { catalog_id: catalog.id } }

          it "returns catalog title and access count without dimensions" do
            result = described_class.call(offer: offer, context: "repository_inherited_share", params: params)

            expect(result[:state]).to eq("ready")
            expect(result[:count]).to eq(1)
            expect(result[:title]).to eq("Ustawienia dziedziczone z katalogu „Szkolenia”")
            expect(result[:description]).to eq("Dostęp: 1 osoba")
            expect(result[:details]).to be_nil
          end
        end

        context "when share is narrow with positions and task team" do
          let(:catalog) do
            create_catalog(
              name: "Szkolenia",
              share: {
                "share" => "narrow",
                "position_ids" => [position.id, second_position.id],
                "task_team_ids" => [task_team.id],
                "offer_tag_ids" => []
              }
            )
          end
          let(:params) { { catalog_id: catalog.id } }

          before do
            Decidim::Volunteering::Offers::OfferApplicationPosition.create!(
              application: application,
              position: position
            )
            Decidim::Volunteering::Offers::OfferTaskTeamMember.create!(
              application: application,
              offer_task_team: task_team,
              user: volunteer
            )
          end

          it "returns compact access summary with or-joined dimension names" do
            result = described_class.call(offer: offer, context: "repository_inherited_share", params: params)

            expect(result[:state]).to eq("ready")
            expect(result[:count]).to eq(1)
            expect(result[:title]).to eq("Ustawienia dziedziczone z katalogu „Szkolenia”")
            expect(result[:description]).to eq(
              "Dostęp: 1 osoba, stanowisko: Koordynator lub Logistyka, zespół: Zaplecze"
            )
            expect(result[:details]).to be_nil
          end
        end

        context "when share is narrow with tags" do
          let!(:offer_tag) do
            Decidim::Volunteering::Offers::OfferTag.create!(
              offer: offer,
              name: "English"
            )
          end
          let(:catalog) do
            create_catalog(
              name: "Materiały",
              share: {
                "share" => "narrow",
                "position_ids" => [],
                "task_team_ids" => [],
                "offer_tag_ids" => [offer_tag.id]
              }
            )
          end
          let(:params) { { catalog_id: catalog.id } }

          before do
            Decidim::Volunteering::Offers::OfferApplicationTag.create!(
              offer_application: application,
              offer_tag: offer_tag
            )
          end

          it "includes tags in the compact access summary" do
            result = described_class.call(offer: offer, context: "repository_inherited_share", params: params)

            expect(result[:state]).to eq("ready")
            expect(result[:count]).to eq(1)
            expect(result[:description]).to eq("Dostęp: 1 osoba, tag: English")
          end
        end

        context "when catalog_id does not belong to the offer" do
          let(:other_offer) { create(:offer, organization: organization, institution: institution, status: :active) }
          let(:foreign_catalog) do
            Decidim::Volunteering::Offers::OfferCatalog.create!(
              name: "Secret",
              offer: other_offer,
              user: admin,
              share: { "share" => "all" }
            )
          end
          let(:params) { { catalog_id: foreign_catalog.id } }

          it "does not leak catalog data" do
            result = described_class.call(offer: offer, context: "repository_inherited_share", params: params)

            expect(result[:state]).to eq("ready")
            expect(result[:count]).to eq(0)
            expect(result[:title]).to eq("")
            expect(result[:description]).to eq("")
            expect(result[:details]).to be_nil
          end
        end
      end

      context "when context is unknown" do
        it "raises an error" do
          expect do
            described_class.call(offer: offer, context: "unknown", params: {})
          end.to raise_error(TargetGroupRecipientsPreviewService::UnknownContextError)
        end
      end
    end
  end
end
