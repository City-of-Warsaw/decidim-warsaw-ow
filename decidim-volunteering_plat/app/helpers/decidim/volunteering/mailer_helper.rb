# frozen_string_literal: true

module Decidim
  module Volunteering
    module MailerHelper

      def highlight_text(content)
        content_tag(:strong, content)
      end
    end
  end
end
