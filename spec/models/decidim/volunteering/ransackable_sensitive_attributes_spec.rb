# frozen_string_literal: true

require "rails_helper"

# WUM-2825: Decidim::Volunteering::Ransackable allowed every column for search, also on Decidim::User and the volunteer
# personal data. A coordinator could guess a password hash, a token or a PESEL character by character with a crafted
# q[...] parameter on a list (e.g. q[applications_user_encrypted_password_start] on the offer positions).
RSpec.describe Decidim::Volunteering::Ransackable do
  sensitive = /password|token|secret|salt|encrypted|pesel|passport|residence_card|birth_date|sign_in_ip|session/

  [
    Decidim::User,
    Decidim::Volunteering::Accounts::UserAdditionalData,
    Decidim::Volunteering::Offers::OfferApplication,
    Decidim::Volunteering::Position,
    Decidim::Volunteering::Offers::OfferTag,
    Decidim::Volunteering::Offers::OfferSurvey,
    Decidim::Volunteering::Messaging::Message
  ].each do |model|
    it "does not allow searching #{model} by sensitive columns" do
      expect(model.ransackable_attributes.grep(sensitive)).to eq([])
    end
  end

  it "keeps the columns the admin lists sort and filter by" do
    expect(Decidim::User.ransackable_attributes).to include("email", "name")
  end

  it "ignores a crafted condition on a password hash reached through associations" do
    sql = Decidim::Volunteering::Position.ransack(applications_user_encrypted_password_start: "$2a").result.to_sql
    expect(sql).not_to include("encrypted_password")
  end

  it "ignores a crafted condition on a PESEL reached through associations" do
    sql = Decidim::Volunteering::Position.ransack(applications_user_additional_data_pesel_start: "8").result.to_sql
    expect(sql).not_to include("pesel")
  end
end
