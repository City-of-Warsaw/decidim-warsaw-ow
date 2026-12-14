# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/events/test/factories"

RSpec.describe Decidim::Volunteering::Accounts::EncryptEventApplications do
  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:event) { create(:event, organization:, user: create(:user, organization:)) }

  def application_for(**attributes)
    Decidim::Volunteering::Events::EventApplication.create!(
      {
        event:,
        user: create(:user, organization:),
        first_name: "Jan",
        last_name: "Nowak",
        email: "jan@example.org"
      }.merge(attributes)
    )
  end

  def write_raw(record, **attributes)
    connection = ActiveRecord::Base.connection
    sets = attributes.map { |column, value| "#{column} = #{connection.quote(value)}" }.join(", ")
    connection.execute("UPDATE decidim_volunteering_event_applications SET #{sets} WHERE id = #{record.id.to_i}")
    record.reload
  end

  it "encrypts plaintext personal data and skips a second run" do
    plaintext = write_raw(
      application_for(email: "old@example.org"),
      first_name: "Łukasz",
      email: "lukasz@example.org",
      telephone_number: "501234567"
    )
    already = application_for(first_name: "Anna", email: "anna@example.org")
    calls = 0
    allow_any_instance_of(Decidim::Volunteering::Events::EventApplication).to receive(:update_columns).and_wrap_original do |method, *args| # rubocop:disable RSpec/AnyInstance
      calls += 1
      method.call(*args)
    end

    expect(described_class.call(dry_run: false)).to eq(0)
    expect(calls).to eq(1)

    plaintext.reload
    expect(plaintext.first_name).to eq("Łukasz")
    expect(plaintext.email).to eq("lukasz@example.org")
    expect(plaintext.telephone_number).to eq("501234567")
    expect(plaintext.read_attribute_before_type_cast("email")).not_to eq("lukasz@example.org")
    expect(already.reload.email).to eq("anna@example.org")

    calls = 0
    expect(described_class.call(dry_run: false)).to eq(0)
    expect(calls).to eq(0)
  end

  it "does not write in dry run" do
    record = write_raw(application_for, email: "plain@example.org", amenities: "   ")

    expect(described_class.call(dry_run: true)).to eq(0)
    expect(record.reload.read_attribute_before_type_cast("email")).to eq("plain@example.org")
    expect(record.read_attribute_before_type_cast("amenities")).to eq("   ")
  end

  it "clears a blank amenity and leaves NULL columns empty" do
    empty = application_for
    blank = write_raw(application_for(email: "blank@example.org"), amenities: "")

    described_class.call(dry_run: false)

    expect(empty.reload.read_attribute_before_type_cast("amenities")).to be_nil
    expect(blank.reload.read_attribute_before_type_cast("amenities")).to be_nil
    expect(blank.email).to eq("blank@example.org")
  end

  it "limits how many rows it examines" do
    older = write_raw(application_for(email: "older@example.org"), email: "older-plain@example.org")
    newer = write_raw(application_for(email: "newer@example.org"), email: "newer-plain@example.org")

    described_class.call(dry_run: false, limit: 1)

    examined = [older, newer].min_by(&:id)
    untouched = [older, newer].max_by(&:id)
    expect(examined.reload.read_attribute_before_type_cast("email")).not_to eq(examined.email)
    expect(untouched.reload.read_attribute_before_type_cast("email")).to eq(untouched.email)
  end

  it "refuses to run when encryption keys are missing" do
    allow(ActiveRecord::Encryption.config).to receive(:primary_key).and_return(nil)

    expect { described_class.call(dry_run: true) }.to raise_error(described_class::MissingEncryptionKeys)
  end
end
