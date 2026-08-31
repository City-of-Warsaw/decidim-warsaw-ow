# frozen_string_literal: true

require "spec_helper"

module Decidim
  module Volunteering
    module Offers
      module Admin
        describe AcceptedVolunteersController do
          routes { Decidim::Volunteering::Offers::AdminEngine.routes }

          let(:organization) { create(:organization, available_locales: [:en]) }
          let(:institution) { create(:institution, :confirmed, organization: organization) }
          let(:offer) do
            create(
              :offer,
              organization: organization,
              institution: institution,
              status: :active,
              positions_enabled: true
            )
          end
          let(:current_user) do
            create(:user, :confirmed, :admin_terms_accepted, organization: organization, roles: ["vplat_organizer"])
          end
          let!(:organizer_data) do
            Decidim::Volunteering::Accounts::UserAdditionalData.create!(
              user: current_user,
              organization: organization,
              institution: institution,
              first_name: "Org",
              last_name: "Anizer"
            )
          end
          let(:volunteer) { create(:user, :confirmed, organization: organization) }
          let!(:application) do
            Decidim::Volunteering::Offers::OfferApplication.create!(
              offer: offer,
              user: volunteer,
              application_type: "individual",
              application_status: "accepted",
              first_name: "Anna",
              last_name: "Accepted"
            )
          end
          let(:awaiting_volunteer) { create(:user, :confirmed, organization: organization) }
          let!(:awaiting_application) do
            Decidim::Volunteering::Offers::OfferApplication.create!(
              offer: offer,
              user: awaiting_volunteer,
              application_type: "individual",
              application_status: "awaiting",
              first_name: "Bartek",
              last_name: "Awaiting"
            )
          end
          let!(:position) do
            Decidim::Volunteering::Position.create!(
              offer: offer,
              title: { en: "Coordinator", pl: "Koordynator" }
            )
          end
          let!(:tag) do
            Decidim::Volunteering::Offers::OfferTag.create!(
              offer: offer,
              name: "English"
            )
          end

          def redirect_query
            Rack::Utils.parse_nested_query(URI.parse(response.location).query)
          end

          before do
            allow_any_instance_of(Decidim::Volunteering::Offer).to receive(:geocode)
            request.env["decidim.current_organization"] = organization
            sign_in current_user
          end

          describe "POST #send_message_to_all" do
            it "opens the message form in criteria mode when the list is filtered" do
              post :send_message_to_all, params: {
                offer_id: offer.id,
                apply_to_all: "true",
                q: {
                  offer_position: [position.id],
                  offer_tags: [tag.id]
                }
              }

              expect(response).to redirect_to(a_string_including("/offers/#{offer.id}/messages/new"))

              query = redirect_query
              expect(query["selection_mode"]).to eq("criteria")
              expect(Array(query["application_statuses"]).flatten).to eq(["accepted"])
              expect(Array(query["position_ids"]).flatten).to eq([position.id.to_s])
              expect(Array(query["tag_ids"]).flatten).to eq([tag.id.to_s])
              expect(query["recipient_ids"]).to be_blank
              expect(query["return_to"]).to include("accepted_volunteers")
            end

            it "opens the message form in people mode with accepted volunteers when the list is not filtered" do
              post :send_message_to_all, params: {
                offer_id: offer.id,
                apply_to_all: "true"
              }

              expect(response).to redirect_to(a_string_including("/offers/#{offer.id}/messages/new"))

              query = redirect_query
              expect(query["selection_mode"]).to be_blank
              expect(query["recipient_ids"]).to eq(volunteer.id.to_s)
              expect(query["application_statuses"]).to be_blank
              expect(query["return_to"]).to include("accepted_volunteers")
            end
          end
        end
      end
    end
  end
end
