# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"

RSpec.describe Decidim::Volunteering::Accounts::EncryptProfileNames do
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

  it "encrypts a plaintext name, builds the index, and skips a second run" do
    plaintext = write_raw(profile, first_name: "Łukasz", last_name: "Kowalski")
    already = profile(first_name: "Anna", last_name: "Nowak")
    calls = 0
    allow_any_instance_of(Decidim::Volunteering::Accounts::UserAdditionalData).to receive(:update_columns).and_wrap_original do |method, *args| # rubocop:disable RSpec/AnyInstance
      calls += 1
      method.call(*args)
    end

    expect(described_class.call(dry_run: false)).to eq(0)
    expect(calls).to eq(1)

    plaintext.reload
    expect(plaintext.first_name).to eq("Łukasz")
    expect(plaintext.last_name).to eq("Kowalski")
    expect(plaintext.read_attribute_before_type_cast("first_name")).not_to eq("Łukasz")
    expect(Decidim::Volunteering::Accounts::ProfileNameBlindIndex.matching_profile_ids("lukasz")).to include(plaintext.id)
    expect(already.reload.first_name).to eq("Anna")

    calls = 0
    expect(described_class.call(dry_run: false)).to eq(0)
    expect(calls).to eq(0)
  end

  it "does not write in dry run and does not run profile sync" do
    record = write_raw(profile, first_name: "Łukasz", last_name: "Kowalski")

    expect_any_instance_of(Decidim::Volunteering::Accounts::UserAdditionalData).not_to receive(:sync_profile_data_to_applications) # rubocop:disable RSpec/AnyInstance -- backfill must not touch offer applications

    expect(described_class.call(dry_run: true)).to eq(0)
    expect(record.reload.read_attribute_before_type_cast("first_name")).to eq("Łukasz")
    expect(Decidim::Volunteering::Accounts::ProfileNameBlindIndex.matching_profile_ids("lukasz")).not_to include(record.id)
  end

  it "encrypts only the name columns" do
    record = write_raw(
      profile(phone_number: "501234567"),
      first_name: "Łukasz",
      last_name: "Kowalski",
      phone_number: "501234567"
    )

    expect_any_instance_of(Decidim::Volunteering::Accounts::UserAdditionalData).not_to receive(:sync_profile_data_to_applications) # rubocop:disable RSpec/AnyInstance

    described_class.call(dry_run: false)

    record.reload
    expect(record.first_name).to eq("Łukasz")
    expect(record.read_attribute_before_type_cast("first_name")).not_to eq("Łukasz")
    expect(record.read_attribute_before_type_cast("phone_number")).to eq("501234567")
  end

  it "refuses to run when encryption keys are missing" do
    allow(ActiveRecord::Encryption.config).to receive(:primary_key).and_return(nil)

    expect { described_class.call(dry_run: true) }.to raise_error(described_class::MissingEncryptionKeys)
  end

  it "refuses to run when the blind index key is missing" do
    allow(Decidim::Volunteering::Offers::NameBlindIndex).to receive(:blind_index_key)
      .and_raise(Decidim::Volunteering::Offers::NameBlindIndex::MissingKey, "BLIND_INDEX_KEY is missing")

    expect { described_class.call(dry_run: true) }.to raise_error(described_class::MissingEncryptionKeys)
  end
end
