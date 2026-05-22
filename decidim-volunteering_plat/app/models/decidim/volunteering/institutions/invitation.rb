# frozen_string_literal: true

module Decidim
  module Volunteering
    module Institutions
      class Invitation < ApplicationRecord
        self.table_name = "decidim_volunteering_institutions_invitations"

        belongs_to :institution, 
                   class_name: "Decidim::Volunteering::Institutions::Institution"
        belongs_to :invited_by, 
                   class_name: "Decidim::User"
        belongs_to :accepted_by, 
                   class_name: "Decidim::User", 
                   optional: true

        validates :email, presence: true, format: { with: URI::MailTo::EMAIL_REGEXP }
        validates :invitation_token, presence: true, uniqueness: true
        validates :expires_at, presence: true

        scope :pending, -> { where(accepted_at: nil) }
        scope :accepted, -> { where.not(accepted_at: nil) }
        scope :valid, -> { where("expires_at > ?", Time.current) }
        scope :expired, -> { where("expires_at <= ?", Time.current) }
        scope :active, -> { pending.valid }

        before_validation :generate_invitation_token, on: :create

        def expired?
          expires_at <= Time.current
        end

        def accepted?
          accepted_at.present?
        end

        def pending?
          !accepted? && !expired?
        end

        def accept!(user)
          update!(accepted_at: Time.current, accepted_by: user)
        end

        def self.find_valid_invitation(token, email)
          pending.valid.find_by(invitation_token: token, email: email)
        end

        private

        def generate_invitation_token
          self.invitation_token = SecureRandom.hex(32)
        end
      end
    end
  end
end
