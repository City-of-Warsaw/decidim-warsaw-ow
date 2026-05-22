# frozen_string_literal: true

module Decidim
  module Bulletin
    class AnonymousSubscriptionForm < Decidim::Form
      attribute :email, String
      attribute :gdpr_accepted, Boolean
      attribute :bulletin_list_id, Integer

      validates :bulletin_list_id, presence: true
    end
  end
end
