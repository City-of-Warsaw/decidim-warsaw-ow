# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      module Tags
        module Admin
          class CreateAndAssignOfferTag < Decidim::Command
            include Decidim::Volunteering::Offers::VolunteerLimits

            def initialize(form, offer)
              @form = form
              @offer = offer
            end

            def call
              return broadcast(:invalid) if @form.invalid?

              skipped_count = 0
              assigned_count = 0
              
              transaction do
                create_tag!
                skipped_count, assigned_count = assign_tag_members!
              end

              if skipped_count > 0
                broadcast(:ok_with_skipped, @tag, skipped_count, assigned_count)
              else
                broadcast(:ok, @tag)
              end
            rescue ActiveRecord::RecordInvalid => e
              if @tag&.errors&.details&.dig(:name)&.any? { |error| error[:error] == :taken }
                @form.errors.add(:name, :taken, message: I18n.t("activemodel.errors.models.decidim/volunteering/offers/admin/offer_tag_form.attributes.name.taken"))
              end
              broadcast(:invalid)
            end

            private

            def create_tag!
              @tag = Decidim::Volunteering::Offers::OfferTag.new(create_tag_attributes)
              unless @tag.save
                raise ActiveRecord::RecordInvalid.new(@tag)
              end
            end

            def assign_tag_members!
              skipped_count = 0
              assigned_count = 0
              
              @form.tag_members.each do |application_id|
                application = Decidim::Volunteering::Offers::OfferApplication.find(application_id)
                
                # Check if adding this tag would exceed the limit
                if application.offer_tags.count >= MAX_TAGS_PER_VOLUNTEER
                  Rails.logger.warn "Skipping tag assignment for application #{application.id}: max tags limit (#{MAX_TAGS_PER_VOLUNTEER}) reached"
                  skipped_count += 1
                  next
                end
                
                application.offer_tags << @tag
                application.save!
                assigned_count += 1
              end
              
              [skipped_count, assigned_count]
            end

            def create_tag_attributes
              {
                name: @form.name,
                offer: @offer
              }
            end
          end
        end
      end
    end
  end
end
