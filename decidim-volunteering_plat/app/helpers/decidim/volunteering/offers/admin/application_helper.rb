# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Custom helpers, scoped to the VolunteeringPlat engine.
        #
        module ApplicationHelper
          include PaginateHelper

          def tabs_id_for_task(task)
            "offer_task_#{task.to_param}"
          end

          def tabs_id_for_position(position)
            "offer_position_#{position.to_param}"
          end

          def tabs_id_for_additional_requirement(additional_requirement)
            "offer_additional_requirement_#{additional_requirement.to_param}"
          end

          def tabs_id_for_extra_benefit(benefit)
            "offer_extra_benefit_#{benefit.to_param}"
          end

          def seconds_to_days(seconds)
            seconds / (60 * 60 * 24)
          end

          # Renders the errors for a given object field in an HTML block.
          # If there are no errors renders nothing.
          def field_errors_block(form, field)
            return if form.object.errors[field].blank?

            html = <<~EOHTML
              <div class="errors">#{form.error_for(field)}</div>
            EOHTML
            html.html_safe
          end

          def offer_event_status_label_class(status)
            case status
            when "upcoming"
              "upcoming"
            when "in_progress"
              "in-progress"
            when "finished"
              "finished"
            else
              "secondary"
            end
          end

          def offer_positions_disabled?(offer)
            offer&.status_active?
          end

          def render_update_offer_action_button(offer)
            if allowed_to?(:manage, :volunteering_offers, offer:)
              icon_link_to "pencil-line", edit_offer_path(offer), t("actions.configure", scope: "decidim.admin"), class: "action-icon--new"
            else
              content_tag(:span, class: "action-space icon")
            end
          end

          def render_update_offer_action_button_link(offer)
            if allowed_to?(:manage, :volunteering_offers, offer:)
              link_to t("actions.configure", scope: "decidim.admin"), edit_offer_path(offer), class: "action-icon--new"
            else
              content_tag(:span, class: "action-space icon")
            end
          end

          def render_destroy_offer_action_button(offer)
            return unless allowed_to?(:manage, :volunteering_offers, offer:)

            icon_link_to(
              "delete-bin-line",
              offer_path(offer),
              t("actions.destroy", scope: "decidim.admin"),
              class: "action-icon--remove",
              method: :delete,
              data: {
                confirm: t("actions.confirm_destroy", scope: "decidim.volunteering.offers.admin", name: t("models.offer.name", scope: "decidim.volunteering.offers.admin"))
              }
            )
          end

          def render_update_category_action_button(category)

            redirect_to offers_path

            # Kategorie są teraz zahardkodowane - nie pozwalaj na edycję
            content_tag(:span, class: "action-space icon", title: I18n.t("categories.hardcoded_message", scope: "decidim.volunteering.offers.admin")) do
              icon("lock-line", class: "fill-neutral-400")
            end
          end

          def render_destroy_category_action_button(category)
            # Kategorie są teraz zahardkodowane - nie pozwalaj na usuwanie
            content_tag(:span, "", class: "action-space icon", title: I18n.t("categories.hardcoded_message", scope: "decidim.volunteering.offers.admin"))
          end

          def offer_reject_reason_visible?(offer)
            # Always check the main offer for reject reason visibility
            main_offer = offer&.parent_offer || offer
            statuses = %w(changes_required published_changes_required)
            main_offer&.reject_reason.present? && statuses.include?(main_offer.status)
          end

          def institution_status_message
            return nil if institution_can_create_offers?

            institution = current_user&.organizer? ? current_user.institution : nil
            return I18n.t("offers.create.institution_not_organizer", scope: "decidim.admin") unless institution

            case institution.status
            when 'new'
              I18n.t("offers.create.institution_new_status", scope: "decidim.admin")
            when 'rejected'
              I18n.t("offers.create.institution_rejected_status", scope: "decidim.admin")
            else
              nil
            end
          end

          def institution_can_create_offers?
            institution = current_user&.organizer? ? current_user.institution : nil
            return false unless institution

            # Only allow creating offers if institution is confirmed, requires_validation, or requires_cyclic_validation
            # Block if status is 'new', 'rejected', or 'deleted'
            !institution.status.in?([Institutions::Enums::InstitutionStatus::NEW,
                                     Institutions::Enums::InstitutionStatus::REJECTED,
                                     Institutions::Enums::InstitutionStatus::DELETED])
          end
        end
      end
    end
  end
end
