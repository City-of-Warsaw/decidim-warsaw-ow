# frozen_string_literal: true

module Decidim
  # The controller to handle the user's public profile page.
  #
  # i18n-tasks-use t('decidim.profiles.show.badges')
  # i18n-tasks-use t('decidim.profiles.show.groups')
  # i18n-tasks-use t('decidim.profiles.show.group_admins')
  # i18n-tasks-use t('decidim.profiles.show.group_members')
  class ProfilesController < Decidim::ApplicationController
    include Flaggable
    include HasProfileBreadcrumb

    helper Decidim::Messaging::ConversationHelper

    helper_method :profile_holder, :active_content, :context_menu

    before_action :block_profile_access
    before_action :ensure_profile_holder
    before_action :ensure_profile_holder_is_a_group, only: [:members]
    before_action :ensure_profile_holder_is_a_user, only: [:groups, :following]
    before_action :ensure_user_not_blocked

    def show
      redirect_to profile_activity_path(nickname: params[:nickname])
    end

    def following
      @content_cell = "decidim/following"
      @title_key = "following"
      render :show
    end

    def followers
      @content_cell = "decidim/followers"
      @title_key = "followers"
      render :show
    end

    def badges
      @content_cell = "decidim/badges"
      @title_key = "badges"
      render :show
    end

    def groups
      raise ActionController::RoutingError, "User groups are not available"
    end

    def members
      raise ActionController::RoutingError, "User groups are not available"
    end

    def group_admins
      raise ActionController::RoutingError, "User groups are not available"
    end

    def group_members
      raise ActionController::RoutingError, "User groups are not available"
    end

    def group_invites
      raise ActionController::RoutingError, "User groups are not available"
    end

    def activity
      @content_cell = "decidim/user_activity"
      @title_key = "activity"
      render :show
    end

    private

    def ensure_user_not_blocked
      raise ActionController::RoutingError, "Blocked User" if profile_holder&.blocked? && !current_user&.admin?
    end

    def ensure_profile_holder_is_a_group
      raise ActionController::RoutingError, "User groups are not available"
    end

    def ensure_profile_holder_is_a_user
      raise ActionController::RoutingError, "No user with the given nickname" unless profile_holder.is_a?(Decidim::User)
    end

    def ensure_profile_holder
      raise ActionController::RoutingError, "No user or user group with the given nickname" if !profile_holder || profile_holder.nickname.blank?
    end

    def block_profile_access
      redirect_to decidim.root_path
    end

    def profile_holder
      return if params[:nickname].blank?

      @profile_holder ||= Decidim::UserBaseEntity.find_by("LOWER(nickname) = ? AND decidim_organization_id = ?", params[:nickname].downcase, current_organization.id)
    end
  end
end
