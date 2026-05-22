# frozen_string_literal: true

require "spec_helper"

module Decidim
  module Volunteering
    module Offers
      module Admin
        describe OffersController do
          routes { Decidim::Volunteering::Offers::AdminEngine.routes }

          let(:organization) { create(:organization) }
          let(:offer) { create(:offer, organization:) }
          let(:params) do
            build(:offer, organization:).attributes.merge({
                                                            "tasks" => {
                                                              "9" => { "title_en" => "task 1",
                                                                       "title_ca" => "",
                                                                       "title_es" => "",
                                                                       "title_pl" => "",
                                                                       "deleted" => "false" },
                                                              "10" => { "title_en" => "task 2",
                                                                        "title_ca" => "",
                                                                        "title_es" => "",
                                                                        "title_pl" => "",
                                                                        "deleted" => "false" }
                                                            }
                                                          })
          end

          before do
            request.env["decidim.current_organization"] = organization
            sign_in current_user
          end

          context "with permissions" do
            shared_examples "has access control" do |is_allowed|
              it "controls list offers" do
                get :index
                if is_allowed
                  expect(response).to render_template("decidim/volunteering/offers/admin/offers/index")
                else
                  expect(response).to have_http_status(:found)
                  expect(response.location).to eq("http://test.host/admin/")
                end
              end

              it "controls manage offers" do
                get :new
                if is_allowed
                  expect(response).to render_template("decidim/volunteering/offers/admin/offers/new")
                else
                  expect(response).to have_http_status(:found)
                  expect(response.location).to eq("http://test.host/admin/")
                end

                post :create, params: { offer: params }
                expect(response).to have_http_status(:found)
                if is_allowed
                  expect(response.location).to eq("http://test.host/offers")
                else
                  expect(response.location).to eq("http://test.host/admin/")
                end

                get :edit, params: { id: offer.id }
                if is_allowed
                  expect(response).to render_template("decidim/volunteering/offers/admin/offers/edit")
                else
                  expect(response).to have_http_status(:found)
                  expect(response.location).to eq("http://test.host/admin/")
                end

                patch :update, params: { id: offer.id }.merge(offer: params)
                expect(response).to have_http_status(:found)
                if is_allowed
                  expect(response.location).to eq("http://test.host/offers")
                else
                  expect(response.location).to eq("http://test.host/admin/")
                end
              end
            end

            describe "admin role" do
              let(:current_user) { create(:user, :admin, :confirmed, :admin_terms_accepted, organization:) }

              it_behaves_like "has access control", true
            end

            describe "user_manager role" do
              let(:current_user) { create(:user, :user_manager, :confirmed, :admin_terms_accepted, organization:) }

              it_behaves_like "has access control", false
            end

            describe "organizer role" do
              let(:current_user) { create(:user, :confirmed, :admin_terms_accepted, organization:, roles: ["vplat_organizer"]) }

              it_behaves_like "has access control", true
            end

            describe "user without roles" do
              let(:current_user) { create(:user, :confirmed, organization:) }

              it_behaves_like "has access control", false
            end
          end
        end
      end
    end
  end
end
