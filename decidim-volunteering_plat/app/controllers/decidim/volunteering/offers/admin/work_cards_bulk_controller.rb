# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class WorkCardsBulkController < ApplicationController
          include Decidim::Volunteering::Offers::Admin::AdminOffer
          include Decidim::Admin::Filterable
          include Decidim::Volunteering::WorkCardsHelper
          include Decidim::Volunteering::Offers::Admin::OfferModifiabilityCheck

          helper_method :blank_work_card_entry, :tabs_id_for_work_card_entry, :format_work_hours

          before_action :check_offer_modifiable, only: [:edit, :update]

          layout "decidim/admin/offers/offer"

          def edit
            enforce_permission_to(:manage, :offer_work_cards, offer:)

            @work_cards = WorkCard.where(id: params[:work_card_ids].split(","))
            if @work_cards.joins(:work_card_entries).exists?
              flash[:alert] = I18n.t("work_cards.bulk_edit.has_entries", scope: "decidim.volunteering.admin")
              redirect_to(offer_work_cards_path(offer_id: offer.id)) && (return)
            end
            @work_cards_ids = params[:work_card_ids]
            @work_card = @work_cards.first
            @form = form(Decidim::Volunteering::Offers::Admin::WorkCardForm).from_model(@work_card)
          end

          def update
            enforce_permission_to(:manage, :offer_work_cards, offer:)
            @work_cards = WorkCard.where(id: params[:work_card_ids].split(","))
            @form = form(Decidim::Volunteering::Offers::Admin::WorkCardForm).from_params(params)

            Decidim::Volunteering::Offers::Admin::UpdateWorkCardBulk.call(@work_cards, @form, offer, params[:status]) do
              on(:ok) do
                flash[:notice] = I18n.t("work_cards.update.success", scope: "decidim.volunteering.admin")
                redirect_to offer_work_cards_path(offer_id: @work_cards.first.offer.id)
              end

              on(:invalid) do
                flash.now[:alert] = I18n.t("work_cards.update.error", scope: "decidim.volunteering.admin")
                redirect_to offer_work_cards_path(offer_id: @work_cards.first.offer.id)
              end
            end
          end

          private

          def blank_work_card_entry
            @blank_work_card_entry ||= Decidim::Volunteering::Offers::Admin::WorkCardEntryForm.new
          end

          def tabs_id_for_work_card_entry(work_card_entry)
            "offer_work_card_entry_#{work_card_entry.to_param}"
          end
        end
      end
    end
  end
end
