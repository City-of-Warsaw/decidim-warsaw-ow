# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"

RSpec.describe Decidim::Volunteering::Accounts::EncryptProfileBirthDateAndPhone do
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

  it "encrypts plaintext birth date and phone number and skips a second run" do
    plaintext = write_raw(
      profile(birth_date: Date.new(1991, 2, 3), phone_number: "111"),
      birth_date: "1990-01-02",
      phone_number: "501-234-567"
    )
    already = profile(birth_date: Date.new(1985, 5, 5), phone_number: "501000111")
    calls = 0
    allow_any_instance_of(Decidim::Volunteering::Accounts::UserAdditionalData).to receive(:update_columns).and_wrap_original do |method, *args| # rubocop:disable RSpec/AnyInstance
      calls += 1
      method.call(*args)
    end

    expect(described_class.call(dry_run: false)).to eq(0)
    expect(calls).to eq(1)

    plaintext.reload
    expect(plaintext.birth_date).to eq(Date.new(1990, 1, 2))
    expect(plaintext.phone_number).to eq("501-234-567")
    expect(plaintext.read_attribute_before_type_cast("birth_date")).not_to eq("1990-01-02")
    expect(plaintext.read_attribute_before_type_cast("phone_number")).not_to eq("501-234-567")
    expect(already.reload.phone_number).to eq("501000111")

    calls = 0
    expect(described_class.call(dry_run: false)).to eq(0)
    expect(calls).to eq(0)
  end

  it "does not write in dry run and does not run profile sync" do
    record = write_raw(profile(phone_number: "111"), birth_date: "1990-01-02", phone_number: "501234567")

    expect_any_instance_of(Decidim::Volunteering::Accounts::UserAdditionalData).not_to receive(:sync_profile_data_to_applications) # rubocop:disable RSpec/AnyInstance -- backfill must not touch offer applications

    expect(described_class.call(dry_run: true)).to eq(0)
    expect(record.reload.read_attribute_before_type_cast("birth_date")).to eq("1990-01-02")
    expect(record.read_attribute_before_type_cast("phone_number")).to eq("501234567")
  end

  it "clears a blank phone number and leaves a NULL birth date empty" do
    empty = profile
    blank = write_raw(profile(birth_date: Date.new(1990, 1, 2)), phone_number: "   ")

    described_class.call(dry_run: false)

    expect(empty.reload.read_attribute_before_type_cast("birth_date")).to be_nil
    expect(empty.read_attribute_before_type_cast("phone_number")).to be_nil
    expect(blank.reload.read_attribute_before_type_cast("phone_number")).to be_nil
    expect(blank.birth_date).to eq(Date.new(1990, 1, 2))
  end

  it "limits how many rows it examines" do
    older = write_raw(profile(phone_number: "111"), phone_number: "501111111")
    newer = write_raw(profile(phone_number: "222"), phone_number: "502222222")

    described_class.call(dry_run: false, limit: 1)

    examined = [older, newer].min_by(&:id)
    untouched = [older, newer].max_by(&:id)
    expect(examined.reload.read_attribute_before_type_cast("phone_number")).not_to eq(examined.phone_number)
    expect(untouched.reload.read_attribute_before_type_cast("phone_number")).to eq(untouched.phone_number)
  end

  it "does not encrypt identity documents and does not run profile sync" do
    record = write_raw(
      profile(pesel: "85010112370", phone_number: "111"),
      pesel: "85010112370",
      phone_number: "501234567",
      birth_date: "1990-01-02"
    )

    expect_any_instance_of(Decidim::Volunteering::Accounts::UserAdditionalData).not_to receive(:sync_profile_data_to_applications) # rubocop:disable RSpec/AnyInstance

    described_class.call(dry_run: false)

    record.reload
    expect(record.phone_number).to eq("501234567")
    expect(record.birth_date).to eq(Date.new(1990, 1, 2))
    expect(record.read_attribute_before_type_cast("phone_number")).not_to eq("501234567")
    expect(record.read_attribute_before_type_cast("pesel")).to eq("85010112370")
  end

  it "refuses to run when encryption keys are missing" do
    allow(ActiveRecord::Encryption.config).to receive(:primary_key).and_return(nil)

    expect { described_class.call(dry_run: true) }.to raise_error(described_class::MissingEncryptionKeys)
  end
end
