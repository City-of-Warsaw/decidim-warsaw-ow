# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class WorkCardEntriesController < ApplicationController
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          before_action :check_offer_modifiable, only: [:create, :destroy, :bulk_create, :bulk_destroy]

          def create
            enforce_permission_to(:manage, :offer_work_cards, offer:)
            @work_card_id = params[:work_card_id]

            Decidim::Volunteering::Offers::Admin::AddWorkCardEntry.call(@work_card_id) do
              on(:ok) do
                flash[:notice] = I18n.t("work_cards.add_entry.success", scope: "decidim.volunteering.admin")
                redirect_to edit_offer_work_card_path(offer_id: params[:offer_id], id: @work_card_id)
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("work_cards.add_entry.error", scope: "decidim.volunteering.admin")
                redirect_to edit_offer_work_card_path(offer_id: params[:offer_id], id: @work_card_id)
              end
            end
          end

          def destroy
            enforce_permission_to(:manage, :offer_work_cards, offer:)
            @work_card_entry = Decidim::Volunteering::WorkCardEntry.find(params[:id])

            Decidim::Volunteering::Offers::Admin::DestroyWorkCardEntry.call(@work_card_entry) do
              on(:ok) do
                flash[:notice] = I18n.t("work_cards.delete_entry.success", scope: "decidim.volunteering.admin")
                redirect_to edit_offer_work_card_path(offer_id: params[:offer_id], id: params[:work_card_id])
              end
            end
          end

          def bulk_create
            enforce_permission_to(:manage, :offer_work_cards, offer:)
            @work_card_ids = params[:work_card_ids].split(",")

            Decidim::Volunteering::Offers::Admin::AddWorkCardEntryBulk.call(@work_card_ids, offer) do
              on(:ok) do
                flash[:notice] = I18n.t("work_cards.add_entry.success", scope: "decidim.volunteering.admin")
                redirect_to edit_offer_work_cards_bulk_index_path(offer_id: params[:offer_id], work_card_ids: @work_card_ids)
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("work_cards.add_entry.error", scope: "decidim.volunteering.admin")
                redirect_to edit_offer_work_cards_bulk_index_path(offer_id: params[:offer_id], work_card_ids: @work_card_ids)
              end
            end
          end

          def bulk_destroy
            enforce_permission_to(:manage, :offer_work_cards, offer:)
            @work_card_ids = params[:work_card_ids].split(",")

            Decidim::Volunteering::Offers::Admin::DestroyWorkCardEntry.bulk_call(@work_card_ids) do
              on(:ok) do
                flash[:notice] = I18n.t("work_cards.delete_entry.success", scope: "decidim.volunteering.admin")
                redirect_to edit_offer_work_cards_bulk_index_path(offer_id: params[:offer_id], work_card_ids: @work_card_ids)
              end
            end
          end
        end
      end
    end
  end
end
