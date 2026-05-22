# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class TasksCell < Decidim::ViewModel

        def tasks
          model.tasks
        end
      end
    end
  end
end
