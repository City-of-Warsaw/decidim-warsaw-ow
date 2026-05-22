module Decidim
  module Volunteering
    module Accounts
      class OrganizerPraisesController < ApplicationController
        def create
          @application = Decidim::Volunteering::Offers::OfferApplication.find(params[:user_application_id])

          Decidim::Volunteering::CreateOrganizerPraise.call(current_user, @application) do
            on(:ok) do
              flash[:notice] = I18n.t("organizer_praise.create.success", scope: "decidim.accounts")
              redirect_to details_individual_user_applications_path(application_id: @application.id)
            end

            on(:invalid) do
              flash.now[:alert] = I18n.t("organizer_praise.create.error", scope: "decidim.accounts")
              redirect_to details_individual_user_applications_path(application_id: @application.id)
            end
          end
        end

        def destroy
          @application = Decidim::Volunteering::Offers::OfferApplication.find(params[:user_application_id])
          Decidim::Volunteering::DestroyOrganizerPraise.call(current_user, @application) do
            on(:ok) do
              flash[:notice] = I18n.t("organizer_praise.destroy.success", scope: "decidim.accounts")
              redirect_to details_individual_user_applications_path(application_id: @application.id)
            end
          end
        end
      end
    end
  end
end
