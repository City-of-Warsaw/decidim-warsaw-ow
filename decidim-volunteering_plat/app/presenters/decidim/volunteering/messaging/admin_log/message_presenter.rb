# frozen_string_literal: true

module Decidim
  module Volunteering
    module Messaging
      module AdminLog
        # This class holds the logic to present a `Decidim::Volunteering::Messaging::Message`
        # for the `AdminLog` log.
        #
        # Usage should be automatic and you shouldn't need to call this class
        # directly, but here's an example:
        #
        #    action_log = Decidim::ActionLog.last
        #    view_helpers # => this comes from the views
        #    MessagePresenter.new(action_log, view_helpers).present
        class MessagePresenter < Decidim::Log::BasePresenter
          include Rails.application.routes.url_helpers

          private

          def action_string
            case action
            when "create", "update", "delete", "send"
              "decidim.volunteering.messaging.admin_log.message.#{action}"
            else
              super
            end
          end

          def i18n_labels_scope
            "activemodel.attributes.volunteering_message"
          end

          def has_diff?
            %w(update).include?(action.to_s)
          end
        end
      end
    end
  end
end
