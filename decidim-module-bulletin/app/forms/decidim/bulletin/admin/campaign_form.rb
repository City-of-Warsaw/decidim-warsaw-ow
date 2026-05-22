module Decidim
  module Bulletin
    module Admin
      class CampaignForm < Decidim::Form
        attribute :id, Integer
        attribute :bulletin_list_id, Integer
        attribute :name, String
        attribute :current_organization, Decidim::Organization
        attribute :subject, String
        attribute :body, String
        attribute :test_email, String

        validates :name, presence: true
        validates :subject, presence: true
        validates :bulletin_list_id, presence: true
        validates :body, presence: true
        validate :validate_bulletin_list
        validates :test_email, format: { with: URI::MailTo::EMAIL_REGEXP }, allow_blank: true

        def bulletin_lists
          @bulletin_lists ||= if current_organization
                                Decidim::Bulletin::List.where(organization: current_organization)
                              else
                                Decidim::Bulletin::List.all
                              end
        end

        def bulletin_list
          @bulletin_list ||= bulletin_lists.find(bulletin_list_id)
        end

        def validate_bulletin_list
          if bulletin_list_id.nil? || bulletin_list_id.blank?
            errors.add(:bulletin_list_id, message: I18n.t("bulletin_list_is_required", scope: "decidim.admin.bulletin.campaigns.form.errors"))
          elsif bulletin_list.nil?
            errors.add(:bulletin_list_id, message: I18n.t("bulletin_list_not_exist", scope: "decidim.admin.bulletin.campaigns.form.errors"))
          end
        end
      end
    end
  end
end
