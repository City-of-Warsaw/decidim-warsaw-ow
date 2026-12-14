# frozen_string_literal: true

module Decidim
  module Volunteering
    module ActionLogExtended
      extend ActiveSupport::Concern
      included do

        scope :user_with_role, ->(role) do
          role = role.to_s.strip
          next all if role.blank?

          if role.casecmp("admin").zero?
            joins(:user).where(decidim_users: { admin: true })
          else
            joins(:user).where("? = ANY(decidim_users.roles)", role)
          end
        end

        scope :with_resource_type, lambda { |resource_type_key|
          if public_resource_types.include?(resource_type_key)
            where(resource_type: resource_type_key)
          else
            with_all_resources
          end
        }

        scope :with_event_title_or_offer_title, lambda { |title|
          return unless title.present?

          event_ids = Decidim::Volunteering::Event
                        .where("lower(title->>'pl') ILIKE '%' || lower(:title) || '%' OR lower(title->>'en') ILIKE '%' || lower(:title) || '%'", title:)
                        .pluck("id")

          offer_ids = Decidim::Volunteering::Offer
                        .where("lower(title->>'pl') ILIKE '%' || lower(:title) || '%' OR lower(title->>'en') ILIKE '%' || lower(:title) || '%'", title:)
                        .pluck("id")

          where(resource_type: Decidim::Volunteering::Event.to_s, resource_id: event_ids).or(
            where(resource_type: Decidim::Volunteering::Offer.to_s, resource_id: offer_ids)
          )
        }

        def self.public_resource_types
          @public_resource_types ||= %w(
        Decidim::Volunteering::Offer
        Decidim::Volunteering::Event
      ).select do |klass|
            klass.safe_constantize.present?
          end
        end

        def self.lazy_relation(id_method, klass_name, cache)
          klass = klass_name.constantize
          BatchLoader.for(id_method).batch(cache:, key: klass.name.underscore) do |relation_ids, loader|
            scope = klass.where(id: relation_ids)

            scope = if klass.include?(Decidim::HasComponent)
                      scope.where(id: relation_ids).includes(:component).where.not(decidim_components: { published_at: nil })
                    elsif klass.reflect_on_association(:organization)
                      scope.where(id: relation_ids).includes(:organization)
                    elsif klass_name == "Decidim::Comments::Comment"
                      scope.where(id: relation_ids).includes([:moderation, :root_commentable])
                    else
                      scope
                    end

            scope = scope.published if klass.include?(Decidim::Publicable)

            scope.each { |relation| loader.call(relation.id, relation) }
          end
        end

        def self.ransackable_attributes(auth_object = nil)
          return [] unless auth_object&.admin?

          %w(created_at user_id resource_type action)
        end

        def self.ransackable_scopes(auth_object = nil)
          base = [:with_resource_type, :user_with_role, :with_event_title_or_offer_title]
          return base unless auth_object&.admin?

          # Add extra scopes for admins for the admin panel searches
          base
        end
      end
    end
  end
end
