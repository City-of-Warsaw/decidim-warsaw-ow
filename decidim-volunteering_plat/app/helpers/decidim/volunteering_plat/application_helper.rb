# frozen_string_literal: true

module Decidim
  module VolunteeringPlat
    # Custom helpers, scoped to the VolunteeringPlat engine.
    #
    module ApplicationHelper
      include PaginateHelper
      include Decidim::Volunteering::WorkCardsHelper
    end
  end
end
