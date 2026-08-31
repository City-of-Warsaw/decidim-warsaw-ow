# frozen_string_literal: true

class KrsValidator < ActiveModel::EachValidator

  FORMAT_PATTERN = /^\d{10}$/

  def validate_each(record, attribute, value)
    return false if value.blank?

    record.errors.add(attribute, options[:message] || :invalid_length) unless FORMAT_PATTERN.match(value)
  end
end
