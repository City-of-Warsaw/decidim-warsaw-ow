# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Tags
        module Admin
          class UpdateTag < Decidim::Command
            def initialize(form, tag)
              @form = form
              @tag = tag
            end

            def call
              return broadcast(:invalid) if form.invalid?

              transaction do
                update_tag
                update_tag_members
              end

              broadcast(:ok)
            rescue ActiveRecord::RecordInvalid => e
              if @tag&.errors&.details&.dig(:name)&.any? { |error| error[:error] == :taken }
                @form.errors.add(:name, :taken, message: I18n.t("activemodel.errors.models.decidim/volunteering/offers/admin/offer_tag_form.attributes.name.taken"))
              end
              broadcast(:invalid)
            end

            private

            attr_reader :form, :tag

            def update_tag
              unless tag.update(name: form.name)
                raise ActiveRecord::RecordInvalid.new(tag)
              end
            end

            def update_tag_members
              @tag.offer_application_tags.where.not(decidim_volunteering_offer_application_id: form.tag_members).destroy_all

              form.tag_members.each do |application_id|
                next if @tag.offer_application_tags.exists?(decidim_volunteering_offer_application_id: application_id)

                application = Decidim::Volunteering::Offers::OfferApplication.find(application_id)
                Decidim::Volunteering::Offers::OfferApplicationTag.create!({
                                                                             offer_application: application,
                                                                             offer_tag: @tag
                                                                           })
              end
            end
          end
        end
      end
    end
  end
end
