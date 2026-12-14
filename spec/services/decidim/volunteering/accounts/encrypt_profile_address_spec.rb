# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"

RSpec.describe Decidim::Volunteering::Accounts::EncryptProfileAddress do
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

  it "encrypts every plaintext address and skips a second run" do
    plaintext = write_raw(
      profile(street_name: "Inna", postal_code: "11111", city: "Kraków"),
      street_name: "Marszałkowska",
      building_no: "10",
      postal_code: "00001",
      city: "Warszawa"
    )
    already = profile(street_name: "Puławska", postal_code: "02515", city: "Warszawa")
    calls = 0
    allow_any_instance_of(Decidim::Volunteering::Accounts::UserAdditionalData).to receive(:update_columns).and_wrap_original do |method, *args| # rubocop:disable RSpec/AnyInstance
      calls += 1
      method.call(*args)
    end

    expect(described_class.call(dry_run: false)).to eq(0)
    expect(calls).to eq(1)

    plaintext.reload
    expect(plaintext.street_name).to eq("Marszałkowska")
    expect(plaintext.postal_code).to eq("00001")
    expect(plaintext.city).to eq("Warszawa")
    expect(plaintext.read_attribute_before_type_cast("postal_code")).not_to match(/\A\d{5}\z/)
    expect(already.reload.street_name).to eq("Puławska")

    calls = 0
    expect(described_class.call(dry_run: false)).to eq(0)
    expect(calls).to eq(0)
  end

  it "does not write in dry run and does not run profile sync" do
    record = write_raw(profile(postal_code: "11111"), postal_code: "00001", city: "Warszawa")

    expect_any_instance_of(Decidim::Volunteering::Accounts::UserAdditionalData).not_to receive(:sync_profile_data_to_applications) # rubocop:disable RSpec/AnyInstance -- backfill must not touch offer applications

    expect(described_class.call(dry_run: true)).to eq(0)
    expect(record.reload.read_attribute_before_type_cast("postal_code")).to eq("00001")
    expect(record.read_attribute_before_type_cast("city")).to eq("Warszawa")
  end

  it "leaves NULL address columns empty and clears a blank string" do
    empty = profile
    blank = write_raw(profile, street_name: "   ", postal_code: "")

    described_class.call(dry_run: false)

    expect(empty.reload.read_attribute_before_type_cast("street_name")).to be_nil
    expect(empty.read_attribute_before_type_cast("postal_code")).to be_nil
    expect(blank.reload.read_attribute_before_type_cast("street_name")).to be_nil
    expect(blank.read_attribute_before_type_cast("postal_code")).to be_nil
  end

  it "limits how many rows it examines" do
    older = write_raw(profile(postal_code: "11111"), postal_code: "00001")
    newer = write_raw(profile(postal_code: "22222"), postal_code: "99999")

    described_class.call(dry_run: false, limit: 1)

    examined = [older, newer].min_by(&:id)
    untouched = [older, newer].max_by(&:id)
    expect(examined.reload.read_attribute_before_type_cast("postal_code")).not_to eq(examined.postal_code)
    expect(untouched.reload.read_attribute_before_type_cast("postal_code")).to eq(untouched.postal_code)
  end

  it "does not encrypt identity documents and does not run profile sync" do
    record = write_raw(
      profile(pesel: "85010112360", postal_code: "11111"),
      pesel: "85010112360",
      postal_code: "00001"
    )

    expect_any_instance_of(Decidim::Volunteering::Accounts::UserAdditionalData).not_to receive(:sync_profile_data_to_applications) # rubocop:disable RSpec/AnyInstance

    described_class.call(dry_run: false)

    record.reload
    expect(record.postal_code).to eq("00001")
    expect(record.read_attribute_before_type_cast("postal_code")).not_to eq("00001")
    expect(record.read_attribute_before_type_cast("pesel")).to eq("85010112360")
  end

  it "refuses to run when encryption keys are missing" do
    allow(ActiveRecord::Encryption.config).to receive(:primary_key).and_return(nil)

    expect { described_class.call(dry_run: true) }.to raise_error(described_class::MissingEncryptionKeys)
  end
end
