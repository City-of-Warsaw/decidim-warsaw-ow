# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module DecidimJsMessagesHelper
      def push_extra_messages(hash)
        @_extra_messages ||= {}
        @_extra_messages.deep_merge!(hash)
      end

      def extra_messages
        @_extra_messages || {}
      end
    end
  end
end
