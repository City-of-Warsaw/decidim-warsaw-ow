module Decidim
  module Volunteering
    class WorkCard < ApplicationRecord
      self.table_name = "decidim_volunteering_work_cards"

      include Decidim::Loggable

      belongs_to :user, class_name: "Decidim::User", foreign_key: "decidim_user_id"
      belongs_to :offer, class_name: "Decidim::Volunteering::Offer", foreign_key: "decidim_volunteering_offer_id"
      has_many :work_card_entries, class_name: "Decidim::Volunteering::WorkCardEntry", dependent: :destroy
      accepts_nested_attributes_for :work_card_entries, allow_destroy: true

      enum :status, {
        draft: "draft",
        final: "final"
      }

      # Scopes for filtering work cards
      scope :not_withdrawn, -> { where(withdrawn: false) }
      scope :withdrawn_only, -> { where(withdrawn: true) }
      scope :final_only, -> { where(status: "final") }
      scope :visible_to_volunteers, -> { not_withdrawn.final_only }
      scope :deleted, -> { where(withdrawn: true, status: 'draft') }
      scope :not_deleted, -> { where.not(withdrawn: true, status: 'draft') }
      scope :latest_version_for_user, ->(user_id, offer_id) {
        where(decidim_user_id: user_id, decidim_volunteering_offer_id: offer_id)
          .order(version: :desc)
          .limit(1)
      }

      def self.ransackable_associations(auth_object = nil)
        super
      end

      def self.ransackable_attributes(auth_object = nil)
        super
      end

      # Get the next version number for a user and offer
      def self.next_version_for(user_id, offer_id)
        max_version = where(decidim_user_id: user_id, decidim_volunteering_offer_id: offer_id)
                      .maximum(:version)
        (max_version || 0) + 1
      end

      # Check if there is a withdrawn card (waiting for new version approval)
      # Excludes deleted cards (withdrawn + draft)
      def self.has_withdrawn_card?(user_id, offer_id)
        withdrawn_only
          .final_only
          .where(decidim_user_id: user_id, decidim_volunteering_offer_id: offer_id)
          .exists?
      end
      
      # Check if card is soft-deleted
      def deleted?
        withdrawn? && draft?
      end

      def version_title
        if version > 1
          "#{I18n.t('work_card', scope: 'decidim.volunteering.offers.user_applications')} - #{I18n.t('version', scope: 'decidim.volunteering.offers.user_applications')} #{version}"
        else
          I18n.t('work_card', scope: 'decidim.volunteering.offers.user_applications')
        end
      end

      def self.log_presenter_class_for(_log)
        Decidim::Volunteering::Offers::AdminLog::OfferWorkCardPresenter
      end
    end
  end
end
