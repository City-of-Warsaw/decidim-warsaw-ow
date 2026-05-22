module Decidim
  module Volunteering
    module Offers
      module Admin
        class WorkCardReportForm < Decidim::Form
          attribute :date_from, Date, default: Date.current
          attribute :date_to, Date, default: Date.current
          attribute :format, String, default: "pdf"

          validates :date_from, presence: true
          validates :date_to, presence: true
        end
      end
    end
  end
end
