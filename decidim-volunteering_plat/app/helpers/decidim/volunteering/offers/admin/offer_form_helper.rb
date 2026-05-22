# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        module OfferFormHelper

          include OffersHelper

          def next_step_button
            button_tag(id: "next-step-button", type: "button", class: "ow-button ow-button-primary next-button gap-2") do
              safe_join([t("form.next", scope: "decidim.volunteering.offers.admin.offers"),
                         ow_icon("arrow-right", class: "fill-white w-[14px] h-[14px]")])
            end
          end

          def offer_wizard_steps
            @offer_wizard_steps ||= [
              t("decidim.volunteering.offers.basic_section_label"),
              t("decidim.volunteering.offers.time_place_label"),
              t("decidim.volunteering.offers.details_label"),
              t("decidim.volunteering.offers.additional_info_label")
            ]
          end

          def previous_step_button
            button_tag(id: "previous-step-button",
                       class: "ow-button ow-button-outline ow-button-outline-primary previous-button gap-2 !hidden",
                       type: "button",
                       disabled: true) do
              concat ow_icon "arrow-left", class: "w-[14px] h-[14px]"
              concat t("form.prev", scope: "decidim.volunteering.offers.admin.offers")
            end
          end

          def save_draft_button(draft_url: nil, disabled: true)
            with_tooltip t("decidim.volunteering.offers.admin.offers.form.save_draft_tooltip"), class: "top", wrapper: { class: "button-wrapper save-draft-button-wrapper" } do
              button_tag t("decidim.volunteering.offers.admin.offers.form.save_draft"),
                         id: "save-draft-button",
                         class: "ow-button ow-button-outline ow-button-outline-primary save-draft-button",
                         disabled:,
                         type: "button",
                         data: { action_url: draft_url || "" }
            end
          end

          def institutions_dropdown_visible?
            current_user.admin? && (!@form.persisted? || %w(clone clone_offer).member?(action_name))
          end

          def structure_frozen?
            return false if @offer.blank?

            @structure_frozen = offer_was_published? && is_updating? if @structure_frozen.nil?

            @structure_frozen
          end

          def is_updating?
            action_name.in?(%w(edit update))
          end
        end
      end
    end
  end
end
