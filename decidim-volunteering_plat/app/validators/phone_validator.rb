# frozen_string_literal: true

class PhoneValidator < ActiveModel::EachValidator

  FORMAT_PATTERN = /^(?:\+\d[\d ]{0,13}|\d[\d ]{0,14})$/.freeze

  def validate_each(record, attribute, value)

    return false if value.blank?

    record.errors.add(attribute, options[:message] || :invalid_phone_number) unless FORMAT_PATTERN.match(value)
  end
end
