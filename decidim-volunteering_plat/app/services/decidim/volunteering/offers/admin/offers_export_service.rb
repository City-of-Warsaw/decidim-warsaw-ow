# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        # Builds the offers list export (CSV or Excel) from an already filtered relation.
        # Table columns follow the admin offers list. Detail columns are file-only.
        class OffersExportService
          include Decidim::TranslatableAttributes
          include Decidim::Volunteering::Offers::Admin::OffersHelper

          LIST_SCOPE = "decidim.volunteering.admin.offers_list"
          EXPORT_SCOPE = "#{LIST_SCOPE}.export.columns".freeze
          PARTICIPATION_FORMS = {
            "exact_address" => "on_site",
            "districts" => "on_site",
            "online" => "online",
            "away" => "away"
          }.freeze

          def initialize(offers:, format:, filename_prefix: "oferty")
            @offers = offers
            @format = format.to_s.downcase
            @filename_prefix = filename_prefix
          end

          def call
            exported = Decidim::DataExportService.new(
              data: rows,
              headers:,
              format:,
              filename:
            )

            {
              content: exported.call,
              filename: exported.filename_with_extension,
              content_type: exported.content_type
            }
          end

          private

          attr_reader :offers, :format, :filename_prefix

          def headers
            [
              I18n.t("offer_name", scope: LIST_SCOPE),
              I18n.t("organizer", scope: LIST_SCOPE),
              I18n.t("models.offers.fields.created_at", scope: "decidim.volunteering.admin"),
              I18n.t("visibility_end_date", scope: LIST_SCOPE),
              I18n.t("offer_type", scope: LIST_SCOPE),
              I18n.t("registration_method", scope: LIST_SCOPE),
              I18n.t("visits", scope: LIST_SCOPE),
              I18n.t("status_label", scope: LIST_SCOPE),
              I18n.t("recipients", scope: EXPORT_SCOPE),
              I18n.t("categories", scope: EXPORT_SCOPE),
              I18n.t("districts", scope: EXPORT_SCOPE),
              I18n.t("engagement_type", scope: EXPORT_SCOPE),
              I18n.t("participation_form", scope: EXPORT_SCOPE),
              I18n.t("volunteer_age", scope: EXPORT_SCOPE),
              I18n.t("group_min_size", scope: EXPORT_SCOPE),
              I18n.t("group_max_size", scope: EXPORT_SCOPE)
            ]
          end

          def rows
            offers.map { |offer| row_for(offer) }
          end

          def row_for(offer)
            source = detail_source(offer)

            [
              display_or_missing(offer, translated_attribute(offer_display_title(offer))),
              display_or_missing(offer, offer.institution&.display_name),
              format_date(offer, offer.created_at),
              format_date(offer, offer_display_visibility_end_date(offer)),
              offer_type_label(offer),
              registration_method_label(offer),
              offer.visits,
              I18n.t(offer.status, scope: "decidim.volunteering.offers.offer_status"),
              display_or_missing(offer, joined_labels(source.recipients) { |key| I18n.t(key, scope: LIST_SCOPE) }.presence),
              display_or_missing(offer, category_labels(source).presence),
              display_or_missing(offer, district_names(source).presence),
              display_or_missing(offer, joined_labels(source.offer_types) { |key| I18n.t(key, scope: "decidim.volunteering.offers.type_of_offers") }.presence),
              display_or_missing(offer, participation_form_label(source)),
              display_or_missing(offer, volunteer_age_label(source)),
              *group_size_values(source)
            ]
          end

          def detail_source(offer)
            revision = if offer.drafts.loaded?
                         offer.drafts.find { |draft| draft.status == "revision" }
                       else
                         offer.drafts.find_by(status: "revision")
                       end

            revision || offer
          end

          def offer_type_label(offer)
            recipients = offer_display_recipients(offer)
            return display_or_missing(offer, nil) if recipients.blank?

            key = recipients[0] == "individuals" ? "individual_offer" : "group_offer"
            I18n.t(key, scope: LIST_SCOPE)
          end

          def registration_method_label(offer)
            method = offer_display_registration_method(offer)
            return display_or_missing(offer, nil) if method.blank?

            I18n.t(method, scope: LIST_SCOPE)
          end

          def format_date(offer, value)
            return display_or_missing(offer, nil) if value.blank?

            I18n.l(value, format: :short)
          end

          def display_or_missing(offer, value)
            offer_display_value(offer, value)
          end

          def category_labels(source)
            source.categories.filter_map { |category| translated_attribute(category.title).presence }.join(", ")
          end

          def district_names(source)
            keys = Array(source.districts).compact_blank
            keys << source.address_district if source.address_district.present? && keys.exclude?(source.address_district)
            keys.filter_map { |key| district_labels[key] || key }.join(", ")
          end

          def district_labels
            @district_labels ||= Decidim::VolunteeringPlat::Districts.districts.to_h
          end

          def participation_form_label(source)
            key = PARTICIPATION_FORMS[source.location_type]
            return if key.blank?

            I18n.t(key, scope: "decidim.volunteering.offers.filters.participation_form_type")
          end

          def volunteer_age_label(source)
            key = Decidim::Volunteering::Offer::VOLUNTEER_AGE.key(source.volunteer_age)
            return if key.blank?

            I18n.t(key, scope: "decidim.volunteering.offers.volunteer_age")
          end

          def group_size_values(source)
            return [nil, nil] unless source.group_offer?

            [source.group_min_size, source.group_max_size]
          end

          def joined_labels(values)
            Array(values).compact_blank.filter_map { |value| yield(value).presence }.join(", ")
          end

          def filename
            "#{filename_prefix}_#{Time.current.strftime("%Y%m%d_%H%M%S")}"
          end
        end
      end
    end
  end
end
