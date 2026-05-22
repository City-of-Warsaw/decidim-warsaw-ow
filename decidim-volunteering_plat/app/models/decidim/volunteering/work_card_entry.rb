module Decidim
  module Volunteering
    class WorkCardEntry < ApplicationRecord
      self.table_name = "decidim_volunteering_work_card_entries"

      include Decidim::Loggable
      include Decidim::TranslatableResource

      attr_accessor :deleted
      translatable_fields :event_name

      before_save :calculate_hours

      belongs_to :work_card, class_name: "Decidim::Volunteering::WorkCard"
      belongs_to :offer_event, class_name: "Decidim::Volunteering::Offers::OfferEvent", optional: true, dependent: :destroy

      def self.log_presenter_class_for(_log)
        Decidim::Volunteering::Offers::AdminLog::OfferWorkCardPresenter
      end

      private

      def calculate_hours
        return unless start_date && end_date
        
        # Calculate total minutes to maintain precision
        total_minutes = ((end_date - start_date) / 60.0).round
        # Convert back to hours with minute precision (e.g., 37 minutes = 0.6167 hours stored as decimal)
        self.hours = (total_minutes / 60.0).round(4)
      end
    end
  end
end
