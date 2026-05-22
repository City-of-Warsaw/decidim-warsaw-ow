module Decidim
  module Volunteering
    module Offers
      module Tags
        module Admin
          class BulkDeleteTagFromOfferApplications < Decidim::Command
            def initialize(offer, user, tag, application_ids)
              @offer = offer
              @user = user
              @tag = tag
              @application_ids = application_ids
            end

            def call
              return broadcast(:invalid, :tag_not_found) unless @tag

              transaction do
                applications = Decidim::Volunteering::Offers::OfferApplication.where(id: @application_ids)
                return broadcast(:invalid, :application_not_found) unless applications.length > 0

                applications.each do |application|
                  next unless application.offer_tags.include?(@tag)

                  application.offer_tags.delete(@tag)
                  application.save!
                end

                broadcast(:ok, applications)
              end
            end
          end
        end
      end
    end
  end
end