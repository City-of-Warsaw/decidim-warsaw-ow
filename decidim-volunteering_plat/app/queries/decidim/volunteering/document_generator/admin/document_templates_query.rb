# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Query class to filter document templates based on user permissions and context
        class DocumentTemplatesQuery
          def initialize(organization, user, offer = nil, filters = {})
            @organization = organization
            @user = user
            @offer = offer
            @filters = filters
          end

          def query
            base_collection = Decidim::Volunteering::DocumentGenerator::DocumentTemplate
                              .where(organization: @organization)
                              .not_deleted
                              .latest_versions
                              .includes(:author, :offer)
                              .order(:name)

            collection = apply_user_permissions(base_collection)
            collection = apply_filters(collection)
            collection
          end

          private

          attr_reader :organization, :user, :offer, :filters

          def apply_user_permissions(collection)
            # Admins can see all templates
            return collection if user.admin?

            # Organizers have limited access
            if user.organizer?
              if offer.present?
                # In offer context: show templates for this offer OR global templates from same institution OR administrator templates
                institution_user_ids = user_institution_members

                collection = collection.where(
                  "(decidim_volunteering_offer_id = ? OR (decidim_volunteering_offer_id IS NULL AND decidim_author_id IN (?)) OR template_type = 'administrator')",
                  offer.id,
                  institution_user_ids
                )
              else
                # In global context: show templates from same institution OR administrator templates
                if user.institution.present?
                  institution_user_ids = user_institution_members
                  collection = collection.where(
                    "(decidim_author_id IN (?) OR template_type = 'administrator')",
                    institution_user_ids
                  )
                else
                  # If user has no institution, show only administrator templates
                  collection = collection.where(template_type: 'administrator')
                end
              end
            else
              # Non-organizers see no templates
              collection = collection.none
            end

            collection
          end

          def apply_filters(collection)
            # Filter by template type
            if filters[:template_type].present?
              collection = collection.where(template_type: filters[:template_type])
            end

            # Filter by name (for admin templates)
            if filters[:name].present?
              search_term = "%#{filters[:name]}%"
              collection = collection.where(
                "decidim_volunteering_document_generator_templates.name ILIKE ?",
                search_term
              )
            end

            # Filter by scope (global vs offer-specific)
            if filters[:scope].present?
              case filters[:scope]
              when "global"
                collection = collection.global_templates
              when "offer_specific"
                collection = collection.where.not(decidim_volunteering_offer_id: nil)
              end
            end

            # Filter by specific offer
            if filters[:offer_id].present?
              collection = collection.where(
                "(decidim_volunteering_offer_id = ? OR decidim_volunteering_offer_id IS NULL)",
                filters[:offer_id]
              )
            end

            collection
          end

          def user_institution_members
            return [] unless user.institution.present?

            Decidim::User.joins(:additional_data)
                         .where(decidim_volunteering_user_additional_data: { volunteering_institution_id: user.institution.id })
                         .pluck(:id)
          end
        end
      end
    end
  end
end
