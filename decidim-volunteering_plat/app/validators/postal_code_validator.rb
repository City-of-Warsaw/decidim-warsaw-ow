# frozen_string_literal: true

class PostalCodeValidator < ActiveModel::EachValidator

  FORMAT_PATTERN = /\A\d{2}-?\d{3}\z/

  def validate_each(record, attribute, value)
    return false if value.blank?

    record.errors.add(attribute, options[:message] || :invalid_postal_code) unless FORMAT_PATTERN.match(value)
  end
end
