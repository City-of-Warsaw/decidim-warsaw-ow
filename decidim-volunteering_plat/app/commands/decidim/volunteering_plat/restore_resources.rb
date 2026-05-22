# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    class RestoreResources < ::Decidim::Command
      # Initializes the command.
      #
      # @param resource [ActiveRecord::Base] the resource to restore.
      # @param current_user [Decidim::User] the current user.
      def initialize(resources, current_user)
        @resources = resources
        @current_user = current_user
      end

      # Restores the resource.
      #
      # Broadcasts :ok if successful, :invalid otherwise.
      def call
        return broadcast(:invalid) if invalid?

        restore_resources

        broadcast(:ok, resources)
      rescue Decidim::Commands::HookError, StandardError
        broadcast(:invalid)
      end

      protected

      attr_reader :resources, :current_user

      def invalid? = false

      def restore_resources
        resources.each do |resource|
          Decidim.traceability.perform_action!(
            :restore,
            resource,
            current_user
          ) do
            resource.status = :active
            resource.deleted_at = nil
            resource.save!
          end
        end
      end
    end
  end
end
