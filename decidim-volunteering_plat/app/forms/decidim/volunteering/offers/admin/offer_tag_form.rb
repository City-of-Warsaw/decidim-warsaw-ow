module Decidim
  module Volunteering
    module Offers
      module Admin
        class OfferTagForm < Decidim::Form
          include Decidim::Volunteering::Offers::VolunteerLimits

          attribute :name, String
          attribute :tag_members, [Integer]

          validates :name, presence: true
          validate :unique_tag_name
          validate :max_tags_per_offer

          def map_model(model)
            self.tag_members = model.offer_applications.map { |application| application.id }
          end

          def tag_member_checked?(member)
            tag_members.include?(member.id)
          end

          private

          def unique_tag_name
            query = Decidim::Volunteering::Offers::OfferTag.where(name:, offer: context[:offer])
            query = query.where.not(id: context[:tag_id]) if context[:tag_id].present?
            errors.add(:name, :taken, message: I18n.t("activemodel.errors.models.decidim/volunteering/offers/admin/offer_tag_form.attributes.name.taken")) unless query.empty?
          end

          def max_tags_per_offer
            return if context[:tag_id].present?
            return unless context[:offer]

            current_tags_count = Decidim::Volunteering::Offers::OfferTag.where(decidim_volunteering_offer_id: context[:offer].id).count
            return unless current_tags_count >= MAX_TAGS_PER_OFFER

            errors.add(:base, I18n.t("decidim.volunteering.offers.admin.errors.tags.max", max: MAX_TAGS_PER_OFFER))
          end
        end
      end
    end
  end
end
