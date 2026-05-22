# frozen_string_literal: true

module Decidim
  module Volunteering
    module Registration
      class NewOrganizerJoinInstitutionForm < UserRegistrationForm
        attribute :account_type, String, default: Decidim::VolunteeringPlat.role("organizer")
        attribute :regon, String
        attribute :institution_id, Integer
        attribute :invitation_token, String
        attribute :presidential_agreement, Boolean
        attribute :rodo, Boolean
        attribute :organizer_phone_number, String

        validates :organizer_phone_number, phone: true
        validates :institution_id, presence: true
        validates :presidential_agreement, acceptance: true
        # rodo is optional - users can choose not to receive newsletters
      end
    end
  end
end
