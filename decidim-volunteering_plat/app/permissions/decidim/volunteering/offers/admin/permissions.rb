# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class Permissions < Decidim::DefaultPermissions
          def self.admin_menu_entry_allowed?(user, action, subject)
            return unless user

            permission_action = Decidim::PermissionAction.new(scope: :admin, action:, subject:)

            new(user, permission_action).permissions.allowed?
          end

          def permissions
            if asks_for_volunteering_permissions?
              # rubocop: disable Lint/DuplicateBranch
              if controls_user_permissions?
                case [permission_action.scope, permission_action.subject, permission_action.action]
                in [:public, *]
                  # return permission_action if assembly && !assembly.is_a?(Decidim::Assembly)
                in [:admin, :admin_dashboard, :read]
                  toggle_allow(user.admin?)
                in [:admin, :participatory_space, :read]
                  toggle_allow(user.admin?)
                in [:admin, :volunteering_offers, :enter]
                  toggle_allow(can_enter_offers_section?)
                in [:admin, :volunteering_offers, :manage]
                  toggle_allow(can_manage_offers?)
                in [:admin, :volunteering_offers, :manage_archived]
                  toggle_allow(can_manage_offers?)
                in [:admin, :volunteering_offers, :manage_deleted]
                  toggle_allow(user&.admin?)
                in [:admin, :volunteering_offers, :delete]
                  toggle_allow(user&.admin?)
                in [:admin, :volunteering_offers, :export]
                  toggle_allow(user&.admin?)
                in [:admin, :offers_categories, :manage]
                  toggle_allow(user&.admin?)
                in [:admin, :questionnaire, :update]
                  toggle_allow(user.admin? || user.roles.include?("vplat_organizer"))
                in [:admin, :questionnaire, :preview]
                  toggle_allow(user.admin? || user.roles.include?("vplat_organizer"))
                in [:admin, :questionnaire, :export_answers]
                  toggle_allow(user.admin? || user.roles.include?("vplat_organizer"))
                in [:admin, :questionnaire_answers, :show]
                  toggle_allow(user.admin? || user.roles.include?("vplat_organizer"))
                in [:admin, :offer_event, :close_registration]
                  toggle_allow(can_close_offer_event_registration?)
                in [:admin, :offer_event, :update_status]
                  toggle_allow(can_manage_offer_events?)
                else
                  # permission is left as is, it is responsibility of others to decide
                end
              else
                disallow!
              end
              # rubocop: enable Lint/DuplicateBranch
            end

            can_read_individual_applications?
            can_read_individual_application?
            can_read_group_applications?
            can_read_group_application?
            can_manage_accepted_volunteers?
            can_manage_tags?
            can_manage_positions?
            can_manage_messages?
            can_manage_offer_task_teams?
            can_manage_offer_work_cards?
            can_manage_offer_catalogs_and_files?
            can_manage_offer_events?
            can_manage_verifications?
            can_manage_functionalities?
            can_update_offer_survey?
            can_enter_offer?
            can_manage_offer_survey?
            can_manage_offer_surveys?
            can_create_offer_survey?
            can_enter_offer_survey_preview?
            can_enter_offer_survey_answers_list?
            can_enter_offer_survey_answers_details?
            permission_action
          end

          private

          def asks_for_volunteering_permissions?
            [:admin_dashboard, :participatory_space, :questionnaire, :questionnaire_answers, :volunteering_offers, :offers_categories, :offer_event].include?(permission_action.subject)
          end

          def controls_user_permissions?
            return false unless user

            user.admin? || user.roles.include?("vplat_organizer")
          end

          def can_enter_offer?
            return unless permission_action.action == :enter && permission_action.subject == :offer

            toggle_allow(user.admin? || user.roles.include?("vplat_organizer") || offer.institution == user.institution)
          end

          def can_update_offer_survey?
            return unless permission_action.action == :update && permission_action.subject == :offer_survey

            return if survey.finished?

            toggle_allow(offer.individual_offer? && offer.registration_method_decidim_form? && (user.admin? || survey.offer.institution == user.institution))
          end

          def can_enter_offer_survey_preview?
            return unless permission_action.action == :enter && permission_action.subject == :offer_survey_preview

            toggle_allow(user.admin? || offer.institution == user.institution)
          end

          def can_create_offer_survey?
            return unless permission_action.action == :create && permission_action.subject == :offer_survey

            return disallow! unless %w(active expired).include?(offer.status)

            toggle_allow(user.admin? || offer.institution == user.institution)
          end

          def can_enter_offer_survey_answers_list?
            return unless permission_action.action == :index && permission_action.subject == :offer_survey_answers

            toggle_allow(user.admin? || offer.institution == user.institution)
          end

          def can_enter_offer_survey_answers_details?
            return unless permission_action.action == :show && permission_action.subject == :offer_survey_answers

            toggle_allow(user.admin? || offer.institution == user.institution)
          end

          def can_manage_offer_survey?
            return unless permission_action.action == :manage && permission_action.subject == :offer_survey

            toggle_allow(offer.individual_offer? && offer.registration_method_decidim_form? && (user.admin? || survey.offer.institution == user.institution))
          end

          def can_manage_offer_surveys?
            return unless permission_action.action == :manage && permission_action.subject == :offer_surveys

            toggle_allow(offer.individual_offer? && offer.registration_method_decidim_form? && (user.admin? || offer.institution == user.institution))
          end

          def can_manage_offer_task_teams?
            return unless permission_action.action == :manage && permission_action.subject == :offer_task_teams

            toggle_allow(offer.individual_offer? && offer.registration_method_decidim_form? && offer.modules.include?("task_teams") && (user.admin? || offer.institution == user.institution))
          end

          def can_manage_offer_work_cards?
            return unless permission_action.action == :manage && permission_action.subject == :offer_work_cards

            toggle_allow(offer.individual_offer? && offer.registration_method_decidim_form? && offer.modules.include?("work_card") && (user.admin? || offer.institution == user.institution))
          end

          def can_manage_offer_catalogs_and_files?
            return unless permission_action.action == :manage && permission_action.subject == :offer_catalogs_and_files

            toggle_allow(offer.individual_offer? && offer.registration_method_decidim_form? && offer.modules.include?("document_register") && (user.admin? || offer.institution == user.institution))
          end

          def can_manage_functionalities?
            return unless permission_action.action == :manage && permission_action.subject == :functionalities

            toggle_allow(offer.individual_offer? && offer.registration_method_decidim_form? && (user.admin? || offer.institution == user.institution))
          end

          # All admin can enter and manage offers verification area.
          def can_manage_verifications?
            return unless permission_action.action == :manage && permission_action.subject == :offers_verification

            toggle_allow(user.admin?)
          end

          def can_read_group_applications?
            return unless permission_action.action == :read && permission_action.subject == :group_applications

            toggle_allow(offer.group_offer? && offer.registration_method_decidim_form? && (user.admin? || offer.institution == user.institution))
          end

          def can_read_individual_applications?
            return unless permission_action.action == :read && permission_action.subject == :individual_applications

            toggle_allow(offer.individual_offer? && offer.registration_method_decidim_form? && (user.admin? || offer.institution == user.institution))
          end

          def can_read_group_application?
            return unless permission_action.action == :read && permission_action.subject == :group_application

            toggle_allow(application.offer.group_offer? && offer.registration_method_decidim_form? && (user.admin? || application.offer.institution == user.institution))
          end

          def can_read_individual_application?
            return unless permission_action.action == :read && permission_action.subject == :individual_application

            toggle_allow(offer.individual_offer? && offer.registration_method_decidim_form? && (user.admin? || offer.institution == user.institution))
          end

          def can_close_offer_event_registration?
            return unless permission_action.action == :close_registration && permission_action.subject == :offer_event

            toggle_allow(user.admin? || offer.institution == user.institution)
          end

          def can_manage_offer_events?
            return unless permission_action.action == :manage && permission_action.subject == :offer_events

            toggle_allow(offer.registration_method_decidim_form? && offer.modules.include?("calendars") && (user.admin? || offer.institution == user.institution))
          end

          def can_manage_accepted_volunteers?
            return unless permission_action.action == :manage && permission_action.subject == :accepted_volunteers

            toggle_allow(offer.individual_offer? && offer.registration_method_decidim_form? && (user.admin? || offer.institution == user.institution))
          end

          def can_manage_tags?
            return unless permission_action.action == :manage && permission_action.subject == :tags

            toggle_allow(offer.individual_offer? && offer.registration_method_decidim_form? && (user.admin? || offer.institution == user.institution))
          end

          def can_manage_positions?
            return unless permission_action.action == :manage && permission_action.subject == :positions

            toggle_allow(offer.individual_offer? && offer.registration_method_decidim_form? && (user.admin? || offer.institution == user.institution))
          end

          def can_manage_messages?
            return unless permission_action.action == :manage && permission_action.subject == :messages

            toggle_allow(offer.individual_offer? && offer.registration_method_decidim_form? && !user.admin? && user.organizer? && offer.institution == user.institution)
          end

          def application
            @application ||= context.fetch(:application, nil)
          end

          def offer
            @offer ||= context.fetch(:offer, nil)
          end

          def offer_event
            @offer_event ||= context.fetch(:offer_event, nil)
          end

          def survey
            @survey ||= context.fetch(:survey, nil)
          end

          def can_enter_offers_section?
            return true if user.admin?
            return false unless user.roles.include?("vplat_organizer")

            # Organizer with NEW status cannot enter offers section
            institution = user.organizer? ? user.institution : nil
            return false unless institution

            institution.verified?
          end

          def can_manage_offers?
            return true if user.admin?
            return false unless user.roles.include?("vplat_organizer")

            # Organizer with NEW status cannot manage offers
            institution = user.organizer? ? user.institution : nil
            return false unless institution

            institution.verified?
          end
        end
      end
    end
  end
end
