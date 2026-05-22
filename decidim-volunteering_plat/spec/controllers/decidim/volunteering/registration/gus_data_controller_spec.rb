# frozen_string_literal: true

require "spec_helper"

module Decidim
  module Volunteering
    module Registration
      describe GusDataController do
        routes { Decidim::Volunteering::Registration::Engine.routes }

        let(:organization) { create(:organization) }
        
        before do
          request.env["decidim.current_organization"] = organization
        end

        describe "POST #fetch" do
          let(:valid_regon) { "013271826" }
          let(:params) { { regon: valid_regon } }

          context "when invisible_captcha detects spam" do
            it "returns 422 when honeypot field is filled" do
              post :fetch, params: { regon: valid_regon, email: "bot@example.com" }, format: :json
              
              expect(response).to have_http_status(:unprocessable_entity)
              json_response = JSON.parse(response.body)
              expect(json_response["error"]).to be_present
            end

            it "returns 422 when subtitle honeypot is filled" do
              post :fetch, params: { regon: valid_regon, subtitle: "spam" }, format: :json
              
              expect(response).to have_http_status(:unprocessable_entity)
              json_response = JSON.parse(response.body)
              expect(json_response["error"]).to be_present
            end

            it "returns 422 when website honeypot is filled" do
              post :fetch, params: { regon: valid_regon, website: "http://spam.com" }, format: :json
              
              expect(response).to have_http_status(:unprocessable_entity)
              json_response = JSON.parse(response.body)
              expect(json_response["error"]).to be_present
            end
          end

          context "when valid request without honeypot" do
            before do
              allow_any_instance_of(GusDataService).to receive(:call).and_return(
                OpenStruct.new(
                  success?: true,
                  data: {
                    name: "Test Organization",
                    regon: valid_regon,
                    nip: "1234567890"
                  }
                )
              )
            end

            it "returns organization data successfully" do
              post :fetch, params: params, format: :json
              
              expect(response).to have_http_status(:success)
              json_response = JSON.parse(response.body)
              expect(json_response["name"]).to eq("Test Organization")
              expect(json_response["regon"]).to eq(valid_regon)
            end
          end

          context "when GUS API returns error" do
            before do
              allow_any_instance_of(GusDataService).to receive(:call).and_return(
                OpenStruct.new(
                  success?: false,
                  error: "Organization not found"
                )
              )
            end

            it "returns error message" do
              post :fetch, params: params, format: :json
              
              expect(response).to have_http_status(:bad_request)
              json_response = JSON.parse(response.body)
              expect(json_response["error"]).to eq("Organization not found")
            end
          end
        end
      end
    end
  end
end
