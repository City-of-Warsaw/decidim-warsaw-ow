# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    class SoftDeleteResource < ::Decidim::Command
      # Initializes the command.
      #
      # @param resource [ActiveRecord::Base] the resource to soft delete.
      # @param current_user [Decidim::User] the current user.
      def initialize(resource, current_user)
        @resource = resource
        @current_user = current_user
      end

      # Soft deletes the resource.
      #
      # Broadcasts :ok if successful, :invalid otherwise.
      def call
        if resource.deleted?
          permanent_delete_resource
        else
          soft_delete_resource
        end

        broadcast(:ok, resource)
      rescue Decidim::Commands::HookError, StandardError
        broadcast(:invalid)
      end

      protected

      attr_reader :resource, :current_user

      def permanent_delete_resource
        Decidim.traceability.perform_action!(
          :delete,
          resource,
          current_user
        ) do
          resource.destroy!
        end
      end

      def soft_delete_resource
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
