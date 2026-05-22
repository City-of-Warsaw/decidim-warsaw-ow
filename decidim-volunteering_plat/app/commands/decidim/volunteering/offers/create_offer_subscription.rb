# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class CreateOfferSubscription < Decidim::Command

        include WithGivenConsents

        attr_reader :form

        def initialize(form)
          @form = form
        end

        def call
          return broadcast(:invalid) if form.invalid?

          transaction do
            create_subscriber!
            create_subscription!
            create_subscription_categories if form.categories.compact_blank.any?
          end

          send_email_notification

          broadcast(:ok)
        end

        private

        def create_subscriber!
          attributes = {
            email: form.current_user.nil? ? form.email : nil,
            user: form.current_user,
            given_consents:
          }
          @offer_subscriber = Decidim::Volunteering::Offers::OfferSubscriber.create!(attributes)
        end

        def consents
          { offers_subscription_consent: form.offers_subscription_consent }
        end

        def create_subscription!
          attributes = {
            districts: form.districts.compact_blank,
            offer_type: form.offer_type,
            organization: form.current_organization,
            subscriber: @offer_subscriber
          }

          # For logged-in users: auto-confirm subscription
          # For non-logged users: require email confirmation
          if form.current_user.present?
            attributes[:confirmed_at] = Time.zone.now
            attributes[:confirmation_token] = nil
          else
            attributes[:confirmation_token] = create_confirmation_token
            attributes[:confirmed_at] = nil
          end

          @subscription = OfferSubscription.create!(attributes)
        end

        def create_subscription_categories
          form.categories.compact_blank.each do |category|
            Decidim::Volunteering::Offers::OfferSubscriptionCategory.create!({ subscription: @subscription, decidim_volunteering_offer_category_id: category })
          end
        end

        def create_confirmation_token
          SecureRandom.urlsafe_base64(32)
        end

        def send_email_notification
          if form.current_user.present?
            # Logged-in user: send confirmation email (subscription is already active)
            Decidim::Volunteering::Offers::OffersNewSubscriptionConfirmedMailer
              .subscription_confirmed_email(@subscription)
              .deliver_later
          else
            # Non-logged user: send email with confirmation link
            Decidim::Volunteering::Offers::OffersNewSubscriptionMailer
              .send_create_subscription(@subscription)
              .deliver_later
          end
        end

        def unlogged_user_has_already_subscribed?
          Decidim::Volunteering::Offers::OfferSubscription.find_by(email: form.email)
        end
      end
    end
  end
end
