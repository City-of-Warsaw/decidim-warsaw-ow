module Decidim
  module Volunteering
    module Offers
      module Admin
        class WorkCardsReportsController < ApplicationController
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::Admin::Filterable

          layout "decidim/admin/offers/offer"

          def prepare
            enforce_permission_to(:manage, :offer_work_cards, offer:)
            session[:work_card_report_ids] = params[:ids]
            redirect_to new_offer_work_cards_report_path(offer_id: offer.id)
          end

          def new
            enforce_permission_to(:manage, :offer_work_cards, offer:)
            ids = session[:work_card_report_ids] || params[:ids]
            @work_cards = WorkCard.where(id: ids.to_s.split(","))
            @form = form(Decidim::Volunteering::Offers::Admin::WorkCardReportForm).instance
          end

          def create
            enforce_permission_to(:manage, :offer_work_cards, offer:)
            
            @work_card_ids = if params[:ids].is_a?(String)
                               params[:ids].split(",")
                             elsif params[:ids].is_a?(Array)
                               params[:ids]
                             else
                               []
                             end
            @work_cards = WorkCard.where(id: @work_card_ids)
            @form = form(Decidim::Volunteering::Offers::Admin::WorkCardReportForm).from_params(params)

            Decidim::Volunteering::Offers::Admin::GenerateWorkCardsReport.call(@form, @work_card_ids, { controller: self, offer: offer }) do
              on(:ok) do |report_data|
                # Clear any previous flash messages
                flash.clear
                send_data(
                  report_data[:content],
                  filename: report_data[:filename],
                  type: report_data[:content_type],
                  disposition: 'attachment'
                )
                # Clear session after successful generation
                session.delete(:work_card_report_ids)
                return
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("work_cards.reports.invalid_form", scope: "decidim.volunteering.admin")
                render :new and return
              end

              on(:no_work_cards_selected) do
                flash.now[:alert] = I18n.t("work_cards.reports.no_work_cards_selected", scope: "decidim.volunteering.admin")
                render :new and return
              end

              on(:invalid_date_range) do
                flash.now[:alert] = I18n.t("work_cards.reports.invalid_date_range", scope: "decidim.volunteering.admin")
                render :new and return
              end

              on(:no_approved_work_cards) do
                flash.now[:alert] = I18n.t("work_cards.reports.no_approved_work_cards", scope: "decidim.volunteering.admin")
                render :new and return
              end

              on(:no_entries_in_date_range) do |user_names|
                flash.now[:alert] = I18n.t("work_cards.reports.no_entries_in_date_range", scope: "decidim.volunteering.admin", user_names: user_names)
                render :new and return
              end

              on(:error) do |error_message|
                flash.now[:alert] = I18n.t("work_cards.reports.generation_error", scope: "decidim.volunteering.admin", error: error_message)
                render :new and return
              end
            end
          end
        end
      end
    end
  end
end
