# frozen_string_literal: true

require "spec_helper"

module Decidim
  module Volunteering
    module Offers
      module Admin
        describe PositionsController do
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
          let!(:position) do
            Decidim::Volunteering::Position.create!(
              offer: offer,
              title: { en: "Coordinator", pl: "Koordynator" }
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
          let!(:application_position) do
            Decidim::Volunteering::Offers::OfferApplicationPosition.create!(
              application: application,
              position: position
            )
          end

          before do
            allow_any_instance_of(Decidim::Volunteering::Offer).to receive(:geocode)
            request.env["decidim.current_organization"] = organization
            sign_in current_user
          end

          describe "POST #send_message_to_all" do
            context "when current user is an organizer of the offer institution" do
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

              it "redirects to the message wizard with the position and without statuses" do
                post :send_message_to_all, params: { offer_id: offer.id, id: position.id }

                expect(response).to redirect_to(
                  a_string_including("/offers/#{offer.id}/messages/new")
                )

                location = URI.parse(response.location)
                query = Rack::Utils.parse_nested_query(location.query)

                expect(query["selection_mode"]).to eq("criteria")
                expect(Array(query["position_ids"]).flatten).to eq([position.id.to_s])
                expect(query["application_statuses"]).to be_blank
                expect(query["scope"]).to eq("position")
                expect(query["scope_id"]).to eq(position.id.to_s)
              end
            end

            context "when current user is an admin" do
              let(:current_user) { create(:user, :admin, :confirmed, :admin_terms_accepted, organization: organization) }

              it "denies access" do
                post :send_message_to_all, params: { offer_id: offer.id, id: position.id }

                expect(response).to have_http_status(:found)
                expect(response.location).to eq("http://test.host/admin/")
              end
            end
          end

          describe "POST #send_message_to_selected" do
            context "when current user is an organizer of the offer institution" do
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

              it "redirects to the message wizard in people mode with selected recipients" do
                post :send_message_to_selected, params: {
                  offer_id: offer.id,
                  id: position.id,
                  member_ids: [volunteer.id]
                }

                expect(response).to redirect_to(
                  a_string_including("/offers/#{offer.id}/messages/new")
                )

                location = URI.parse(response.location)
                query = Rack::Utils.parse_nested_query(location.query)

                expect(query["selection_mode"]).to eq("people")
                expect(query["recipient_ids"]).to eq(volunteer.id.to_s)
                expect(query["scope"]).to eq("position")
                expect(query["position_ids"]).to be_nil
                expect(query["tag_ids"]).to be_nil
              end
            end

            context "when current user is an admin" do
              let(:current_user) { create(:user, :admin, :confirmed, :admin_terms_accepted, organization: organization) }

              it "denies access" do
                post :send_message_to_selected, params: {
                  offer_id: offer.id,
                  id: position.id,
                  member_ids: [volunteer.id]
                }

                expect(response).to have_http_status(:found)
                expect(response.location).to eq("http://test.host/admin/")
              end
            end
          end
        end
      end
    end
  end
end
