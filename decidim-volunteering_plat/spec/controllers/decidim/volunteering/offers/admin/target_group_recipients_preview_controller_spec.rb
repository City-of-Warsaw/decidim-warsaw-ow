# frozen_string_literal: true

require "spec_helper"

module Decidim
  module Volunteering
    module Offers
      module Admin
        describe TargetGroupRecipientsPreviewController do
          routes { Decidim::Volunteering::Offers::AdminEngine.routes }

          let(:organization) { create(:organization) }
          let(:institution) { create(:institution, :confirmed, organization: organization) }
          let(:offer) do
            create(
              :offer,
              organization: organization,
              institution: institution,
              status: :active,
              modules: %w[document_register calendars]
            )
          end
          let(:current_user) { create(:user, :admin, :confirmed, :admin_terms_accepted, organization: organization) }

          before do
            request.env["decidim.current_organization"] = organization
            sign_in current_user
          end

          describe "GET #show" do
            let!(:volunteer) { create(:user, :confirmed, organization: organization) }

            before do
              Decidim::Volunteering::Offers::OfferApplication.create!(
                offer: offer,
                user: volunteer,
                application_type: "individual",
                application_status: "accepted",
                first_name: "Jan",
                last_name: "Kowalski"
              )
            end

            it "returns recipients preview as JSON for repository_share context" do
              get :show, params: { offer_id: offer.id, context: "repository_share", share: "all" }, format: :json

              expect(response).to have_http_status(:ok)

              body = response.parsed_body
              expect(body["context"]).to eq("repository_share")
              expect(body["share"]).to eq("all")
              expect(body["state"]).to eq("ready")
              expect(body["count"]).to eq(1)
              expect(body["title"]).to be_present
              expect(body["details"]["sections"]).to be_present
              expect(body["details"]["footer"]).to be_present
            end

            it "returns recipients preview as JSON for survey context" do
              get :show, params: { offer_id: offer.id, context: "survey", target_group: "all" }, format: :json

              expect(response).to have_http_status(:ok)

              body = response.parsed_body
              expect(body["context"]).to eq("survey")
              expect(body["target_group"]).to eq("all")
              expect(body["count"]).to eq(1)
              expect(body["title"]).to be_present
              expect(body["details"]["sections"]).to be_present
            end

            it "returns recipients preview as JSON for offer_event context" do
              get :show, params: { offer_id: offer.id, context: "offer_event", target_group: "all" }, format: :json

              expect(response).to have_http_status(:ok)

              body = response.parsed_body
              expect(body["context"]).to eq("offer_event")
              expect(body["target_group"]).to eq("all")
              expect(body["count"]).to eq(1)
              expect(body["title"]).to be_present
              expect(body["details"]["sections"]).to be_present
            end

            it "returns none preview as JSON" do
              get :show, params: { offer_id: offer.id, context: "repository_share", share: "none" }, format: :json

              expect(response).to have_http_status(:ok)

              body = response.parsed_body
              expect(body["share"]).to eq("none")
              expect(body["count"]).to eq(0)
            end

            it "returns inherited catalog share preview as JSON" do
              catalog = Decidim::Volunteering::Offers::OfferCatalog.create!(
                name: "Szkolenia",
                offer: offer,
                user: current_user,
                share: {
                  "share" => "all",
                  "position_ids" => [],
                  "task_team_ids" => [],
                  "offer_tag_ids" => []
                }
              )

              get :show, params: {
                offer_id: offer.id,
                context: "repository_inherited_share",
                catalog_id: catalog.id
              }, format: :json

              expect(response).to have_http_status(:ok)

              body = response.parsed_body
              expect(body["context"]).to eq("repository_inherited_share")
              expect(body["state"]).to eq("ready")
              expect(body["count"]).to eq(1)
              expect(body["title"]).to include("Szkolenia")
              expect(body["description"]).to be_present
              expect(body["details"]).to be_nil
            end

            it "does not leak a catalog from another offer" do
              other_offer = create(
                :offer,
                organization: organization,
                institution: institution,
                status: :active,
                modules: %w[document_register calendars]
              )
              foreign_catalog = Decidim::Volunteering::Offers::OfferCatalog.create!(
                name: "Secret",
                offer: other_offer,
                user: current_user,
                share: { "share" => "all" }
              )

              get :show, params: {
                offer_id: offer.id,
                context: "repository_inherited_share",
                catalog_id: foreign_catalog.id
              }, format: :json

              expect(response).to have_http_status(:ok)

              body = response.parsed_body
              expect(body["title"]).to eq("")
              expect(body["description"]).to eq("")
              expect(body["count"]).to eq(0)
            end

            context "when user lacks permissions" do
              let(:current_user) { create(:user, :confirmed, organization: organization) }

              it "redirects unauthorized users" do
                get :show, params: { offer_id: offer.id, context: "repository_share", share: "all" }, format: :json

                expect(response).to have_http_status(:found)
              end
            end

            context "when context is unknown" do
              it "returns not found" do
                expect do
                  get :show, params: { offer_id: offer.id, context: "unknown", share: "all" }, format: :json
                end.to raise_error(TargetGroupRecipientsPreviewService::UnknownContextError)
              end
            end
          end
        end
      end
    end
  end
end
