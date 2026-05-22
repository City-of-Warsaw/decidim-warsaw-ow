# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferPresenter < Decidim::ResourcePresenter

        def offer
          __getobj__
        end

        def title(links: false, extras: true, html_escape: false, all_locales: false)
          return unless offer

          super offer.title, links, html_escape, all_locales, extras:
        end

        def changes
          offer.versions.map do |version|

            next if DiffRenderer.new(version).diff.empty?

            version
          end
        end

        private

        def modifications
          @modifications ||= Decidim::Volunteering::OfferVersion.where(item_id: offer.id)
        end
      end
    end
  end
end
