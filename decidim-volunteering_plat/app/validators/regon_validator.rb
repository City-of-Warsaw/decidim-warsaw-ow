# frozen_string_literal: true

class RegonValidator < ActiveModel::EachValidator

  def validate_each(record, attribute, value)
    return false if value.blank?

    record.errors.add(attribute, options[:message] || :invalid_length) unless value.length == 9 || value.length == 14
  end
end
