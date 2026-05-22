module Decidim
  module Volunteering
    module Offers
      module Admin
        class FileForm < Decidim::Form
          include ApplicationHelper
          include Decidim::HasUploadValidations

          attribute :name, String
          attribute :decidim_volunteering_catalog_id, Integer
          attribute :share
          attribute :offer_file
          attribute :hidden_offer_file
          attribute :task_team_ids, Array
          attribute :position_ids, Array

          validates :name, presence: true
          validates :offer_file, presence: true, unless: ->(form) { form.persisted? }
          validates :offer_file, passthru: { to: Decidim::Volunteering::Offers::OfferFile }

          validate :validate_selected_positions
          validate :validate_selected_task_teams
          validate :validate_share_presence
          validate :hidden_offer_file_validation, unless: ->(form) { form.persisted? }

          def map_model(model)
            self.name = model.name
            self.decidim_volunteering_catalog_id = model.catalog&.id
            self.share = model.share["share"]
            self.task_team_ids = model.share["task_team_ids"]
            self.position_ids = model.share["position_ids"]
            self.offer_file = model.offer_file if model.offer_file.attached?
          end

          def hidden_offer_file_validation
            errors.add(:hidden_offer_file, :blank) if offer_file.blank?
          end

          def validate_selected_positions
            return unless share == "position_share"

            errors.add(:position_ids, :required) if position_ids.compact_blank.blank?
          end

          def validate_selected_task_teams
            return unless share == "task_team_share"

            errors.add(:task_team_ids, :required) if task_team_ids.compact_blank.blank?
          end

          def validate_share_presence
            return if decidim_volunteering_catalog_id.present?

            errors.add(:share) if share.blank? && task_team_ids.compact_blank.blank? && position_ids.compact_blank.blank?
          end
        end
      end
    end
  end
end
