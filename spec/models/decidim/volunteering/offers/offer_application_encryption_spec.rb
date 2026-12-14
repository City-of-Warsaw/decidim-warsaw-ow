# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"

RSpec.describe Decidim::Volunteering::Offers::OfferApplication do
  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:offer) { create(:offer, organization:) }

  def application_for(**attributes)
    described_class.create!(
      {
        offer:,
        user: create(:user, organization:),
        application_type: "individual",
        application_status: "accepted",
        first_name: "Jan",
        last_name: "Nowak"
      }.merge(attributes)
    )
  end

  def write_raw(record, **attributes)
    connection = ActiveRecord::Base.connection
    sets = attributes.map { |column, value| "#{column} = #{connection.quote(value)}" }.join(", ")
    connection.execute("UPDATE decidim_volunteering_offer_applications SET #{sets} WHERE id = #{record.id.to_i}")
    record.reload
  end

  it "stores personal data as ciphertext and reads it back" do
    record = application_for(
      first_name: "Łukasz",
      pesel: "85010112345",
      passport_number: " ab12 ",
      postal_code: "00001",
      email: "jan@example.org"
    )

    record.reload
    expect(record.first_name).to eq("Łukasz")
    expect(record.pesel).to eq("85010112345")
    expect(record.passport_number).to eq("AB12")
    expect(record.postal_code).to eq("00001")
    expect(record.email).to eq("jan@example.org")
    expect(record.read_attribute_before_type_cast("pesel")).not_to match(/\A\d{11}\z/)
    expect(record.read_attribute_before_type_cast("first_name")).not_to eq("Łukasz")
  end

  it "uses a fresh ciphertext for the same name on another application" do
    first = application_for(first_name: "Anna")
    second = application_for(first_name: "Anna")

    expect(first.read_attribute_before_type_cast("first_name")).not_to eq(second.read_attribute_before_type_cast("first_name"))
  end

  it "reads personal data that is still stored as plaintext" do
    record = write_raw(application_for, first_name: "Łukasz", pesel: "85010112345", postal_code: "00001")

    expect(record.read_attribute_before_type_cast("pesel")).to eq("85010112345")
    expect(record.pesel).to eq("85010112345")
    expect(record.first_name).to eq("Łukasz")
  end

  it "finds an application by a trigram of the name and ignores a shorter phrase" do
    matching = application_for(first_name: "Łukasz", last_name: "Kowalski")
    application_for(first_name: "Anna", last_name: "Nowak")

    ids = Decidim::Volunteering::Offers::NameBlindIndex.matching_application_ids("lukasz", application_ids: described_class.select(:id))
    short = Decidim::Volunteering::Offers::NameBlindIndex.matching_application_ids("lu", application_ids: described_class.select(:id))

    expect(ids).to contain_exactly(matching.id)
    expect(short).to be_nil
  end

  it "sorts decrypted names without asking SQL to order the ciphertext" do
    later = application_for(first_name: "Łukasz")
    earlier = application_for(first_name: "Anna")

    ordered = Decidim::Volunteering::Offers::OfferApplicationNameOrder.order_relation(
      described_class.where(id: [later.id, earlier.id]),
      attribute: :first_name,
      secondary: :last_name
    )

    expect(ordered.pluck(:id)).to eq([earlier.id, later.id])
    expect(ordered.to_sql).not_to include("ORDER BY \"decidim_volunteering_offer_applications\".\"first_name\"")
  end

  it "does not allow a ransack probe of the encrypted name" do
    sql = described_class.ransack(first_name_start: "A").result.to_sql
    sorted = described_class.ransack(s: "first_name asc").result.to_sql

    expect(described_class.ransackable_attributes).not_to include("first_name", "pesel", "email")
    expect(sql).not_to include("first_name")
    expect(sorted).not_to include("ORDER BY \"decidim_volunteering_offer_applications\".\"first_name\"")
  end

  it "copies a changed profile into the application as ciphertext" do
    user = create(:user, organization:)
    profile = Decidim::Volunteering::Accounts::UserAdditionalData.create!(
      user:, organization:, first_name: "Jan", last_name: "Nowak", pesel: "85010112341"
    )
    record = application_for(user:, first_name: "Jan", last_name: "Nowak", pesel: "85010112341")

    expect(Decidim::Volunteering::Offers::Admin::VerificationOfferMailer).not_to receive(:send_application_status_changed_to_volunteer)

    profile.update!(first_name: "Anna", pesel: "85010112342")

    record.reload
    expect(record.first_name).to eq("Anna")
    expect(record.pesel).to eq("85010112342")
    expect(record.read_attribute_before_type_cast("pesel")).not_to match(/\A\d{11}\z/)
    expect(
      Decidim::Volunteering::Offers::NameBlindIndex.matching_application_ids("anna", application_ids: described_class.select(:id))
    ).to contain_exactly(record.id)
  end
end
