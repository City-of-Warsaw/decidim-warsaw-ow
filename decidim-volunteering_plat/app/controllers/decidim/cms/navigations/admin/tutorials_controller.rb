# frozen_string_literal: true

module Decidim
  module Cms
    module Navigations
      module Admin
        class TutorialsController < ApplicationController
          def index
            @tutorials = tutorials
          end

          private

          def tutorials
            Decidim::Cms::Navigations::KnowledgeItem.where(tutorial: true)
                                                                 .where(status: :active)
                                                                 .where.not(private: true)
                                                                 .where(viewers: [:organizers])
                                                                 .where("(visibility_start_date IS NULL OR visibility_start_date <= :current_date) AND (visibility_end_date IS NULL OR visibility_end_date >= :current_date)", current_date: Time.zone.now)
          end
        end
      end
    end
  end
end