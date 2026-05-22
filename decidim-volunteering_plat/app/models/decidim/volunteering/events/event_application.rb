# frozen_string_literal: true
module Decidim
  module Volunteering
    module Events
      class EventApplication < ApplicationRecord
        self.table_name = "decidim_volunteering_event_applications"

        include Decidim::Loggable

        belongs_to :user, foreign_key: "decidim_user_id", class_name: "Decidim::User"
        belongs_to :event, foreign_key: "decidim_volunteering_event_id", class_name: "Decidim::Volunteering::Event"

        validates :first_name, presence: true
        validates :last_name, presence: true
        validates :email, presence: true, format: { with: /\A[^@\s]+@[^@\s]+\z/ }
        validates :telephone_number, presence: true, if: :organizer?
        validates :organization_name, presence: true, if: :organizer?
        validates :age, presence: true, if: :volunteer?

        def organizer?
          event.recipients.include?("organizer")
        end

        def volunteer?
          event.recipients.include?("volunteer") 
        end

        def self.log_presenter_class_for(_log)
          Decidim::Volunteering::Events::AdminLog::EventApplicationPresenter
        end
      end
    end
  end
end
