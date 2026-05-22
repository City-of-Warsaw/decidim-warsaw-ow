module Decidim
  module Volunteering
    class CreateOrganizerPraise < Decidim::Command
      def initialize(user, application)
        @user = user
        @application = application
      end

      def call
        return broadcast(:invalid) if @user.blank? || @application.blank?

        @organizer_praise = Decidim::Volunteering::OrganizerPraise.new(user: @user, offer: @application.offer)
        @organizer_praise.save!

        send_notification_to_organizers

        broadcast(:ok, @organizer_praise)
      end

      private

      attr_reader :user, :application, :organizer_praise

      # Notify all organizers of the institution about the new praise
      def send_notification_to_organizers
        offer = application.offer
        
        # Get all organizers for this offer's institution
        affected_users = offer.institution.organizers.map(&:user).uniq

        return if affected_users.empty?

        # Publish notification event
        # IMPORTANT: Use offer as resource (not organizer_praise) to avoid cascade deletion
        Decidim::EventsManager.publish(
          event: "decidim.events.volunteering.offers.new_organizer_praise",
          event_class: Decidim::Volunteering::Offers::Admin::Offers::NewOrganizerPraiseEvent,
          resource: offer,
          affected_users: affected_users,
          extra: {
            offer_id: offer.id,
            offer_title: offer.title,
            organizer_praise_id: organizer_praise.id,
            volunteer_name: "#{user.additional_data&.first_name} #{user.additional_data&.last_name}".strip
          }
        )
      end
    end
  end
end
