# frozen_string_literal: true

module Decidim
  module Volunteering
    # Helper methods for work cards
    module WorkCardsHelper
      # Formats decimal hours to "Xh Ymin" format
      # @param decimal_hours [Float, Integer] Hours in decimal format (e.g., 2.5 for 2h 30min)
      # @return [String] Formatted string like "2h 30min" or "2h" or "30min"
      def format_work_hours(decimal_hours)
        return "0min" if decimal_hours.nil? || decimal_hours.zero?

        total_minutes = (decimal_hours * 60).round
        hours = total_minutes / 60
        minutes = total_minutes % 60

        parts = []
        parts << "#{hours}h" if hours > 0
        parts << "#{minutes}min" if minutes > 0

        parts.join(" ")
      end
    end
  end
end
