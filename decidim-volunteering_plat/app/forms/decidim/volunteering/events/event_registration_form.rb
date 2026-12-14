# frozen_string_literal: true

module Decidim
  module Volunteering
    module Events
      class EventRegistrationForm < Decidim::Form
        include Decidim::VolunteeringPlat::DataFormattingHelper
        include Decidim::VolunteeringPlat::UserHelper

        attribute :first_name, String
        attribute :last_name, String
        attribute :organization_name, String
        attribute :email, String
        attribute :telephone_number, String
        attribute :age, Integer
        attribute :questionnaire, Decidim::Volunteering::Events::QuestionnaireForm
        attribute :amenities, String
        attribute :recipients, String

        validates :first_name, presence: true
        validates :last_name, presence: true
        validates :organization_name, presence: true, if: :is_organizer?
        validates :email, presence: true, format: { with: /\A[^@\s]+@[^@\s]+\z/ }
        validates :telephone_number, presence: true, if: :is_organizer?
        validates :age, presence: true, if: :is_volunteer?

        validate :validate_age

        def populate(event)
          self.recipients = event.recipients
          self.age = calculate_age(current_user.additional_data.birth_date) if current_user.additional_data.birth_date
          self.first_name = current_user&.additional_data&.first_name
          self.last_name = current_user&.additional_data&.last_name
          self.email = current_user.email
          self.telephone_number = current_user&.additional_data&.phone_number
          self.questionnaire = Decidim::Volunteering::Events::QuestionnaireForm.from_model(event.questionnaire)
          questionnaire.responses = event.questionnaire.questions.map do |question|
            Decidim::Volunteering::Events::ResponseForm.from_model(Decidim::Forms::Response.new(question:))
          end
        end

        def is_organizer?
          recipients.include?(Decidim::VolunteeringPlat.role("organizer"))
        end

        def is_volunteer?
          recipients.include?(Decidim::VolunteeringPlat.role("volunteer"))
        end

        private

        def validate_age
          return if is_organizer?

          return errors.add(:age, :negative) if age < 0

          volunteer_age = current_user.additional_data.age || age

          errors.add(:age, :min, min_age: event.age) if volunteer_age < event.age
        end

        def event
          @event ||= context[:event]
        end
      end
    end
  end
end
