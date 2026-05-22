# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module PaperTrailSnapshot
      extend ActiveSupport::Concern

      included do

        attr_accessor :papertrail_associations_snapshot

        before_update :store_previous_snapshot

        private

        def previous
          @previous ||= self.class.find(id)
        end

        def store_previous_snapshot
          return unless persisted?

          self.papertrail_associations_snapshot = papertrail_associations_snapshot_attributes
        end

        def papertrail_associations_snapshot_attributes
          {}
        end
      end
    end
  end
end
