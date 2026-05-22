module Decidim
  module Volunteering
    module Offers
      class OfferCatalog < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_catalogs"

        include Decidim::Loggable

        ALLOWED_SORT_DIRECTIONS = %w[asc desc ASC DESC].freeze

        belongs_to :user, class_name: "Decidim::User", foreign_key: "decidim_user_id"
        belongs_to :offer, class_name: "Decidim::Volunteering::Offer", foreign_key: "decidim_volunteering_offer_id"
        has_many :offer_files, class_name: "Decidim::Volunteering::Offers::OfferFile", foreign_key: "decidim_volunteering_catalog_id", dependent: :destroy

        scope :sort_by_name, ->(dir = :asc) { order(name: dir) }
        scope :sort_by_files_count, lambda { |dir = :asc|
          safe_dir = ALLOWED_SORT_DIRECTIONS.include?(dir.to_s) ? dir.to_s.upcase : "ASC"
          left_joins(:offer_files).group(:id).order("COUNT(decidim_volunteering_offer_files.id) #{safe_dir}")
        }
        scope :sort_by_user, lambda { |dir = :asc|
          safe_dir = ALLOWED_SORT_DIRECTIONS.include?(dir.to_s) ? dir.to_s.upcase : "ASC"
          joins("LEFT JOIN decidim_users ON decidim_users.id = decidim_volunteering_offer_catalogs.decidim_user_id")
            .order("COALESCE(decidim_users.name, '') #{safe_dir}")
        }
        scope :sort_by_created_at, ->(dir = :asc) { order(created_at: dir) }

        def files_count
          offer_files.count
        end

        def restricted_sharing?
          share["share"] != Decidim::Volunteering::Offers::Enums::OfferRepositoryShareOption::ALL
        end

        def shared_for_all?
          share["share"] == Decidim::Volunteering::Offers::Enums::OfferRepositoryShareOption::ALL
        end

        def self.log_presenter_class_for(_log)
          Decidim::Volunteering::Offers::AdminLog::OfferCatalogPresenter
        end
      end
    end
  end
end
