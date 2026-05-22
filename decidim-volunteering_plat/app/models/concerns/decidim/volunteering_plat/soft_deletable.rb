# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module SoftDeletable
      extend ActiveSupport::Concern

      included do

        scope :deleted_at_desc, -> { order(deleted_at: :desc) }

        scope :deleted, -> { where(status: :deleted) }

        scope :not_deleted, -> { where(status: nil).or(where.not(status: :deleted)) }

        def deleted?
          status&.to_sym == :deleted
        end
      end
    end
  end
end
