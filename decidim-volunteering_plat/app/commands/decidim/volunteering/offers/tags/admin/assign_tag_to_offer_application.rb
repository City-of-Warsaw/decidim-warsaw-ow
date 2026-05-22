# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Tags
        module Admin
          class AssignTagToOfferApplication < Decidim::Command
            include Decidim::Volunteering::Offers::VolunteerLimits

            def initialize(offer, user, tag, application_id)
              @offer = offer
              @user = user
              @tag = tag
              @application_id = application_id
            end

            def call
              return broadcast(:invalid, :tag_not_found) unless @tag.present?

              transaction do
                application = Decidim::Volunteering::Offers::OfferApplication.find(@application_id)
                return broadcast(:invalid, :application_not_found) unless application

                # Check if the tag is already assigned to the application
                if application.offer_tags.exists?(name: @tag.name)
                  return broadcast(:invalid, :tag_already_assigned)
                end

                # Check if adding this tag would exceed the limit
                if application.offer_tags.count >= MAX_TAGS_PER_VOLUNTEER
                  return broadcast(:invalid, :max_tags_exceeded)
                end

                # Assign the tag to the application
                application.offer_tags << @tag
                application.save!
              end

              broadcast(:ok, @tag)
            end

            private


          end
        end
      end
    end
  end
end
