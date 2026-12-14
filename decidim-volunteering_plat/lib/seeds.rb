# frozen_string_literal: true

# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#

org = Decidim::Organization.first

user = Decidim::User.new(
  decidim_organization_id: org.id,
  admin: true,
  name: "Organizer",
  nickname: "organizer_user",
  email: "organizer@example.org",
  locale: "en",
  password: ENV.fetch("SEED_ADMIN_PASSWORD") { SecureRandom.hex(16) },
  accepted_tos_version: org.tos_version,
  tos_agreement: true,
  admin_terms_accepted_at: Time.current, # depending on decidim version must be removed
  roles: Decidim::VolunteeringPlat.role(:organizer),
  notifications_sending_frequency: "real_time",
  direct_message_types: "none"
)
user.skip_confirmation!
user.save!
