# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class ContactCell < Decidim::ViewModel

        def email
          model.contact_email
        end

        def phone_number
          model.contact_phone_number
        end

        def has_any_contact?
          email.present? || phone_number.present?
        end
      end
    end
  end
end
