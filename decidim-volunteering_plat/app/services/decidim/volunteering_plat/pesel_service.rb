# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    class PeselService

      def valid_pesel?(pesel)
        return false unless valid_format?(pesel)

        digits = pesel.chars.map(&:to_i)
        weights = [1, 3, 7, 9, 1, 3, 7, 9, 1, 3]

        checksum = weights.each_with_index.sum { |weight, index| weight * digits[index] } % 10
        control_digit = (10 - checksum) % 10

        control_digit == digits.last
      end

      def extract_birth_date_from_pesel(pesel)
        return nil unless valid_format?(pesel)

        year = pesel[0..1].to_i
        month = pesel[2..3].to_i
        day = pesel[4..5].to_i

        case month
        when 1..12
          year += 1900
        when 21..32
          year += 2000
          month -= 20
        when 41..52
          year += 2100
          month -= 40
        when 61..72
          year += 2200
          month -= 60
        when 81..92
          year += 1800
          month -= 80
        else
          return nil
        end

        begin
          Date.new(year, month, day)
        rescue ArgumentError
          nil
        end
      end

      private

      def valid_format?(pesel)
        pesel.is_a?(String) && pesel.match?(/\A\d{11}\z/)
      end
    end
  end
end
