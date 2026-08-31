# frozen_string_literal: true

require "spec_helper"

module Decidim
  module Volunteering
    module Offers
      module Admin
        describe MessagesController do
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

          before do
            allow_any_instance_of(Decidim::Volunteering::Offer).to receive(:geocode)
            request.env["decidim.current_organization"] = organization
            sign_in current_user
          end

          describe "GET #new" do
            it "seeds application statuses from params" do
              get :new, params: {
                offer_id: offer.id,
                selection_mode: "criteria",
                position_ids: [position.id],
                application_statuses: %w(accepted awaiting in_recruitment)
              }

              expect(response).to have_http_status(:ok)
              expect(assigns(:form).application_statuses).to match_array(%w(accepted awaiting in_recruitment))
              expect(assigns(:form).position_ids.map(&:to_i)).to eq([position.id])
              expect(assigns(:form).selection_mode).to eq("criteria")
            end

            it "seeds task team ids from params" do
              task_team = Decidim::Volunteering::Offers::OfferTaskTeam.create!(
                offer: offer,
                name: "Team Alpha"
              )

              get :new, params: {
                offer_id: offer.id,
                selection_mode: "criteria",
                task_team_ids: [task_team.id]
              }

              expect(response).to have_http_status(:ok)
              expect(assigns(:form).task_team_ids.map(&:to_i)).to eq([task_team.id])
              expect(assigns(:form).selection_mode).to eq("criteria")
            end

            it "preselects volunteers from recipient_ids in people mode" do
              volunteer = create(:user, :confirmed, organization: organization)
              Decidim::Volunteering::Offers::OfferApplication.create!(
                offer: offer,
                user: volunteer,
                application_type: "individual",
                application_status: "accepted",
                first_name: "Anna",
                last_name: "Accepted"
              )

              get :new, params: {
                offer_id: offer.id,
                selection_mode: "people",
                recipient_ids: volunteer.id.to_s
              }

              expect(response).to have_http_status(:ok)
              expect(assigns(:form).selection_mode).to eq("people")
              expect(assigns(:form).volunteer_ids.map(&:to_i)).to eq([volunteer.id])
              expect(assigns(:form).volunteer_checked?(volunteer.id)).to be(true)
              expect(response.body).to include("name=\"message[volunteer_ids][]\"")
              expect(response.body).to include("value=\"#{volunteer.id}\"")
              expect(assigns(:paginated_volunteers)).to be_present
            end

            it "defaults selection mode to criteria" do
              volunteer = create(:user, :confirmed, organization: organization)
              Decidim::Volunteering::Offers::OfferApplication.create!(
                offer: offer,
                user: volunteer,
                application_type: "individual",
                application_status: "accepted",
                first_name: "Anna",
                last_name: "Accepted"
              )

              get :new, params: { offer_id: offer.id }

              expect(response).to have_http_status(:ok)
              expect(assigns(:form).selection_mode).to eq("criteria")
              expect(response.body).to include("selection-mode-all")
              expect(response.body).to include("Send to all")
            end

            it "defaults selection mode to people when recipient_ids are present" do
              volunteer = create(:user, :confirmed, organization: organization)
              Decidim::Volunteering::Offers::OfferApplication.create!(
                offer: offer,
                user: volunteer,
                application_type: "individual",
                application_status: "accepted",
                first_name: "Anna",
                last_name: "Accepted"
              )

              get :new, params: { offer_id: offer.id, recipient_ids: volunteer.id.to_s }

              expect(response).to have_http_status(:ok)
              expect(assigns(:form).selection_mode).to eq("people")
            end

            it "paginates available volunteers on the new form" do
              stub_const(
                "Decidim::Volunteering::Offers::Admin::MessagesController::VISIBLE_VOLUNTEERS_LIMIT",
                2
              )

              3.times do |index|
                volunteer = create(:user, :confirmed, organization: organization)
                Decidim::Volunteering::Offers::OfferApplication.create!(
                  offer: offer,
                  user: volunteer,
                  application_type: "individual",
                  application_status: "accepted",
                  first_name: "Volunteer#{index}",
                  last_name: "Test"
                )
              end

              get :new, params: { offer_id: offer.id, selection_mode: "people" }

              expect(response).to have_http_status(:ok)
              expect(assigns(:paginated_volunteers).size).to eq(2)
              expect(assigns(:paginated_volunteers).total_count).to eq(3)
            end
          end

          describe "GET #available_volunteers" do
            def create_volunteer_application(first_name:, last_name:)
              volunteer = create(:user, :confirmed, organization: organization)
              Decidim::Volunteering::Offers::OfferApplication.create!(
                offer: offer,
                user: volunteer,
                application_type: "individual",
                application_status: "accepted",
                first_name: first_name,
                last_name: last_name
              )
            end

            it "returns paginated volunteers as HTML" do
              stub_const(
                "Decidim::Volunteering::Offers::Admin::MessagesController::VISIBLE_VOLUNTEERS_LIMIT",
                2
              )

              create_volunteer_application(first_name: "Anna", last_name: "Alpha")
              create_volunteer_application(first_name: "Bartek", last_name: "Beta")
              create_volunteer_application(first_name: "Celina", last_name: "Gamma")

              get :available_volunteers, params: { offer_id: offer.id, page: 1 }

              expect(response).to have_http_status(:ok)
              expect(response.body).to include("Anna")
              expect(response.body).to include("Bartek")
              expect(response.body).not_to include("Celina")
              expect(assigns(:paginated_volunteers).current_page).to eq(1)
              expect(assigns(:paginated_volunteers).total_pages).to eq(2)
            end

            it "returns the requested page" do
              stub_const(
                "Decidim::Volunteering::Offers::Admin::MessagesController::VISIBLE_VOLUNTEERS_LIMIT",
                2
              )

              create_volunteer_application(first_name: "Anna", last_name: "Alpha")
              create_volunteer_application(first_name: "Bartek", last_name: "Beta")
              create_volunteer_application(first_name: "Celina", last_name: "Gamma")

              get :available_volunteers, params: { offer_id: offer.id, page: 2 }

              expect(response).to have_http_status(:ok)
              expect(response.body).to include("Celina")
              expect(response.body).not_to include("Anna")
              expect(assigns(:paginated_volunteers).current_page).to eq(2)
            end

            it "filters volunteers by search query across all pages" do
              stub_const(
                "Decidim::Volunteering::Offers::Admin::MessagesController::VISIBLE_VOLUNTEERS_LIMIT",
                2
              )

              create_volunteer_application(first_name: "Anna", last_name: "Alpha")
              create_volunteer_application(first_name: "Bartek", last_name: "Beta")
              create_volunteer_application(first_name: "Celina", last_name: "Kowalska")

              get :available_volunteers, params: { offer_id: offer.id, search: "kowalska" }

              expect(response).to have_http_status(:ok)
              expect(response.body).to include("Celina")
              expect(response.body).to include("Kowalska")
              expect(response.body).not_to include("Anna")
              expect(response.body).not_to include("Bartek")
              expect(assigns(:paginated_volunteers).total_count).to eq(1)
            end

            it "shows empty search results message when nothing matches" do
              create_volunteer_application(first_name: "Anna", last_name: "Alpha")

              get :available_volunteers, params: { offer_id: offer.id, search: "nonexistent" }

              expect(response).to have_http_status(:ok)
              expect(response.body).to include(
                I18n.t("messages.form.no_search_results", scope: "decidim.volunteering.offers.admin")
              )
            end

            it "prioritizes selected volunteers before alphabetical order" do
              stub_const(
                "Decidim::Volunteering::Offers::Admin::MessagesController::VISIBLE_VOLUNTEERS_LIMIT",
                2
              )

              create_volunteer_application(first_name: "Anna", last_name: "Alpha")
              create_volunteer_application(first_name: "Bartek", last_name: "Beta")
              celina = create_volunteer_application(first_name: "Celina", last_name: "Gamma")

              get :available_volunteers, params: {
                offer_id: offer.id,
                page: 1,
                selected_ids: [celina.user.id]
              }

              expect(response).to have_http_status(:ok)
              volunteers = assigns(:paginated_volunteers).to_a
              expect(volunteers.first.user.id).to eq(celina.user.id)
              expect(volunteers.map { |application| application.first_name }).to eq(%w(Celina Anna))
              expect(response.body).not_to include("Bartek")
            end

            it "keeps alphabetical order when no selected_ids are provided" do
              stub_const(
                "Decidim::Volunteering::Offers::Admin::MessagesController::VISIBLE_VOLUNTEERS_LIMIT",
                2
              )

              create_volunteer_application(first_name: "Anna", last_name: "Alpha")
              create_volunteer_application(first_name: "Bartek", last_name: "Beta")
              create_volunteer_application(first_name: "Celina", last_name: "Gamma")

              get :available_volunteers, params: { offer_id: offer.id, page: 1 }

              expect(assigns(:paginated_volunteers).map(&:first_name)).to eq(%w(Anna Bartek))
            end

            it "denies access for organization admins" do
              admin = create(:user, :confirmed, :admin, :admin_terms_accepted, organization: organization)
              sign_in admin

              get :available_volunteers, params: { offer_id: offer.id }

              expect(response).to redirect_to(decidim_admin_volunteering_offers.offers_path)
            end
          end

          describe "POST #create" do
            it "shows translated alert when there are no recipients" do
              post :create, params: {
                offer_id: offer.id,
                message: {
                  title: "Hello",
                  content: "Body",
                  selection_mode: "criteria",
                  application_statuses: ["resignation"]
                }
              }

              expect(response).to have_http_status(:ok)
              expect(flash.now[:alert]).to eq(
                I18n.t("messages.create.no_recipients", scope: "decidim.volunteering.offers.admin")
              )
              expect(flash.now[:alert]).not_to include("Translation missing")
            end
          end
        end
      end
    end
  end
end
