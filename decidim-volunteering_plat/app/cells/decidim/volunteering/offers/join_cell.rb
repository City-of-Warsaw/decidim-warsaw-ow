# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class JoinCell < Decidim::ViewModel

        include Decidim::VolunteeringPlat::UserHelper

        def external_registration?
          email_registration? || external_system_registration?
        end

        def email_registration?
          model.registration_method == Decidim::Volunteering::Offer.registration_methods[:email]
        end

        def external_system_registration?
          model.registration_method == Decidim::Volunteering::Offer.registration_methods[:external]
        end

      end
    end
  end
end
