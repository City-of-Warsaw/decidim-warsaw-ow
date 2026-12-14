# frozen_string_literal: true

module Decidim
  module Volunteering
    module DocumentGenerator
      module Admin
        # Query class to filter generated documents based on user permissions and context
        class GeneratedDocumentsQuery

          def initialize(organization, user, offer = nil, filters = {})
            @organization = organization
            @user = user
            @offer = offer
            @filters = filters
          end

          def query
            base_collection = Decidim::Volunteering::DocumentGenerator::GeneratedDocument
                              .not_deleted
                              .joins(:template)
                              .left_joins(:application)
                              .where(decidim_volunteering_document_generator_templates: { organization: @organization })
                              .includes(:template, :generated_by, :application, application: [:user], template: [:author, :offer])

            collection = apply_user_permissions(base_collection)
            collection = apply_filters(collection)
            collection = apply_sorting(collection)
            collection
          end

          private

          attr_reader :organization, :user, :offer, :filters

          def apply_user_permissions(collection)
            # Admins can see all generated documents
            return collection if user.admin?

            # Organizers have limited access
            if user.organizer?
              if offer.present?
                # In offer context: show all documents generated for this offer
                collection = collection.where(decidim_volunteering_offer_id: offer.id)
              else
                # In global context: show only documents from templates authored by same institution OR administrator templates
                if user.institution.present?
                  institution_user_ids = user_institution_members
                  collection = collection.where(
                    "(decidim_volunteering_document_generator_templates.decidim_author_id IN (?) OR decidim_volunteering_document_generator_templates.template_type = 'administrator')",
                    institution_user_ids
                  )
                else
                  # If user has no institution, show only administrator templates
                  collection = collection.where(
                    decidim_volunteering_document_generator_templates: {
                      template_type: 'administrator'
                    }
                  )
                end
              end
            else
              # Non-organizers see no documents
              collection = collection.none
            end

            collection
          end

          def apply_filters(collection)
            # Filter by document status (visible_to_volunteers field)
            if filters[:status].present?
              case filters[:status]
              when 'draft'
                collection = collection.where(visible_to_volunteers: false)
              when 'published'
                collection = collection.where(visible_to_volunteers: true)
              end
            end

            # Filter by template type
            if filters[:template_type].present? && filters[:template_type] != 'all'
              case filters[:template_type]
              when 'own'
                collection = collection.joins(template: :author)
                            .where(decidim_volunteering_document_generator_templates: { template_type: 'institution' })
              when 'city_provided'
                collection = collection.joins(template: :author)
                            .where(decidim_volunteering_document_generator_templates: { template_type: 'administrator' })
              else
                collection = collection.where(
                  decidim_volunteering_document_generator_templates: {
                    template_type: filters[:template_type]
                  }
                )
              end
            end

            # Filter by generation date range
            if filters[:from_date].present?
              collection = collection.where("decidim_volunteering_document_generator_documents.generated_at >= ?", Date.parse(filters[:from_date]))
            end

            if filters[:to_date].present?
              collection = collection.where("decidim_volunteering_document_generator_documents.generated_at <= ?", Date.parse(filters[:to_date]))
            end

            # Filter by generated_by user
            if filters[:author_id].present?
              collection = collection.where(decidim_generated_by_id: filters[:author_id])
            end

            # Filter by template
            if filters[:template_id].present?
              collection = collection.where(decidim_document_template_id: filters[:template_id])
            end

            # Filter by volunteer name through the profile index, or by the document's own name.
            if filters[:volunteer_name].present?
              search_term = "%#{ActiveRecord::Base.sanitize_sql_like(filters[:volunteer_name])}%"
              conditions = [
                "(decidim_volunteering_document_generator_documents.custom_name->>'pl') ILIKE ?",
                "(decidim_volunteering_document_generator_documents.custom_name->>'en') ILIKE ?"
              ]
              binds = [search_term, search_term]
              user_ids = Decidim::Volunteering::Accounts::ProfileNameBlindIndex.user_ids_for(filters[:volunteer_name])
              unless user_ids.nil?
                conditions << Decidim::Volunteering::Accounts::ProfileNameBlindIndex.user_id_sql("decidim_users.id", user_ids)
                collection = collection.left_joins(application: :user)
              end
              collection = collection.where(conditions.join(" OR "), *binds)
            end

            collection
          end

          def apply_sorting(collection)
            sort_by = filters[:sort_by] || 'created_at'
            sort_direction = filters[:sort_direction] || 'desc'
            safe_direction = Decidim::ALLOWED_SORT_DIRECTIONS.include?(sort_direction.to_s.upcase) ? sort_direction.to_s.upcase : "DESC"
            safe_locale = Decidim::ALLOWED_LOCALES.include?(I18n.locale.to_s) ? I18n.locale.to_s : "pl"

            case sort_by
            when 'created_at'
              collection = collection.order("decidim_volunteering_document_generator_documents.generated_at #{safe_direction}")
            when 'valid_until'
              collection = collection.order("decidim_volunteering_document_generator_documents.valid_until #{safe_direction}")
            when 'document_name'
              collection = collection.joins(:template)
                          .order("decidim_volunteering_document_generator_templates.name ->> '#{safe_locale}' #{safe_direction}")
            when 'volunteer_name'
              collection = Decidim::Volunteering::Accounts::ProfileNameOrder.order_relation(
                collection.includes(application: { user: :additional_data }),
                last_name: ->(document) { document.application&.user&.additional_data&.last_name },
                first_name: ->(document) { document.application&.user&.additional_data&.first_name },
                direction: safe_direction
              )
            else
              collection = collection.order("decidim_volunteering_document_generator_documents.generated_at DESC")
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
