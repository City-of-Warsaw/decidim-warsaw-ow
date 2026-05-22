# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OffersSubscriptionForm < Decidim::Form

        include TranslatableAttributes

        mimic :offers_subscription

        attribute :id, Integer
        attribute :email, String
        attribute :offer_type, String
        attribute :categories, [Integer]
        attribute :districts, [String]
        attribute :offers_subscription_consent, Boolean

        validates :email, presence: true, "valid_email_2/email": { message: I18n.t("errors.attributes.email.invalid_email") }, unless: ->(form) { form.current_user.present? }
        validates :offers_subscription_consent, acceptance: true

        validate :category_or_district_selection
        validate :email_subscribed, unless: :skip_email_validation?

        def map_model(model)
          self.id = model.id
          self.email = model.subscriber.email || model.subscriber.user&.email
          self.offer_type = model.offer_type
          self.categories = model.categories.pluck(:id)
          self.districts = model.districts
          self.offers_subscription_consent = model.subscriber.given_consents["offers_subscription_consent"]
        end

        def persisted?
          id.present?
        end
        
        def skip_email_validation?
          # Skip validation if updating existing subscription (persisted or for logged-in user)
          persisted? || (current_user.present? && user_has_subscription?)
        end
        
        def user_has_subscription?
          return false unless current_user
          
          subscriber = Decidim::Volunteering::Offers::OfferSubscriber.find_by(user: current_user)
          subscriber&.offer_subscription&.confirmed_at.present?
        end

        def categories_select
          Decidim::Volunteering::Offers::Category.all.map { |category| [translated_attribute(category.title), category.id]}
        end

        def districts_select
          Decidim::VolunteeringPlat::Districts.districts.map { |item| [item.last, item.first]}
        end

        def offer_type_options
          Offer::RECIPIENTS_TYPES.keys.map { |type| [type, I18n.t(type, scope: "decidim.volunteering.offers.offers_subscription.offer_type")]}
        end

        def email_subscribed
          return unless email_used? || user_subscribed?

          errors.add(:email, :already_subscribed)
        end

        def email_used?
          Decidim::Volunteering::Offers::OfferSubscriber.find_by(email: ) if email.present?
        end

        def user_subscribed?
          Decidim::Volunteering::Offers::OfferSubscriber.find_by(user: current_user) if current_user
        end

        def category_or_district_selection
          if categories.compact_blank.blank? && districts.compact_blank.blank?
            errors.add(:categories, :category_or_district_required)
            errors.add(:districts, :category_or_district_required)
          end
        end
      end
    end
  end
end
