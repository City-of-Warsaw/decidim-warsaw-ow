# frozen_string_literal: true

module Decidim
  module Bulletin
    module Admin
      # A form object used to collect the data for exporting bulletin list subscriptions.
      class ExportBulletinListSubscriptionsForm < Decidim::Form
        mimic :export_bulletin_list_subscriptions

        attribute :format, String

        validates :format, inclusion: { in: %w(csv xlsx) }

        def format
          super&.downcase
        end
      end
    end
  end
end