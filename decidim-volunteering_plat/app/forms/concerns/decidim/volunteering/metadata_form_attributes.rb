# frozen_string_literal: true

module Decidim
  module Volunteering
    module MetadataFormAttributes
      extend ActiveSupport::Concern

      include TranslatableAttributes

      included do
        translatable_attribute :meta_title, String
        translatable_attribute :meta_description, String
      end
    end
  end
end
