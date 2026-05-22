# frozen_string_literal: true

module Decidim
  module Volunteering
    class PartnerOrganization < ApplicationRecord
      self.table_name = "decidim_volunteering_partner_organizations"

      include Decidim::Loggable

      has_many :additional_data,
               class_name: "Decidim::Volunteering::Accounts::UserAdditionalData",
               foreign_key: "decidim_volunteering_partner_organization_id"

      has_many :users, through: :additional_data, source: :user

      belongs_to :organization,
                 class_name: "Decidim::Organization",
                 foreign_key: "decidim_organization_id"

      def self.log_presenter_class_for(_log)
        Decidim::Volunteering::Partners::AdminLog::PartnerOrganizationPresenter
      end
    end
  end
end
