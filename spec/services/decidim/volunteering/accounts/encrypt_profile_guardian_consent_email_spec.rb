# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"

RSpec.describe Decidim::Volunteering::Accounts::EncryptProfileGuardianConsentEmail do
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

  it "encrypts a plaintext guardian email and skips a second run" do
    plaintext = write_raw(
      profile(guardian_consent_email: "old@example.org"),
      guardian_consent_email: "Guardian@example.org"
    )
    already = profile(guardian_consent_email: "kept@example.org")
    calls = 0
    allow_any_instance_of(Decidim::Volunteering::Accounts::UserAdditionalData).to receive(:update_columns).and_wrap_original do |method, *args| # rubocop:disable RSpec/AnyInstance
      calls += 1
      method.call(*args)
    end

    expect(described_class.call(dry_run: false)).to eq(0)
    expect(calls).to eq(1)

    plaintext.reload
    expect(plaintext.guardian_consent_email).to eq("Guardian@example.org")
    expect(plaintext.read_attribute_before_type_cast("guardian_consent_email")).not_to eq("Guardian@example.org")
    expect(already.reload.guardian_consent_email).to eq("kept@example.org")

    calls = 0
    expect(described_class.call(dry_run: false)).to eq(0)
    expect(calls).to eq(0)
  end

  it "does not write in dry run and does not run profile sync" do
    record = write_raw(profile(guardian_consent_email: "old@example.org"), guardian_consent_email: "guardian@example.org")

    expect_any_instance_of(Decidim::Volunteering::Accounts::UserAdditionalData).not_to receive(:sync_profile_data_to_applications) # rubocop:disable RSpec/AnyInstance -- backfill must not touch offer applications

    expect(described_class.call(dry_run: true)).to eq(0)
    expect(record.reload.read_attribute_before_type_cast("guardian_consent_email")).to eq("guardian@example.org")
  end

  it "clears a blank guardian email and leaves NULL empty" do
    empty = profile
    blank = write_raw(profile(guardian_consent_email: "old@example.org"), guardian_consent_email: "   ")

    described_class.call(dry_run: false)

    expect(empty.reload.read_attribute_before_type_cast("guardian_consent_email")).to be_nil
    expect(blank.reload.read_attribute_before_type_cast("guardian_consent_email")).to be_nil
  end

  it "limits how many rows it examines" do
    older = write_raw(profile(guardian_consent_email: "old@example.org"), guardian_consent_email: "older@example.org")
    newer = write_raw(profile(guardian_consent_email: "old@example.org"), guardian_consent_email: "newer@example.org")

    described_class.call(dry_run: false, limit: 1)

    examined = [older, newer].min_by(&:id)
    untouched = [older, newer].max_by(&:id)
    expect(examined.reload.read_attribute_before_type_cast("guardian_consent_email")).not_to eq(examined.guardian_consent_email)
    expect(untouched.reload.read_attribute_before_type_cast("guardian_consent_email")).to eq(untouched.guardian_consent_email)
  end

  it "does not encrypt the phone number and does not run profile sync" do
    record = write_raw(
      profile(phone_number: "501234567", guardian_consent_email: "old@example.org"),
      phone_number: "501234567",
      guardian_consent_email: "guardian@example.org"
    )

    expect_any_instance_of(Decidim::Volunteering::Accounts::UserAdditionalData).not_to receive(:sync_profile_data_to_applications) # rubocop:disable RSpec/AnyInstance

    described_class.call(dry_run: false)

    record.reload
    expect(record.guardian_consent_email).to eq("guardian@example.org")
    expect(record.read_attribute_before_type_cast("guardian_consent_email")).not_to eq("guardian@example.org")
    expect(record.read_attribute_before_type_cast("phone_number")).to eq("501234567")
  end

  it "refuses to run when encryption keys are missing" do
    allow(ActiveRecord::Encryption.config).to receive(:primary_key).and_return(nil)

    expect { described_class.call(dry_run: true) }.to raise_error(described_class::MissingEncryptionKeys)
  end
end
