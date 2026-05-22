# frozen_string_literal: true

module Decidim
  module Volunteering
    module ExtendedApplicationMailer
      extend ActiveSupport::Concern
      included do

        helper MailerHelper
        helper PagesHelper
      end
    end
  end
end
