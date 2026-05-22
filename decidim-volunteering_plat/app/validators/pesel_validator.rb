# frozen_string_literal: true

# PeselVerificator handles the
class PeselValidator < ActiveModel::EachValidator

  def initialize(options)
    super
  end


  def validate_each(record, attribute, value)
    unless valid_pesel?(value)
      record.errors.add(attribute, options[:message] || :invalid_pesel)
    end
  end

  private

  def valid_pesel?(value)
    Decidim::VolunteeringPlat::PeselService.new.valid_pesel?(value)
  end
end
