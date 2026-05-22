# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Tags
        module Admin
          class RemoveTagFromOfferApplication < Decidim::Command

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

                # Check if the tag is assigned to the application
                unless application.offer_tags.exists?(name: @tag.name)
                  return broadcast(:invalid, :tag_not_assigned)
                end

                # Remove the tag from the application
                application.offer_tags.delete(@tag)
                application.save!
              end

              broadcast(:ok, @tag)
            end
          end
        end
      end
    end
  end
end
