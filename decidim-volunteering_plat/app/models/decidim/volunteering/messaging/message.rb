# frozen_string_literal: true

module Decidim
  module Volunteering
    module Messaging
      # Model representing a message in the volunteer messaging system
      class Message < ApplicationRecord
        include Decidim::Traceable
        include Decidim::Loggable
        include Decidim::Volunteering::Ransackable

        self.table_name = "decidim_volunteering_messages"

        belongs_to :sender,
                   foreign_key: "decidim_sender_id",
                   class_name: "Decidim::User"

        belongs_to :sender_institution,
                   foreign_key: "decidim_sender_institution_id",
                   class_name: "Decidim::Volunteering::Institutions::Institution",
                   optional: true

        belongs_to :organization,
                   foreign_key: "decidim_organization_id",
                   class_name: "Decidim::Organization"

        has_many :message_recipients,
                 foreign_key: "decidim_volunteering_message_id",
                 class_name: "Decidim::Volunteering::Messaging::MessageRecipient",
                 dependent: :destroy

        has_many :recipients,
                 through: :message_recipients,
                 source: :recipient

        enum :scope, {
          offer: "offer",
          event: "event",
          offer_event: "offer_event",
          system: "system",
          general: "general",
          position: "position",
          tag: "tag",
          task_team: "task_team"
        }

        validates :title, presence: true, length: { maximum: 500 }
        validates :content, presence: true, length: { maximum: 5000 }
        validates :scope_id, numericality: { greater_than: 0, allow_nil: true }
        validates :allow_reply, inclusion: { in: [true, false] }
        validates :send_email_notification, inclusion: { in: [true, false] }

        # Custom validation for scope_id based on scope
        validate :validate_scope_id_based_on_scope

        scope :by_scope, ->(scope) { where(scope: scope) }
        scope :by_scope_id, ->(scope_id) { where(scope_id: scope_id) }
        scope :by_scope_and_id, ->(scope, scope_id) { where(scope: scope, scope_id: scope_id) }
        scope :by_sender, ->(sender) { where(decidim_sender_id: sender) }
        scope :by_sender_institution, ->(institution) { where(decidim_sender_institution_id: institution) }
        scope :by_sender_or_institution, ->(sender, institution = nil) {
          if institution.present?
            institution_id = institution.respond_to?(:id) ? institution.id : institution
            where("decidim_sender_id = ? OR decidim_sender_institution_id = ?", sender.id, institution_id)
          else
            where(decidim_sender_id: sender.id)
          end
        }
        scope :recent, -> { order(created_at: :desc) }
        scope :with_email_notification, -> { where(send_email_notification: true) }
        scope :replies_allowed, -> { where(allow_reply: true) }

        # Enum-based scopes
        scope :offers, -> { where(scope: :offer) }
        scope :events, -> { where(scope: :event) }
        scope :offer_events, -> { where(scope: :offer_event) }
        scope :systems, -> { where(scope: :system) }
        scope :generals, -> { where(scope: :general) }
        scope :task_teams, -> { where(scope: :task_team) }

        # Default ordering: newest messages first
        default_scope { order(created_at: :desc) }

        def self.log_presenter_class_for(_log)
          Decidim::Volunteering::Messaging::AdminLog::MessagePresenter
        end

        # Checks if replies are allowed for this message
        def allow_reply?
          allow_reply == true
        end

        # Checks if the user is a recipient of the message (individual or institutional)
        def recipient?(user)
          # Check if user is direct recipient
          return true if message_recipients.exists?(decidim_recipient_id: user.id)

          # Check if user is organizer of an institution that is a recipient
          return false unless user.organizer? && user.institution.present?

          message_recipients.institutional_messages
                            .exists?(decidim_institution_id: user.institution.id)
        end

        # Checks if the user has read the message
        def read_by?(user)
          # For individual recipients, check message_recipients read_at
          individual_read = message_recipients.where(decidim_recipient_id: user.id)
                                              .where.not(read_at: nil)
                                              .exists?

          return true if individual_read

          # For institutional messages, check if institution message is read by anyone
          if user.organizer? && user.institution.present?
            institutional_read = message_recipients.institutional_messages
                                                   .where(decidim_institution_id: user.institution.id)
                                                   .where.not(read_at: nil)
                                                   .exists?
            return true if institutional_read
          end

          false
        end

        # Marks the message as read by the user
        def mark_as_read_by!(user)
          # For individual recipients
          recipient_record = message_recipients.find_by(decidim_recipient_id: user.id)
          if recipient_record
            recipient_record.update!(read_at: Time.current) if recipient_record.read_at.nil?
            return true
          end

          # For institutional messages - mark the institution record as read
          if user.organizer? && user.institution.present?
            institution_record = message_recipients.institutional_messages
                                                   .find_by(decidim_institution_id: user.institution.id)
            if institution_record
              institution_record.update!(read_at: Time.current) if institution_record.read_at.nil?
              return true
            end
          end

          false
        end

        # Returns the number of recipients
        def recipients_count
          message_recipients.count
        end

        # Returns the number of recipients who have read the message
        def read_count
          message_recipients.where.not(read_at: nil).count
        end

        # Returns the number of recipients who haven't read the message
        def unread_count
          message_recipients.where(read_at: nil).count
        end

        # Adds recipients to the message
        def add_recipients(users_or_ids, sent_at: Time.current)
          user_ids = case users_or_ids
                     when Array
                       users_or_ids.map { |u| u.is_a?(Numeric) ? u : u.id }
                     else
                       [users_or_ids.is_a?(Numeric) ? users_or_ids : users_or_ids.id]
                     end

          recipients_data = user_ids.map do |user_id|
            {
              decidim_volunteering_message_id: id,
              decidim_recipient_id: user_id,
              decidim_institution_id: nil,
              sent_at: sent_at,
              created_at: Time.current,
              updated_at: Time.current
            }
          end

          MessageRecipient.insert_all(recipients_data, unique_by: [:decidim_volunteering_message_id, :decidim_recipient_id])
        end

        # Adds institution as recipient
        def add_institution_recipient(institution, sent_at: Time.current)
          MessageRecipient.create!(
            decidim_volunteering_message_id: id,
            decidim_recipient_id: nil,
            decidim_institution_id: institution.id,
            sent_at: sent_at
          )
        end

        # Returns a scope-specific identifier for display purposes
        def scope_identifier(current_user = nil)
          return nil unless scope_id.present?

          case scope
          when "offer"
            offer = Decidim::Volunteering::Offer.find_by(id: scope_id)
            if offer
              locale = (current_user&.locale || I18n.locale).to_s
              title = offer.title[locale] || offer.title[I18n.default_locale.to_s] || offer.title.values.first
              "#{I18n.t('decidim.volunteering.messaging.scopes.offer')}: #{title}"
            else
              "#{I18n.t('decidim.volunteering.messaging.scopes.offer')} ##{scope_id}"
            end
          when "event"
            event = Decidim::Volunteering::Event.find_by(id: scope_id)
            if event
              locale = (current_user&.locale || I18n.locale).to_s
              title = event.title[locale] || event.title[I18n.default_locale.to_s] || event.title.values.first
              "#{I18n.t('decidim.volunteering.messaging.scopes.event')}: #{title}"
            else
              "#{I18n.t('decidim.volunteering.messaging.scopes.event')} ##{scope_id}"
            end
          when "offer_event"
            offer_event = Decidim::Volunteering::Offers::OfferEvent.find_by(id: scope_id)
            if offer_event
              locale = (current_user&.locale || I18n.locale).to_s
              title = offer_event.title[locale] || offer_event.title[I18n.default_locale.to_s] || offer_event.title.values.first
              "#{I18n.t('decidim.volunteering.messaging.scopes.offer_event')}: #{title}"
            else
              "#{I18n.t('decidim.volunteering.messaging.scopes.offer_event')} ##{scope_id}"
            end
          when "task_team"
            task_team = Decidim::Volunteering::Offers::OfferTaskTeam.find_by(id: scope_id)
            if task_team
              "#{I18n.t('decidim.volunteering.messaging.scopes.task_team')}: #{task_team.name}"
            else
              "#{I18n.t('decidim.volunteering.messaging.scopes.task_team')} ##{scope_id}"
            end
          when "position"
            position = Decidim::Volunteering::Position.find_by(id: scope_id)
            if position
              locale = (current_user&.locale || I18n.locale).to_s
              title = position.title[locale] || position.title[I18n.default_locale.to_s] || position.title.values.first
              "#{I18n.t('decidim.volunteering.messaging.scopes.position')}: #{title}"
            else
              "#{I18n.t('decidim.volunteering.messaging.scopes.position')} ##{scope_id}"
            end
          when "tag"
            tag = Decidim::Volunteering::Offers::OfferTag.find_by(id: scope_id)
            if tag
              "#{I18n.t('decidim.volunteering.messaging.scopes.tag')}: #{tag.name}"
            else
              "#{I18n.t('decidim.volunteering.messaging.scopes.tag')} ##{scope_id}"
            end
          else
            "#{scope.humanize} ##{scope_id}"
          end
        end

        # Returns the scope type with translation
        def scope_name
          case scope
          when "offer"
            I18n.t("decidim.volunteering.messaging.scopes.offer")
          when "event"
            I18n.t("decidim.volunteering.messaging.scopes.event")
          when "offer_event"
            I18n.t("decidim.volunteering.messaging.scopes.offer_event")
          when "tag"
            I18n.t("decidim.volunteering.messaging.scopes.tag")
          when "task_team"
            I18n.t("decidim.volunteering.messaging.scopes.task_team")
          when "position"
            I18n.t("decidim.volunteering.messaging.scopes.position")
          when "system"
            I18n.t("decidim.volunteering.messaging.scopes.system")
          when "general"
            I18n.t("decidim.volunteering.messaging.scopes.general")
          else
            scope.humanize
          end
        end

        # Checks if this message has any institutional recipients
        def has_institutional_recipients?
          message_recipients.institutional_messages.exists?
        end

        # Checks if this message was sent by an institution (organizer)
        def sent_by_institution?
          sender_institution.present?
        end

        # Returns all institutions that are recipients of this message
        def recipient_institutions
          message_recipients.institutional_messages.includes(:institution).map(&:institution)
        end

        # Returns the count of recipients who have read the message
        def read_recipients_count
          message_recipients.read.count
        end

        # Returns the total count of recipients
        def total_recipients_count
          message_recipients.count
        end

        # Returns a formatted string showing read status as "X/Y read"
        def read_status_summary
          "#{read_recipients_count}/#{total_recipients_count}"
        end

        # Returns the associated event if this is an event-scoped message
        def event
          return nil unless event? && scope_id.present?

          @event ||= Decidim::Volunteering::Event.find_by(id: scope_id)
        end

        # Returns the associated offer if this is an offer-scoped message
        def offer
          return nil unless offer? && scope_id.present?

          @offer ||= Decidim::Volunteering::Offers::Offer.find_by(id: scope_id)
        end

        # Returns the associated offer_event if this is an offer_event-scoped message
        def offer_event
          return nil unless offer_event? && scope_id.present?

          @offer_event ||= Decidim::Volunteering::Offers::OfferEvent.find_by(id: scope_id)
        end

        # Returns the associated task_team if this is a task_team-scoped message
        def task_team
          return nil unless task_team? && scope_id.present?

          @task_team ||= Decidim::Volunteering::Offers::OfferTaskTeam.find_by(id: scope_id)
        end

        # Validates if a user can send a message to recipients in task team context
        def can_send_task_team_message?(sender, recipient_users = [])
          return true unless task_team?
          return false unless task_team.present?

          # Check if sender is currently a member of the task team
          sender_is_member = task_team.members.left_outer_joins(application: :user).exists?(application: { user: sender })
          return false unless sender_is_member

          # For task team messages, validate recipient membership
          if recipient_users.any?
            recipient_users.all? do |recipient|
              task_team.members.left_outer_joins(application: :user).exists?(application: { user: recipient })
            end
          else
            true
          end
        end

        # Validates if a user can reply to this task team message
        def can_reply_task_team_message?(replier)
          return true unless task_team?
          return false unless task_team.present?

          # Check if replier is currently a member of the task team
          return false unless task_team.members.left_outer_joins(application: :user).exists?(application: { user: replier })
          
          # Additional validation for leader role consistency
          validate_leader_role_consistency_for_reply(replier)
        end

        # Validates leader role consistency when replying to task team messages
        def validate_leader_role_consistency_for_reply(replier)
          # Check if sender is still a leader
          sender_membership = task_team.members.left_outer_joins(application: :user).find_by(application: { user: sender })
          
          # Block replies to ALL messages from former leaders (both group and private messages)
          # Only allow replies if sender is still a leader
          if !sender_membership&.leader?
            return false
          end
          
          true
        end

        # Determines if this message was sent in a leader capacity
        def was_sent_by_leader?
          return false unless task_team?
          return false unless task_team.present?
          
          sender_membership = task_team.members.joins(application: :user).find_by(application: { user: sender })
          return false unless sender_membership
          
          # Check if this was a broadcast message to multiple team members
          team_member_user_ids = task_team.members.joins(application: :user).pluck(:decidim_user_id)
          team_member_recipients_count = message_recipients
                                       .where(decidim_recipient_id: team_member_user_ids)
                                       .count
          
          # Message is considered "leader message" if it was sent to multiple team members (group message)
          # This indicates it was likely an official communication from a leader
          team_member_recipients_count > 1
        end

        private

        def validate_scope_id_based_on_scope
          if (offer? || event? || offer_event? || task_team?) && scope_id.blank?
            errors.add(:scope_id, "must be present for #{scope} scope")
          elsif (system? || general?) && scope_id.present?
            errors.add(:scope_id, "must be blank for #{scope} scope")
          end
        end
      end
    end
  end
end
