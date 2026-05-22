# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      module Admin
        # This concern provides methods to handle status-based actions for institutions
        module StatusBasedActionsProvider
          extend ActiveSupport::Concern

          included do
            helper_method :available_actions_for_institution

            # Returns available actions for an institution based on its current status and user role
            # Each action is returned as a tuple of [action_id, display_text]
            def available_actions_for_institution(institution)
              if current_user.admin?
                admin_actions_for_institution(institution)
              else
                organizer_actions_for_institution(institution)
              end
            end

            private

            def admin_actions_for_institution(institution)
              actions = case institution.status
                when Enums::InstitutionStatus::NEW
                  [
                    [:go_to_verification, "go_to_verification"],
                    [:edit_institution_data, "edit_institution_data"],
                  ]
                when Enums::InstitutionStatus::REJECTED
                  [
                    [:manage_institution, "manage_institution"],
                    [:edit_institution_data, "edit_institution_data"],
                  ]
                when Enums::InstitutionStatus::REQUIRES_VALIDATION
                  [
                    [:go_to_verification_compare, "go_to_verification_compare"],
                    [:manage_institution, "manage_institution"],
                    [:edit_institution_data, "edit_institution_data"],
                  ]
                when Enums::InstitutionStatus::REQUIRES_CYCLIC_VALIDATION
                  [
                    [:reset_countdown, "reset_countdown"],
                    [:manage_institution, "manage_institution"],
                    [:edit_institution_data, "edit_institution_data"],
                    [:delete_organization, "delete_organization"],
                  ]
                when Enums::InstitutionStatus::CONFIRMED
                  [
                    [:manage_institution, "manage_institution"],
                    [:edit_institution_data, "edit_institution_data"],
                  ]
                else
                  []
                end

              # Map each action to its translated display text
              actions.map do |action_id, translation_key|
                [
                  action_id.to_s, 
                  I18n.t("decidim.admin.institutions.actions.#{translation_key}")
                ]
              end
            end

            def organizer_actions_for_institution(institution)
              # For now, organizers have limited actions - mainly viewing their own institution
              actions = case institution.status.to_sym
                        when Enums::InstitutionStatus::NEW,
                          Enums::InstitutionStatus::REJECTED,
                          Enums::InstitutionStatus::REQUIRES_VALIDATION,
                          Enums::InstitutionStatus::REQUIRES_CYCLIC_VALIDATION,
                          Enums::InstitutionStatus::CONFIRMED
                  [
                    [:edit_institution_data, "edit_institution_data"],
                  ]
                else
                  []
                end

              # Map each action to its translated display text
              actions.map do |action_id, translation_key|
                [
                  action_id.to_s, 
                  I18n.t("decidim.admin.institutions.actions.#{translation_key}")
                ]
              end
            end
          end
        end
      end
    end
  end
end
