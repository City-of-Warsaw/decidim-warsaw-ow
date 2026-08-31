# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Admin
        class TargetGroupRecipientsPreviewService
          CONTEXTS = {
            "repository_share" => TargetGroupRecipientsPreview::Strategies::RepositoryShare,
            "repository_inherited_share" => TargetGroupRecipientsPreview::Strategies::InheritedCatalogShare,
            "survey" => TargetGroupRecipientsPreview::Strategies::Survey,
            "offer_event" => TargetGroupRecipientsPreview::Strategies::OfferEvent
          }.freeze

          class UnknownContextError < StandardError; end

          def self.call(offer:, context:, params: {})
            new(offer: offer, context: context, params: params).call
          end

          def initialize(offer:, context:, params: {})
            @offer = offer
            @context = context.to_s
            @params = params
          end

          def call
            strategy_class.call(offer: offer, params: params)
          end

          def self.available_contexts
            CONTEXTS.keys
          end

          private

          attr_reader :offer, :context, :params

          def strategy_class
            CONTEXTS.fetch(context) { raise UnknownContextError, "Unknown target group recipients preview context: #{context}" }
          end
        end
      end
    end
  end
end
