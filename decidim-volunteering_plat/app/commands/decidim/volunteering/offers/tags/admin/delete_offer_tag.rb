# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Tags
        module Admin
          class DeleteOfferTag < Decidim::Command

            def initialize(offer, user, tag)
              @offer = offer
              @user = user
              @tag = tag
            end

            def call
              return broadcast(:invalid, :tag_not_found) unless @tag.present?

              transaction do
                tag.destroy
              end

              broadcast(:ok, @offer)
            end


          end
        end
      end
    end
  end
end
