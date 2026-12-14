# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/events/test/factories"

RSpec.describe Decidim::Volunteering::Events::EventApplication do
  let(:organization) { create(:organization, available_locales: %w(pl en), default_locale: "pl") }
  let(:event) { create(:event, organization:, user: create(:user, organization:)) }

  def application_for(**attributes)
    described_class.create!(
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

  it "stores personal data as ciphertext and keeps organization name and age readable in the column" do
    record = application_for(
      first_name: "Łukasz",
      email: "lukasz@example.org",
      telephone_number: "501234567",
      amenities: "wózek",
      organization_name: "Szkoła",
      age: 16
    )

    record.reload
    expect(record.first_name).to eq("Łukasz")
    expect(record.email).to eq("lukasz@example.org")
    expect(record.telephone_number).to eq("501234567")
    expect(record.amenities).to eq("wózek")
    expect(record.read_attribute_before_type_cast("email")).not_to eq("lukasz@example.org")
    expect(record.read_attribute_before_type_cast("organization_name")).to eq("Szkoła")
    expect(record.read_attribute_before_type_cast("age")).to eq(16)
  end

  it "reads personal data that is still stored as plaintext" do
    record = write_raw(application_for, first_name: "Łukasz", email: "lukasz@example.org")

    expect(record.read_attribute_before_type_cast("email")).to eq("lukasz@example.org")
    expect(record.email).to eq("lukasz@example.org")
    expect(record.first_name).to eq("Łukasz")
  end

  it "stores a blank amenity as NULL" do
    record = application_for(amenities: "   ")

    expect(record.reload.read_attribute_before_type_cast("amenities")).to be_nil
  end

  it "sorts an event export by the decrypted last name" do
    later = application_for(first_name: "Jan", last_name: "Żuk", email: "zuk@example.org")
    earlier = application_for(first_name: "Anna", last_name: "Adamska", email: "adamska@example.org")

    ordered = Decidim::Volunteering::Offers::OfferApplicationNameOrder.order_relation(
      described_class.where(id: [later.id, earlier.id]),
      attribute: :last_name,
      secondary: :first_name
    )

    expect(ordered.pluck(:id)).to eq([earlier.id, later.id])
    expect(ordered.to_sql).not_to include("ORDER BY \"decidim_volunteering_event_applications\".\"last_name\"")
    expect(ordered.map { |application| [application.last_name, application.email] }).to eq(
      [["Adamska", "adamska@example.org"], ["Żuk", "zuk@example.org"]]
    )
  end
end
