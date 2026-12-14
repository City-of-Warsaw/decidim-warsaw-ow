# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"

RSpec.describe Decidim::Volunteering::Accounts::EncryptIdentityDocuments do
  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }

  def profile(**attributes)
    user = create(:user, organization:)
    Decidim::Volunteering::Accounts::UserAdditionalData.create!(
      { user:, organization:, first_name: "Jan", last_name: "Nowak" }.merge(attributes)
    )
  end

  # update_columns serializes encrypted attributes, so a legacy plaintext value has to be written as SQL.
  def write_raw(record, **attributes)
    connection = ActiveRecord::Base.connection
    sets = attributes.map { |column, value| "#{column} = #{connection.quote(value)}" }.join(", ")
    connection.execute("UPDATE decidim_volunteering_user_additional_data SET #{sets} WHERE id = #{record.id.to_i}")
    record.reload
  end

  it "encrypts every plaintext document and skips a second run" do
    plaintext = write_raw(profile(pesel: "85010112341", passport_number: "AB1"), pesel: "85010112341", passport_number: "ab1")
    already = profile(pesel: "85010112342")
    calls = 0
    allow_any_instance_of(Decidim::Volunteering::Accounts::UserAdditionalData).to receive(:update_columns).and_wrap_original do |method, *args| # rubocop:disable RSpec/AnyInstance
      calls += 1
      method.call(*args)
    end

    expect(described_class.call(dry_run: false)).to eq(0)
    expect(calls).to eq(1)

    plaintext.reload
    expect(plaintext.pesel).to eq("85010112341")
    expect(plaintext.passport_number).to eq("AB1")
    expect(plaintext.read_attribute_before_type_cast("pesel")).not_to eq("85010112341")
    expect(plaintext.read_attribute_before_type_cast("passport_number")).not_to eq("AB1")
    expect(already.reload.pesel).to eq("85010112342")

    calls = 0
    expect(described_class.call(dry_run: false)).to eq(0)
    expect(calls).to eq(0)
  end

  it "does not write in dry run and does not run profile sync" do
    record = write_raw(profile(pesel: "85010112343"), pesel: "85010112343")

    expect_any_instance_of(Decidim::Volunteering::Accounts::UserAdditionalData).not_to receive(:sync_profile_data_to_applications) # rubocop:disable RSpec/AnyInstance -- backfill must not touch offer applications

    expect(described_class.call(dry_run: true)).to eq(0)
    expect(record.reload.read_attribute_before_type_cast("pesel")).to eq("85010112343")
  end

  it "leaves NULL documents empty and clears a blank string" do
    empty = profile
    blank = write_raw(profile, pesel: "")

    described_class.call(dry_run: false)

    expect(empty.reload.read_attribute_before_type_cast("pesel")).to be_nil
    expect(blank.reload.read_attribute_before_type_cast("pesel")).to be_nil
  end

  it "limits how many rows it examines" do
    older = write_raw(profile(pesel: "85010112344"), pesel: "85010112344")
    newer = write_raw(profile(pesel: "85010112350"), pesel: "85010112350")

    described_class.call(dry_run: false, limit: 1)

    examined = [older, newer].min_by(&:id)
    untouched = [older, newer].max_by(&:id)
    expect(examined.reload.read_attribute_before_type_cast("pesel")).not_to eq(examined.pesel)
    expect(untouched.reload.read_attribute_before_type_cast("pesel")).to eq(untouched.pesel)
  end

  it "does not run profile sync while encrypting" do
    record = write_raw(profile(pesel: "85010112351"), pesel: "85010112351")

    expect_any_instance_of(Decidim::Volunteering::Accounts::UserAdditionalData).not_to receive(:sync_profile_data_to_applications) # rubocop:disable RSpec/AnyInstance

    described_class.call(dry_run: false)
    expect(record.reload.pesel).to eq("85010112351")
  end

  it "does not encrypt the address while encrypting documents" do
    record = write_raw(
      profile(pesel: "85010112370", postal_code: "00001", city: "Warszawa"),
      pesel: "85010112370",
      postal_code: "00001",
      city: "Warszawa"
    )

    described_class.call(dry_run: false)

    record.reload
    expect(record.pesel).to eq("85010112370")
    expect(record.read_attribute_before_type_cast("pesel")).not_to eq("85010112370")
    expect(record.read_attribute_before_type_cast("postal_code")).to eq("00001")
    expect(record.read_attribute_before_type_cast("city")).to eq("Warszawa")
  end

  it "refuses to run when encryption keys are missing" do
    allow(ActiveRecord::Encryption.config).to receive(:primary_key).and_return(nil)

    expect { described_class.call(dry_run: true) }.to raise_error(described_class::MissingEncryptionKeys)
  end
end
