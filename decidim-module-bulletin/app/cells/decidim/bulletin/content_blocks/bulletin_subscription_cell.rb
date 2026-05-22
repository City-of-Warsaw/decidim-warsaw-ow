# frozen_string_literal: true

module Decidim
  module Bulletin
    module ContentBlocks
      class BulletinSubscriptionCell < Decidim::ViewModel
        include Decidim::IconHelper

        def show
          render
        end

        def bulletin_list_id
          model.settings.bulletin_list_id
        end

        def bulletin_list
          @bulletin_list ||= Decidim::Bulletin::List.find_by(id: bulletin_list_id)
        end

        def title
          translated_attribute(model.settings.title)
        end

        def subtitle
          translated_attribute(model.settings.subtitle)
        end

        def button_text
          translated_attribute(model.settings.button_text)
        end

        def form_object
          @form_object ||= Decidim::Bulletin::AnonymousSubscriptionForm.new
        end

        private

        def current_scope
          "decidim.bulletin.content_blocks.bulletin_subscription"
        end
      end
    end
  end
end
