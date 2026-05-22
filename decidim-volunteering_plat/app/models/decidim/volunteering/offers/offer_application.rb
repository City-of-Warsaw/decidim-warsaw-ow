# frozen_string_literal: true

module Decidim
  module Volunteering
    module Offers
      class OfferApplication < ApplicationRecord
        self.table_name = "decidim_volunteering_offer_applications"

        include Decidim::FilterableResource
        include Decidim::Loggable

        module ApplicationStatusType
          ACCEPTED = "accepted"
          AWAITING = "awaiting"
          SUBMITTED = "submitted"
          IN_RECRUITMENT = "in_recruitment"
          REJECTED = "rejected"
          RESIGNATION = "resignation"
        end

        before_save :check_tag

        belongs_to :offer,
                   class_name: "Decidim::Volunteering::Offer",
                   foreign_key: "decidim_volunteering_offer_id"
        belongs_to :user,
                   class_name: "Decidim::User",
                   foreign_key: "decidim_user_id",
                   optional: true

        has_many :languages,
                 class_name: "Decidim::Volunteering::Offers::OfferApplicationLanguage",
                 foreign_key: "decidim_volunteering_offer_application_id",
                 dependent: :destroy

        has_many :offer_application_positions,
                 class_name: "Decidim::Volunteering::Offers::OfferApplicationPosition",
                 foreign_key: "decidim_volunteering_offer_application_id",
                 dependent: :destroy

        has_many :offer_application_tags,
                 dependent: :destroy,
                 class_name: "Decidim::Volunteering::Offers::OfferApplicationTag",
                 foreign_key: "decidim_volunteering_offer_application_id"

        has_many :positions,
                 through: :offer_application_positions,
                 source: :position
        has_many :offer_tags,
                 through: :offer_application_tags,
                 source: :offer_tag

        has_many :offer_event_block_registrations,
                 class_name: "Decidim::Volunteering::Offers::OfferEventBlockRegistration",
                 foreign_key: "decidim_volunteering_offer_application_id",
                 dependent: :destroy

        # dependent: :destroy prevents FK violations when applications are cascade-destroyed.
        # OfferApplicationNote has a FK to applications without ON DELETE CASCADE.
        has_many :notes,
                 class_name: "Decidim::Volunteering::Offers::OfferApplicationNote",
                 foreign_key: "decidim_volunteering_offer_application_id",
                 dependent: :destroy

        enum status: { new: "new", read: "read" }, _suffix: true, _default: "new"
        enum application_status: { awaiting: "awaiting", in_recruitment: "in_recruitment", accepted: "accepted", rejected: "rejected", resignation: "resignation", submitted: "submitted" }, _suffix: true

        before_save :track_status_change
        before_save :set_accepted_at
        after_commit :send_status_change_notification, if: :should_send_status_notification?

        scope :individual_application, -> { where(application_type: "individual") }
        scope :group_application, -> { where(application_type: %w(family_groups scholar_groups employees_groups)) }
        scope :completed, -> { where(application_status: %w(accepted in_recruitment awaiting)).where(offer: { status: :archived }) }

        scope :sort_by_title, lambda { |dir = :asc|
          locale = Decidim::ALLOWED_LOCALES.include?(I18n.locale.to_s) ? I18n.locale.to_s : "pl"
          safe_dir = Decidim::ALLOWED_SORT_DIRECTIONS.include?(dir.to_s.upcase) ? dir.to_s.upcase : "ASC"
          joins(:offer).order(Arel.sql("offer.title->>'#{locale}' #{safe_dir}"))
        }
        scope :sort_by_publish_date, ->(dir = :asc) { order(:created_at => dir) }

        scope :sort_by_first_name, ->(dir = :asc) { order(first_name: dir) }
        scope :sort_by_last_name, ->(dir = :asc) { order(last_name: dir) }
        scope :sort_by_offer_positions, ->(dir = :asc) { order(offer_positions: dir) }

        def self.log_presenter_class_for(_log)
          Decidim::Volunteering::Offers::AdminLog::OfferApplicationPresenter
        end

        def completed?
          %w(accepted in_recruitment awaiting).member?(application_status.to_s) && offer.status_archived?
        end

        def family_application?
          %w(family_groups).member?(application_type)
        end

        def group_application?
          %w(family_groups scholar_groups employees_groups).member?(application_type)
        end

        def individual_application?
          application_type == "individual"
        end

        def applied_positions
          return [] if application_data.blank?

          application_data["positions"] || []
        end

        def full_name
          if individual_application?
            "#{first_name} #{last_name}".strip
          elsif group_application?
            "#{contact_first_name} #{contact_last_name}".strip
          else
            user&.name || ""
          end
        end

        private

        def track_status_change
          return unless application_status_changed?

          self.status_history ||= []
          self.status_history << {
            status: application_status,
            changed_at: Time.current
          }
        end

        def set_accepted_at
          return unless application_status_changed?
          
          # Set accepted_at when status changes to accepted (only first time)
          if application_status == "accepted" && accepted_at.nil?
            self.accepted_at = Time.current
          end
        end

        def check_tag
          return if offer_tags.empty?

          offer_application_tags.destroy_all if %w(rejected resignation).include?(application_status)
        end

        def should_send_status_notification?
          return false unless user.present?
          return false unless saved_change_to_application_status?
          
          # Send notification only for specific status changes
          %w(accepted rejected in_recruitment).include?(application_status)
        end

        def send_status_change_notification
          Decidim::Volunteering::Offers::Admin::VerificationOfferMailer
            .send_application_status_changed_to_volunteer(self)
            .deliver_later
        end
      end
    end
  end
end
