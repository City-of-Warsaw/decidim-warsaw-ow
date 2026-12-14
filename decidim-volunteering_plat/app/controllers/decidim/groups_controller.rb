# frozen_string_literal: true

module Decidim
  # User groups were removed in Decidim 0.32. Leftover routes redirect home
  # instead of referencing the removed UserGroup constants.
  class GroupsController < Decidim::ApplicationController
    def new
      redirect_to decidim.root_path
    end

    def create
      redirect_to decidim.root_path
    end

    def edit
      redirect_to decidim.root_path
    end

    def update
      redirect_to decidim.root_path
    end

    def leave
      redirect_to decidim.root_path
    end
  end
end
