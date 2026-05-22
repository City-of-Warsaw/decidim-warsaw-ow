# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module Archivable
      extend ActiveSupport::Concern

      included do

        scope :archived, -> { where(status: :archived) }

        scope :not_archived, -> { where.not(status: :archived) }

        def archived?
          status&.to_sym == :archived
        end
      end
    end
  end
end
