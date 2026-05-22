module Decidim
  module Volunteering
    module Offers
      module Admin
        module OfferFilesSortable
          extend ActiveSupport::Concern

          ALLOWED_SORT_DIRECTIONS = %w[asc desc ASC DESC].freeze

          included do
            include Decidim::VolunteeringPlat::Sortable

            def default_sort_option
              :created_at_desc
            end

            def sort_options
              [:name_asc, :name_desc, :catalog_asc, :catalog_desc, :user_asc, :user_desc, :share_asc, :share_desc, :created_at_asc, :created_at_desc]
            end

            def order(files)
              @sort_name, @sort_dir = params[:q]&.[](:s)&.split(" ")
              safe_dir = OfferFilesSortable::ALLOWED_SORT_DIRECTIONS.include?(@sort_dir.to_s) ? @sort_dir : "asc"

              case @sort_name
              when "name"
                files.sort_by_name(safe_dir)
              when "catalog"
                files.joins("LEFT JOIN decidim_volunteering_offer_catalogs ON decidim_volunteering_offer_catalogs.id = decidim_volunteering_offer_files.decidim_volunteering_catalog_id")
                     .order(Arel.sql("decidim_volunteering_offer_catalogs.name #{safe_dir.upcase}"))
              when "user"
                files.sort_by_user(safe_dir)
              when "share"
                files.sort_by_share(safe_dir)
              else
                files.sort_by_created_at(safe_dir.presence || :desc)
              end
            end
          end
        end
      end
    end
  end
end
