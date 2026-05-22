# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      class Permissions < Decidim::DefaultPermissions
        def permissions
          return permission_action unless user

          # Admin permissions
          if permission_action.scope == :admin
            case permission_action.subject
            when :document_generator
              case permission_action.action
              when :read, :create, :update, :delete
                toggle_allow(can_manage_templates?)
              end
            when :generated_documents
              case permission_action.action
              when :read, :create, :update, :delete
                toggle_allow(can_manage_documents?)
              end
            when :template
              case permission_action.action
              when :read, :create, :update, :delete
                toggle_allow(can_manage_admin_templates?)
              end
            when :document_generation
              case permission_action.action
              when :create
                toggle_allow(can_generate_documents?)
              end
            end
          else
            # Public permissions (for organizers in offer context)
            case permission_action.subject
            when :document_generation
              case permission_action.action
              when :create
                toggle_allow(can_generate_documents?)
              end
            end
          end

          permission_action
        end

        private

        def can_manage_templates?
          return true if user.admin?

          # If user is organizer, check institutional permissions
          if user.organizer?
            # If we have offer context, check if organizer belongs to same institution
            if offer.present?
              return user.institution.present? && user.institution == offer.institution && offer.individual_offer? && offer.registration_method_decidim_form? && offer.modules.include?("document_generator")
            end

            # For global access (no offer context), allow organizers
            return true
          end

          false
        end

        def can_manage_documents?
          return true if user.admin?

          # If user is organizer, check institutional permissions
          if user.organizer?
            # If we have offer context, check if organizer belongs to same institution
            if offer.present?
              return user.institution.present? && user.institution == offer.institution && offer.individual_offer? && offer.registration_method_decidim_form? && offer.modules.include?("document_generator")
            end

            # For global access (no offer context), allow organizers
            return true
          end

          false
        end

        def can_manage_admin_templates?
          # Only admins can manage administrator templates
          user.admin?
        end

        def can_generate_documents?
          return true if user.admin?

          # If user is organizer, check institutional permissions
          if user.organizer?
            # If we have offer context, check if organizer belongs to same institution
            if offer.present?
              return user.institution.present? && user.institution == offer.institution && offer.individual_offer? && offer.registration_method_decidim_form? && offer.modules.include?("document_generator")
            end

            # For global access (no offer context), allow organizers
            return true
          end

          false
        end

        def offer
          @offer ||= context.fetch(:offer, nil)
        end
      end
    end
  end
end
