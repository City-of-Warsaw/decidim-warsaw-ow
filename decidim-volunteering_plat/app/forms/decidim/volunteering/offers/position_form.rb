module Decidim
  module Volunteering
    module Offers
      class PositionForm < Decidim::Form
        include TranslatableAttributes

        translatable_attribute :title, String
        translatable_attribute :description, String
        attribute :position_members, [Integer]

        validates :title, :description, presence: true
        validate :unique_position_name

        def map_model(model)
          self.position_members = model.applications.map { |application| application.id }
        end

        def position_member_checked?(member)
          position_members.include?(member.id)
        end

        private

        def unique_position_name
          return if context[:position_id].present?

          query = Decidim::Volunteering::Position.where(title:, offer: context[:offer])
          errors.add(:title, :taken) unless query.empty?
        end
      end
    end
  end
end
