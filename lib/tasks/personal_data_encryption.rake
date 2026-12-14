# frozen_string_literal: true

namespace :personal_data do
  desc "Encrypt existing personal data. STEP=documents|address|offer_applications|event_applications|birth_date_and_phone|guardian_consent_email|profile_names DRY_RUN=true LIMIT=100"
  task encrypt: :environment do
    steps = {
      "documents" => Decidim::Volunteering::Accounts::EncryptIdentityDocuments,
      "address" => Decidim::Volunteering::Accounts::EncryptProfileAddress,
      "offer_applications" => Decidim::Volunteering::Accounts::EncryptOfferApplications,
      "event_applications" => Decidim::Volunteering::Accounts::EncryptEventApplications,
      "birth_date_and_phone" => Decidim::Volunteering::Accounts::EncryptProfileBirthDateAndPhone,
      "guardian_consent_email" => Decidim::Volunteering::Accounts::EncryptProfileGuardianConsentEmail,
      "profile_names" => Decidim::Volunteering::Accounts::EncryptProfileNames
    }
    step = ENV["STEP"].to_s
    service = steps[step]
    unless service
      abort "Unknown STEP=#{step.inspect}. This release accepts: documents, address, offer_applications, event_applications, birth_date_and_phone, guardian_consent_email, profile_names."
    end

    dry_run = ENV["DRY_RUN"] == "true"
    limit = ENV["LIMIT"].to_i
    limit = nil unless limit.positive?

    errors = service.call(dry_run:, limit:)
    abort "[personal_data:encrypt] finished with #{errors} errors" if errors.positive?
  rescue Decidim::Volunteering::Accounts::EncryptProfileAttributes::MissingEncryptionKeys => e
    abort e.message
  end
end
