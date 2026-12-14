# frozen_string_literal: true

module Decidim
  module Volunteering
    module Accounts
      module UserExtended
        extend ActiveSupport::Concern

        included do

          include Confirmable
          include Decidim::Loggable
          include Decidim::Volunteering::Ransackable

          has_one :additional_data,
                  class_name: "Decidim::Volunteering::Accounts::UserAdditionalData",
                  foreign_key: "decidim_user_id",
                  dependent: :destroy

          # Alias for better readability in migration context
          alias_method :volunteering_user_additional_data, :additional_data

          has_one :institution, through: :additional_data
          has_many :applications,
                   class_name: "Decidim::Volunteering::Offers::OfferApplication",
                   foreign_key: "decidim_user_id"
          has_many :event_applications,
                   class_name: "Decidim::Volunteering::Events::EventApplication",
                   foreign_key: "decidim_user_id",
                   dependent: :destroy
          has_many :task_teams,
                   class_name: "Decidim::Volunteering::Offers::OfferTaskTeamMember",
                   foreign_key: "decidim_user_id",
                   dependent: :destroy
          has_many :news,
                   class_name: "Decidim::Volunteering::News::News",
                   foreign_key: "decidim_author_id"
          has_one :partner_organization, through: :additional_data

          scope :with_role, ->(role) { where("? = ANY(roles)", role) }

          # Name matches the participants search field so the shared admin filter can
          # read the typed phrase. Profile names are matched through the blind index;
          # the encrypted columns stay off the Ransack allowlist.
          scope :email_or_additional_data_first_name_or_additional_data_last_name_cont, lambda { |term|
            email_sql = "decidim_users.email ILIKE :term"
            like = "%#{ActiveRecord::Base.sanitize_sql_like(term.to_s)}%"
            user_ids = Decidim::Volunteering::Accounts::ProfileNameBlindIndex.user_ids_for(term)
            if user_ids.nil?
              where(email_sql, term: like)
            else
              name_sql = Decidim::Volunteering::Accounts::ProfileNameBlindIndex.user_id_sql("decidim_users.id", user_ids)
              where("#{email_sql} OR #{name_sql}", term: like)
            end
          }

          def self.ransackable_scopes(_auth_object = nil)
            [:with_role, :email_or_additional_data_first_name_or_additional_data_last_name_cont]
          end

          # Ransack would turn "1", "0", "true" and "false" into booleans before the scope runs.
          def self.ransackable_scopes_skip_sanitize_args
            [:email_or_additional_data_first_name_or_additional_data_last_name_cont]
          end

          def full_name
            return nickname unless additional_data.present? && additional_data.first_name.present? && additional_data.last_name.present?

            "#{additional_data.first_name} #{additional_data.last_name}"
          end

          def role
            return "admin" if admin?

            roles.first
          end

          def volunteer?
            roles.include?(Decidim::VolunteeringPlat.role("volunteer"))
          end

          def organizer?
            roles.include?(Decidim::VolunteeringPlat.role("organizer"))
          end

          def partner?
            roles.include?(Decidim::VolunteeringPlat.role("partner"))
          end

          # Delegate MFA methods to additional_data
          delegate :eligible_for_multi_factor_auth?,
                   :mfa_enabled?,
                   :mfa_locked?,
                   :mfa_lockout_time_remaining,
                   :should_show_mfa_promotion?,
                   :dismiss_mfa_promotion!,
                   :remind_mfa_later!,
                   to: :additional_data,
                   allow_nil: true

          # Override Devise's active_for_authentication? to block login for minors
          # without guardian consent confirmation
          def active_for_authentication?
            # First check the default Devise conditions
            return false unless super

            # Allow login for non-volunteers or users without additional data
            return true unless volunteer? && additional_data.present?

            # For volunteers with additional data, check guardian consent
            return true if additional_data.guardian_consent_confirmed?

            # Block login if guardian consent is pending
            return false if additional_data.guardian_consent_pending?

            # Allow login for adult volunteers (no guardian consent needed)
            true
          end

          # Override Devise's inactive_message to provide specific message for guardian consent
          def inactive_message
            return :guardian_consent_pending if additional_data&.guardian_consent_pending?
            super
          end

          def offer_application_for(offer)
            applications.find { |a| a.offer.id == offer.id }
          end

          def offer_tags_for(offer)
            applications.find { |a| a.offer.id == offer.id }&.offer_tags || []
          end

          def task_teams_for(offer)
            task_teams.joins(offer_task_team: :offer)
                      .where(offer: { id: offer.id })
          end

          def is_task_team_leader?(task_team)
            task_team.members.find_by(leader: true, user: self)
          end

          def self.log_presenter_class_for(_log)
            Decidim::AdminLog::UserPresenter
          end
        end
      end
    end
  end
end
