# frozen_string_literal: true

module Decidim
  module Volunteering
    module PagesHelper

      def contact_page
        @contact_page ||= Decidim::StaticPage.find_by(slug: "kontakt")
      end

      def contact_page_url
        return unless contact_page

        decidim.page_url(contact_page, host: @organization.host)
      end
    end
  end
end
