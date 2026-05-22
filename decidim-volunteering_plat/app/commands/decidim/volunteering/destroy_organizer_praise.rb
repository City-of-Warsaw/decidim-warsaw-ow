# frozen_string_literal: true

module Decidim
  module Volunteering
    class DestroyOrganizerPraise < Decidim::Commands::DestroyResource
      def initialize(current_user, application)
        @current_user = current_user
        @application = application
        @organizer_praise = Decidim::Volunteering::OrganizerPraise.find_by(offer: application.offer, user: @current_user)
      end

      def call
        destroy_organizer_praise!
        broadcast(:ok, @application)
      end

      attr_reader :organizer_praise, :current_user, :application

      private

      def destroy_organizer_praise!
        Decidim.traceability.perform_action!(:delete, organizer_praise, current_user) do
          organizer_praise.destroy!
        end
      end
    end
  end
end
