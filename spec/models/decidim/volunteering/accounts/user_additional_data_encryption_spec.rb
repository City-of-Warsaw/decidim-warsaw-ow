# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"

RSpec.describe Decidim::Volunteering::Accounts::UserAdditionalData do
  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }

  def profile(**attributes)
    described_class.create!(
      { user: create(:user, organization:), organization:, first_name: "Jan", last_name: "Nowak" }.merge(attributes)
    )
  end

  # update_columns serializes encrypted attributes, so a legacy plaintext value has to be written as SQL.
  def write_raw(record, **attributes)
    connection = ActiveRecord::Base.connection
    sets = attributes.map { |column, value| "#{column} = #{connection.quote(value)}" }.join(", ")
    connection.execute("UPDATE decidim_volunteering_user_additional_data SET #{sets} WHERE id = #{record.id.to_i}")
    record.reload
  end

  it "stores the PESEL as ciphertext and reads it back" do
    record = profile(pesel: "85010112345")

    expect(record.reload.pesel).to eq("85010112345")
    expect(record.read_attribute_before_type_cast("pesel")).not_to eq("85010112345")
    expect(record.read_attribute_before_type_cast("pesel")).not_to match(/\A\d{11}\z/)
  end

  it "stores passport and residence card numbers in upper case" do
    record = profile(passport_number: " ab12 ", residence_card_number: "cd34")

    expect(record.reload.passport_number).to eq("AB12")
    expect(record.residence_card_number).to eq("CD34")
    expect(record.read_attribute_before_type_cast("passport_number")).not_to eq("AB12")
  end

  it "finds a profile by PESEL and keeps the number unique" do
    record = profile(pesel: "85010112346")

    expect(described_class.find_by(pesel: "85010112346")).to eq(record)

    duplicate = described_class.new(user: create(:user, organization:), organization:, pesel: "85010112346")
    expect(duplicate).not_to be_valid
    expect(duplicate.errors[:pesel]).to be_present
  end

  it "reads a PESEL that is still stored as plaintext" do
    record = write_raw(profile(pesel: "85010112347"), pesel: "85010112348")

    expect(record.read_attribute_before_type_cast("pesel")).to eq("85010112348")
    expect(record.pesel).to eq("85010112348")
    expect(described_class.find_by(pesel: "85010112348")).to eq(record)
  end

  it "matches a plaintext row and an encrypted row in one query" do
    encrypted = profile(pesel: "85010112349")
    plaintext = write_raw(profile(pesel: "92020212340"), pesel: "92020212345")

    expect(described_class.where(pesel: "85010112349")).to contain_exactly(encrypted)
    expect(described_class.where(pesel: "92020212345")).to contain_exactly(plaintext)
  end

  it "stores the address as ciphertext and reads it back" do
    record = profile(
      street_name: "Marszałkowska",
      building_no: "10",
      apartment_no: "4",
      postal_code: "00001",
      city: "Warszawa"
    )

    record.reload
    expect(record.street_name).to eq("Marszałkowska")
    expect(record.building_no).to eq("10")
    expect(record.apartment_no).to eq("4")
    expect(record.postal_code).to eq("00001")
    expect(record.city).to eq("Warszawa")
    expect(record.read_attribute_before_type_cast("postal_code")).not_to match(/\A\d{5}\z/)
    expect(record.read_attribute_before_type_cast("street_name")).not_to eq("Marszałkowska")
  end

  it "uses a fresh ciphertext for the same address on another profile" do
    first = profile(city: "Warszawa")
    second = profile(city: "Warszawa")

    expect(first.read_attribute_before_type_cast("city")).not_to eq(second.read_attribute_before_type_cast("city"))
  end

  it "reads an address that is still stored as plaintext" do
    record = write_raw(
      profile(street_name: "Inna", postal_code: "11111", city: "Kraków"),
      street_name: "Marszałkowska",
      postal_code: "00001",
      city: "Warszawa"
    )

    expect(record.read_attribute_before_type_cast("postal_code")).to eq("00001")
    expect(record.postal_code).to eq("00001")
    expect(record.street_name).to eq("Marszałkowska")
    expect(record.city).to eq("Warszawa")
  end

  it "stores a blank address as NULL" do
    record = profile(street_name: "   ", postal_code: "", city: "Warszawa")

    expect(record.reload.read_attribute_before_type_cast("street_name")).to be_nil
    expect(record.read_attribute_before_type_cast("postal_code")).to be_nil
    expect(record.city).to eq("Warszawa")
  end

  it "stores the birth date as a date and the phone number as ciphertext" do
    birth_date = Date.new(1990, 1, 2)
    first = profile(birth_date:, phone_number: "501234567")
    second = profile(birth_date:, phone_number: "501234567")

    first.reload
    expect(first.birth_date).to eq(birth_date)
    expect(first.birth_date).to be_a(Date)
    expect(first.age).to eq(expected_age(birth_date))
    expect(first.phone_number).to eq("501234567")
    expect(first.read_attribute_before_type_cast("birth_date")).not_to eq("1990-01-02")
    expect(first.read_attribute_before_type_cast("phone_number")).not_to eq("501234567")
    expect(first.read_attribute_before_type_cast("phone_number")).not_to eq(
      second.reload.read_attribute_before_type_cast("phone_number")
    )
  end

  it "reads a birth date and phone number that are still stored as plaintext" do
    record = write_raw(
      profile(birth_date: Date.new(1991, 2, 3), phone_number: "111"),
      birth_date: "1990-01-02",
      phone_number: "501-234-567"
    )

    expect(record.read_attribute_before_type_cast("birth_date")).to eq("1990-01-02")
    expect(record.birth_date).to eq(Date.new(1990, 1, 2))
    expect(record.phone_number).to eq("501-234-567")
  end

  it "stores a blank phone number as NULL" do
    record = profile(phone_number: "   ", birth_date: Date.new(1990, 1, 2))

    expect(record.reload.read_attribute_before_type_cast("phone_number")).to be_nil
    expect(record.birth_date).to eq(Date.new(1990, 1, 2))
  end

  it "does not allow a ransack probe of the phone number" do
    sql = described_class.ransack(phone_number_cont: "501").result.to_sql

    expect(described_class.ransackable_attributes).not_to include("phone_number", "birth_date")
    expect(sql).not_to include("phone_number")
  end

  it "copies a changed birth date into the offer application as ciphertext" do
    user = create(:user, organization:)
    record = profile(user:, birth_date: Date.new(1990, 1, 2))
    application = Decidim::Volunteering::Offers::OfferApplication.create!(
      offer: create(:offer, organization:),
      user:,
      application_type: "individual",
      application_status: "accepted",
      first_name: "Jan",
      last_name: "Nowak",
      birth_date: "1990-01-02"
    )

    expect(Decidim::Volunteering::Offers::Admin::VerificationOfferMailer).not_to receive(:send_application_status_changed_to_volunteer)

    record.update!(birth_date: Date.new(1991, 2, 3))

    application.reload
    expect(application.birth_date).to eq("1991-02-03")
    expect(application.read_attribute_before_type_cast("birth_date")).not_to eq("1991-02-03")
  end

  it "stores the guardian email as ciphertext and keeps its spelling" do
    first = profile(guardian_consent_email: "Guardian@example.org")
    second = profile(guardian_consent_email: "Guardian@example.org")

    first.reload
    expect(first.guardian_consent_email).to eq("Guardian@example.org")
    expect(first.read_attribute_before_type_cast("guardian_consent_email")).not_to eq("Guardian@example.org")
    expect(first.read_attribute_before_type_cast("guardian_consent_email")).not_to eq(
      second.reload.read_attribute_before_type_cast("guardian_consent_email")
    )
  end

  it "reads a guardian email that is still stored as plaintext" do
    record = write_raw(profile(guardian_consent_email: "old@example.org"), guardian_consent_email: "guardian@example.org")

    expect(record.read_attribute_before_type_cast("guardian_consent_email")).to eq("guardian@example.org")
    expect(record.guardian_consent_email).to eq("guardian@example.org")
  end

  it "stores a blank guardian email as NULL and keeps a present one in the cleanup check" do
    present = profile(guardian_consent_email: "guardian@example.org")
    blank = profile(guardian_consent_email: "   ")

    expect(blank.reload.read_attribute_before_type_cast("guardian_consent_email")).to be_nil
    expect(described_class.where("guardian_consent_email <> ''").where(id: [present.id, blank.id]).pluck(:id)).to contain_exactly(present.id)
  end

  it "stores the profile name as ciphertext and keeps its spelling" do
    first = profile(first_name: "Łukasz", last_name: "Kowalski")
    second = profile(first_name: "Łukasz", last_name: "Kowalski")

    first.reload
    expect(first.first_name).to eq("Łukasz")
    expect(first.last_name).to eq("Kowalski")
    expect(first.read_attribute_before_type_cast("first_name")).not_to eq("Łukasz")
    expect(first.read_attribute_before_type_cast("last_name")).not_to eq("Kowalski")
    expect(first.read_attribute_before_type_cast("first_name")).not_to eq(second.reload.read_attribute_before_type_cast("first_name"))
  end

  it "stores a blank profile name as NULL" do
    record = profile(first_name: "   ", last_name: "")

    expect(record.reload.read_attribute_before_type_cast("first_name")).to be_nil
    expect(record.read_attribute_before_type_cast("last_name")).to be_nil
    expect(record.first_name).to be_nil
  end

  it "finds a profile by a normalized name and ignores a short token" do
    matching = profile(first_name: "Łukasz", last_name: "Kowalski")
    profile(first_name: "Jan", last_name: "Nowak")
    indexed = Decidim::Volunteering::Accounts::ProfileNameBlindIndex

    expect(indexed.matching_profile_ids("Łukasz")).to contain_exactly(matching.id)
    expect(indexed.matching_profile_ids("jan kow")).to be_empty
    expect(indexed.matching_profile_ids("lu")).to be_nil
  end

  it "matches a first name and a last name as separate tokens" do
    matching = profile(first_name: "Jan", last_name: "Kowalski")
    profile(first_name: "Jan", last_name: "Nowak")

    expect(Decidim::Volunteering::Accounts::ProfileNameBlindIndex.matching_profile_ids("jan kow")).to contain_exactly(matching.id)
  end

  it "sorts profiles by decrypted last name without ordering the encrypted column" do
    later = profile(first_name: "Anna", last_name: "Zet")
    earlier = profile(first_name: "Łukasz", last_name: "Adamski")
    ordered = Decidim::Volunteering::Accounts::ProfileNameOrder.order_relation(
      described_class.where(id: [later.id, earlier.id]),
      last_name: ->(record) { record.last_name },
      first_name: ->(record) { record.first_name }
    )

    expect(ordered.to_sql).not_to include("ORDER BY \"decidim_volunteering_user_additional_data\".\"last_name\"")
    expect(ordered.to_sql).not_to include("ORDER BY \"decidim_volunteering_user_additional_data\".\"first_name\"")
    expect(ordered.map(&:id)).to eq([earlier.id, later.id])
  end

  it "does not allow a ransack probe of the profile name" do
    sql = described_class.ransack(first_name_cont: "Lukasz").result.to_sql

    expect(described_class.ransackable_attributes).not_to include("first_name", "last_name")
    expect(sql).not_to include("first_name")
  end

  it "copies a changed profile name into the offer application as ciphertext" do
    user = create(:user, organization:)
    record = profile(user:, first_name: "Jan", last_name: "Nowak")
    application = Decidim::Volunteering::Offers::OfferApplication.create!(
      offer: create(:offer, organization:),
      user:,
      application_type: "individual",
      application_status: "accepted",
      first_name: "Jan",
      last_name: "Nowak"
    )

    expect(Decidim::Volunteering::Offers::Admin::VerificationOfferMailer).not_to receive(:send_application_status_changed_to_volunteer)

    record.update!(first_name: "Anna")

    application.reload
    expect(application.first_name).to eq("Anna")
    expect(application.read_attribute_before_type_cast("first_name")).not_to eq("Anna")
    expect(
      Decidim::Volunteering::Offers::NameBlindIndex.matching_application_ids("anna", application_ids: Decidim::Volunteering::Offers::OfferApplication.select(:id))
    ).to include(application.id)
    expect(Decidim::Volunteering::Accounts::ProfileNameBlindIndex.matching_profile_ids("anna")).to include(record.id)
  end

  it "does not allow a ransack probe of the guardian email" do
    sql = described_class.ransack(guardian_consent_email_cont: "guardian").result.to_sql

    expect(described_class.ransackable_attributes).not_to include("guardian_consent_email")
    expect(sql).not_to include("guardian_consent_email")
  end

  def expected_age(birth_date)
    today = Time.zone.today
    age = today.year - birth_date.year
    age -= 1 if birth_date.change(year: today.year) > today
    age
  end
end
