# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Tags
        module Admin
          class BulkAssignTagToOfferApplications < Decidim::Command
            include Decidim::Volunteering::Offers::VolunteerLimits

            def initialize(offer, user, tag, application_ids)
              @offer = offer
              @user = user
              @tag = tag
              @application_ids = application_ids
            end

            def call
              return broadcast(:invalid, :tag_not_found) unless @tag.present?

              skipped_count = 0
              assigned_count = 0
              
              transaction do
                applications = Decidim::Volunteering::Offers::OfferApplication.where(id: @application_ids)
                return broadcast(:invalid, :application_not_found) unless applications.length > 0

                # Assign the tag to the application
                applications.each do |application|
                  if application.offer_tags.exists?(name: @tag.name)
                    next
                  end

                  # Check if adding this tag would exceed the limit
                  if application.offer_tags.count >= MAX_TAGS_PER_VOLUNTEER
                    Rails.logger.warn "Skipping tag assignment for application #{application.id}: max tags limit (#{MAX_TAGS_PER_VOLUNTEER}) reached"
                    skipped_count += 1
                    next
                  end

                  application.offer_tags << @tag
                  application.save!
                  assigned_count += 1
                end
              end

              if skipped_count > 0
                broadcast(:ok_with_skipped, @tag, skipped_count, assigned_count)
              else
                broadcast(:ok, @tag)
              end
            end

            private


          end
        end
      end
    end
  end
end
