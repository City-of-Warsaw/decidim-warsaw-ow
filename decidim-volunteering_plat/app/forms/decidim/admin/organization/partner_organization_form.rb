# frozen_string_literal: true

module Decidim
  module Admin
    module Organization
      class PartnerOrganizationForm < Decidim::Form
        attribute :name, String

        validates :name, presence: true
      end
    end
  end
end
