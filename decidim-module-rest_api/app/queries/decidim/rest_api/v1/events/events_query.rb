# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      module Events
        class EventsQuery < Decidim::Query

          include Decidim::SqlSanitizer
          include SortableQuery

          attr_reader :organization

          def initialize(organization, options)
            @organization = organization
            @options = options
          end

          def query
            base_query = Volunteering::Event.where(organization:)
                                            .includes(user: { additional_data: :partner_organization })
                                            .where("registration_start_date <= :current_date AND registration_end_date >= :current_date", current_date: Time.zone.now)
                                            .distinct
            base_query = filter_by_main_category(base_query) if @options[:main_category].present?
            base_query = filter_by_recipients(base_query) if @options[:recipients].present?
            base_query = filter_title_by_locale(base_query) if @options[:query].present?
            base_query = filter_by_registration_start_after(base_query) if @options[:starts_after].present?
            base_query = filter_by_registration_start_before(base_query) if @options[:starts_before].present?
            sort_query(base_query)
          end

          def self.for(organization, options)
            new(organization, options).query
          end

          private

          def allowed_sort_by_options
            %w(created_at event_start_date title)
          end

          def default_sort_by_option
            "event_start_date"
          end

          def filter_by_main_category(query)
            query.where("main_category = :category", category: @options[:main_category])
          end

          def filter_by_recipients(query)
            return query unless valid_recipient?(@options[:recipients])

            query.where("? = ANY(recipients)", role_name(@options[:recipients]))
          end

          def filter_by_registration_start_after(query)
            query.where("decidim_volunteering_events.event_start_date >= ?", @options[:starts_after])
          end

          def filter_by_registration_start_before(query)
            query.where("decidim_volunteering_events.event_start_date <= ?", @options[:starts_before])
          end

          def filter_title_by_locale(query)
            locale = safe_locale(@options[:locale])
            query.where("decidim_volunteering_events.title->>? ILIKE ?", locale, "%#{@options[:query]}%")
          end

          def valid_recipient?(recipient)
            allowed_recipients = %w(volunteer organizer)
            recipient.present? && allowed_recipients.include?(recipient)
          end

          def role_name(role)
            "vplat_#{role}"
          end
        end
      end
    end
  end
end
