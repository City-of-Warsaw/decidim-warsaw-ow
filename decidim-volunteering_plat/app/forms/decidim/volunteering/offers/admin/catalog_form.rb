module Decidim
  module Volunteering
    module Offers
      module Admin
        class CatalogForm < Decidim::Form
          attribute :name, String
          attribute :share
          attribute :task_team_ids, Array
          attribute :position_ids, Array

          validates :name, :share, presence: true

          def map_model(model)
            self.name = model.name
            self.share = model.share["share"]
            self.task_team_ids = model.share["task_team_ids"]
            self.position_ids = model.share["position_ids"]
          end
        end
      end
    end
  end
end
