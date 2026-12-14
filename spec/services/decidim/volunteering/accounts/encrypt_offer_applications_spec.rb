# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"

RSpec.describe Decidim::Volunteering::Accounts::EncryptOfferApplications do
  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:offer) { create(:offer, organization:) }

  def application_for(**attributes)
    Decidim::Volunteering::Offers::OfferApplication.create!(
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

  it "encrypts plaintext personal data, rebuilds the name index and skips a second run" do
    plaintext = write_raw(
      application_for(first_name: "Inny", pesel: "85010112341"),
      first_name: "Łukasz",
      pesel: "85010112341",
      passport_number: "ab1"
    )
    already = application_for(first_name: "Anna", pesel: "85010112342")
    calls = 0
    allow_any_instance_of(Decidim::Volunteering::Offers::OfferApplication).to receive(:update_columns).and_wrap_original do |method, *args| # rubocop:disable RSpec/AnyInstance
      calls += 1
      method.call(*args)
    end

    expect(described_class.call(dry_run: false)).to eq(0)
    expect(calls).to eq(1)

    plaintext.reload
    expect(plaintext.first_name).to eq("Łukasz")
    expect(plaintext.pesel).to eq("85010112341")
    expect(plaintext.passport_number).to eq("AB1")
    expect(plaintext.read_attribute_before_type_cast("pesel")).not_to match(/\A\d{11}\z/)
    expect(already.reload.first_name).to eq("Anna")
    expect(
      Decidim::Volunteering::Offers::NameBlindIndex.matching_application_ids("lukasz", application_ids: Decidim::Volunteering::Offers::OfferApplication.select(:id))
    ).to contain_exactly(plaintext.id)

    calls = 0
    expect(described_class.call(dry_run: false)).to eq(0)
    expect(calls).to eq(0)
  end

  it "does not write in dry run and does not send a status mail" do
    record = write_raw(application_for(pesel: "85010112343"), pesel: "85010112343", first_name: "Anna")

    expect(Decidim::Volunteering::Offers::Admin::VerificationOfferMailer).not_to receive(:send_application_status_changed_to_volunteer)

    expect(described_class.call(dry_run: true)).to eq(0)
    expect(record.reload.read_attribute_before_type_cast("pesel")).to eq("85010112343")
    expect(record.read_attribute_before_type_cast("first_name")).to eq("Anna")
  end

  it "limits how many rows it examines" do
    older = write_raw(application_for(pesel: "85010112344"), pesel: "85010112344")
    newer = write_raw(application_for(pesel: "85010112350"), pesel: "85010112350")

    described_class.call(dry_run: false, limit: 1)

    examined = [older, newer].min_by(&:id)
    untouched = [older, newer].max_by(&:id)
    expect(examined.reload.read_attribute_before_type_cast("pesel")).not_to eq(examined.pesel)
    expect(untouched.reload.read_attribute_before_type_cast("pesel")).to eq(untouched.pesel)
  end

  it "refuses to run when encryption keys are missing" do
    allow(ActiveRecord::Encryption.config).to receive(:primary_key).and_return(nil)

    expect { described_class.call(dry_run: true) }.to raise_error(described_class::MissingEncryptionKeys)
  end

  it "refuses to run when the blind index key is missing" do
    allow(Decidim::Volunteering::Offers::NameBlindIndex).to receive(:blind_index_key).and_raise(
      Decidim::Volunteering::Offers::NameBlindIndex::MissingKey, "BLIND_INDEX_KEY is missing"
    )

    expect { described_class.call(dry_run: true) }.to raise_error(described_class::MissingEncryptionKeys, /BLIND_INDEX_KEY/)
  end
end
