# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    class SoftDeleteResources < ::Decidim::Command
      # Initializes the command.
      #
      # @param resource [ActiveRecord::Base] the resource to soft delete.
      # @param current_user [Decidim::User] the current user.
      def initialize(resources, current_user)
        @resources = resources
        @current_user = current_user
      end

      # Soft deletes the resource.
      #
      # Broadcasts :ok if successful, :invalid otherwise.
      def call
        soft_delete_resources

        broadcast(:ok, resources)
      rescue Decidim::Commands::HookError, StandardError
        broadcast(:invalid)
      end

      protected

      attr_reader :resources, :current_user

      def soft_delete_resources
        resources.each do |resource|
          Decidim.traceability.perform_action!(
            :soft_delete,
            resource,
            current_user
          ) do
            resource.deleted_at = Time.current
            resource.status = :deleted
            resource.save!
          end
        end
      end
    end
  end
end
