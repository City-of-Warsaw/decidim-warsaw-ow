# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    module TrashableResources
      extend ActiveSupport::Concern

      included do
        helper_method :trashable_deleted_collection

        before_action :trashable_set_deleted_warning, if: :trash_zone?

        def bulk_soft_delete
          enforce_permission_to(:soft_delete, trashable_deleted_resource_type)

          Decidim::VolunteeringPlat::SoftDeleteResources.call(trashable_deleted_resources, current_user) do
            on(:ok) do
              flash[:notice] = I18n.t("soft_delete.success", scope: trashable_i18n_scope, resource_name: human_readable_resource_name.capitalize)
              redirect_to_resource_index
            end

            on(:invalid) do
              flash[:alert] = I18n.t("soft_delete.invalid", scope: trashable_i18n_scope, resource_name: human_readable_resource_name)
              redirect_to_resource_index
            end
          end
        end

        def bulk_restore
          enforce_permission_to(:restore, trashable_deleted_resource_type)

          Decidim::VolunteeringPlat::RestoreResources.call(trashable_deleted_resources, current_user) do
            on(:ok) do
              flash[:notice] = I18n.t("restore.success", scope: trashable_i18n_scope, resource_name: human_readable_resource_name.capitalize)
              redirect_to_resource_trash
            end

            on(:invalid) do
              flash[:alert] = I18n.t("restore.invalid", scope: trashable_i18n_scope, resource_name: human_readable_resource_name)
              redirect_to_resource_trash
            end
          end
        end

        # i18n-tasks-use t('decidim.admin.trash_management.soft_delete.invalid')
        # i18n-tasks-use t('decidim.admin.trash_management.soft_delete.success')
        def soft_delete
          enforce_permission_to(:soft_delete, trashable_deleted_resource_type)

          Decidim::VolunteeringPlat::SoftDeleteResource.call(trashable_deleted_resource, current_user) do
            on(:ok) do
              flash[:notice] = I18n.t("soft_delete.success", scope: trashable_i18n_scope, resource_name: human_readable_resource_name.capitalize)
              redirect_to_resource_index
            end

            on(:invalid) do
              flash[:alert] = I18n.t("soft_delete.invalid", scope: trashable_i18n_scope, resource_name: human_readable_resource_name)
              redirect_to_resource_index
            end
          end
        end

        # i18n-tasks-use t('decidim.admin.trash_management.restore.invalid')
        # i18n-tasks-use t('decidim.admin.trash_management.restore.success')
        def restore
          enforce_permission_to(:restore, trashable_deleted_resource_type)

          Decidim::VolunteeringPlat::RestoreResource.call(trashable_deleted_resource, current_user) do
            on(:ok) do
              flash[:notice] = I18n.t("restore.success", scope: trashable_i18n_scope, resource_name: human_readable_resource_name.capitalize)
              redirect_to_resource_trash
            end

            on(:invalid) do
              flash[:alert] = I18n.t("restore.invalid", scope: trashable_i18n_scope, resource_name: human_readable_resource_name)
              redirect_to_resource_trash
            end
          end
        end

        def manage_trash
          enforce_permission_to :manage_trash, trashable_deleted_resource_type
        end
      end

      private

      def trashable_deleted_resource_type
        raise NotImplementedError, "Return the type of the deleted resource (symbol)"
      end

      def trashable_deleted_resource
        raise NotImplementedError, "Return the deleted resource or nil"
      end

      def trashable_deleted_resources
        raise NotImplementedError, "Return the deleted resources or empty list"
      end

      def trashable_deleted_collection
        raise NotImplementedError, "Return the collection of deleted resources"
      end

      # override to customize flash messages
      def trashable_i18n_scope
        "decidim.admin.trash_management"
      end

      def resource_index_path
        raise NotImplementedError, "Return the resource index path"
      end

      def resource_trash_path
        raise NotImplementedError, "Return the resource trash index path"
      end

      # defaults to the resource name pluralized, but you can override on complex cases
      def redirect_to_resource_index
        redirect_to resource_index_path
      end

      def redirect_to_resource_trash
        redirect_to resource_trash_path
      end

      def trashable_set_deleted_warning
        flash.now[:warning] = I18n.t("deleted_warning", scope: trashable_i18n_scope, default: t("decidim.admin.manage_trash.deleted_items_warning"))
      end

      def trash_zone?
        case action_name
        when "manage_trash"
          true
        when "index", "show", "new", "edit"
          resource_trashed?
        else
          false
        end
      end

      def resource_trashed?
        trashable_deleted_resource&.deleted?
      end

      def human_readable_resource_name
        trashable_deleted_resource_type.to_s.humanize
      end
    end
  end
end
