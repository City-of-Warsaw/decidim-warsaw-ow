# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class Category < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_categories"

        include Decidim::TranslatableResource

        belongs_to :organization

        has_many :offer_categories,
                 class_name: "Decidim::Volunteering::OfferCategory",
                 foreign_key: "decidim_volunteering_offer_category_id"

        has_many :offers,
                 through: :offer_categories,
                 source: :offer

        has_many :subscribed_offers,
                 class_name: "Decidim::Volunteering::Offers::OfferSubscriptionCategory",
                 foreign_key: "decidim_volunteering_offer_category_id"

        has_many :subscriptions,
                 through: :subscribed_offers,
                 source: :subscription

        translatable_fields :title

        default_scope lambda {
          locale = Decidim::ALLOWED_LOCALES.include?(I18n.locale.to_s) ? I18n.locale.to_s : "pl"
          order(weight: :asc).order(Arel.sql("title->>'#{locale}'") => :asc)
        }

        scope :by_category_name, ->(name) { where(category_name: name) }
      end
    end
  end
end
