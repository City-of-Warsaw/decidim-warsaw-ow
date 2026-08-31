# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module DateHelper
      DAY_SECONDS = 24 * 60 * 60
      HOUR_SECONDS = 60 * 60
      MINUTE_SECONDS = 60

      def dates_diff_in_days_from_now(date)
        (date.to_date - Time.zone.today.to_date).to_i
      end

      # Returns remaining recruitment time using floor rounding.
      # Never returns zero for a unit — falls through to a smaller unit or expired.
      #
      # @return [Hash] keys: :unit (:days, :hours, :minutes, :seconds, :expired), :count (Integer)
      def remaining_time_parts(ends_at, now: Time.zone.now)
        seconds = (ends_at.to_time - now).floor
        return { unit: :expired, count: 0 } if seconds <= 0
        return { unit: :days, count: seconds / DAY_SECONDS } if seconds >= DAY_SECONDS
        return { unit: :hours, count: seconds / HOUR_SECONDS } if seconds >= HOUR_SECONDS
        return { unit: :minutes, count: seconds / MINUTE_SECONDS } if seconds >= MINUTE_SECONDS

        { unit: :seconds, count: seconds }
      end

      def remaining_time_expired?(ends_at, now: Time.zone.now)
        remaining_time_parts(ends_at, now: now)[:unit] == :expired
      end

      def offer_card_remaining_time_text(ends_at, now: Time.zone.now)
        parts = remaining_time_parts(ends_at, now: now)
        return I18n.t("decidim.volunteering.offers.remaining_time_to_join.expired") if parts[:unit] == :expired

        I18n.t(
          "decidim.volunteering.offers.remaining_time_to_join.text.#{parts[:unit]}",
          count: parts[:count]
        )
      end

      def offer_card_remaining_time_counter(ends_at, now: Time.zone.now)
        parts = remaining_time_parts(ends_at, now: now)
        return "" if parts[:unit] == :expired

        I18n.t(
          "decidim.volunteering.offers.remaining_time_to_join.time.#{parts[:unit]}",
          count: parts[:count]
        )
      end

      def offer_details_remaining_time_label(ends_at, now: Time.zone.now)
        parts = remaining_time_parts(ends_at, now: now)
        return I18n.t("decidim.volunteering.offers.offer_valid.expired") if parts[:unit] == :expired

        date = I18n.l(ends_at.to_date, format: :long)

        I18n.t(
          "decidim.volunteering.offers.offer_valid.#{parts[:unit]}",
          count: parts[:count],
          date: date
        )
      end

      def remaining_time_countdown_i18n(mode:, ends_at: nil)
        case mode.to_sym
        when :card
          card_countdown_i18n
        when :details
          details_countdown_i18n(ends_at)
        else
          {}
        end
      end

      private

      def card_countdown_i18n
        {
          text: {
            days: unit_i18n("decidim.volunteering.offers.remaining_time_to_join.text.days"),
            hours: unit_i18n("decidim.volunteering.offers.remaining_time_to_join.text.hours"),
            minutes: unit_i18n("decidim.volunteering.offers.remaining_time_to_join.text.minutes"),
            seconds: unit_i18n("decidim.volunteering.offers.remaining_time_to_join.text.seconds")
          },
          time: {
            days: unit_i18n("decidim.volunteering.offers.remaining_time_to_join.time.days"),
            hours: unit_i18n("decidim.volunteering.offers.remaining_time_to_join.time.hours"),
            minutes: unit_i18n("decidim.volunteering.offers.remaining_time_to_join.time.minutes"),
            seconds: unit_i18n("decidim.volunteering.offers.remaining_time_to_join.time.seconds")
          },
          expired: I18n.t("decidim.volunteering.offers.remaining_time_to_join.expired")
        }
      end

      def details_countdown_i18n(ends_at)
        date = ends_at.present? ? I18n.l(ends_at.to_date, format: :long) : ""
        {
          days: unit_i18n("decidim.volunteering.offers.offer_valid.days"),
          hours: unit_i18n("decidim.volunteering.offers.offer_valid.hours"),
          minutes: unit_i18n("decidim.volunteering.offers.offer_valid.minutes"),
          seconds: unit_i18n("decidim.volunteering.offers.offer_valid.seconds"),
          expired: I18n.t("decidim.volunteering.offers.offer_valid.expired"),
          date: date
        }
      end

      def unit_i18n(scope)
        {
          one: I18n.t("#{scope}.one"),
          few: I18n.t("#{scope}.few", default: :undefined_plural),
          many: I18n.t("#{scope}.many", default: :undefined_plural),
          other: I18n.t("#{scope}.other")
        }.reject { |_key, value| value == :undefined_plural }
      end
    end
  end
end
