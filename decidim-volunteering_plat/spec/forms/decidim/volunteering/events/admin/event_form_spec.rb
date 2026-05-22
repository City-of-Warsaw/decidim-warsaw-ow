# frozen_string_literal: true

require "spec_helper"

describe Decidim::Volunteering::Events::Admin::EventForm do
  subject { described_class.from_params(attributes).with_context({ current_organization: organization, current_user: user }) }

  let(:organization) { create(:organization) }
  let(:user) { create(:user) }
  let(:title) do
    {
      en: "Test Event",
      pl: "Testowanie wydarzenie"
    }
  end
  let(:description) do
    {
      en: "Event description",
      pl: "Opis wydarzenia"
    }
  end
  let(:age) { 0 }
  let(:event_start_date) { 14.days.from_now }
  let(:event_end_date) { 16.days.from_now }
  let(:registration_start_date) { Time.zone.now }
  let(:registration_end_date) { 1.day.from_now }
  let(:recipients) { [Decidim::VolunteeringPlat.role("volunteer")] }
  let(:registration_method) { "decidim_form" }
  let(:registration_url) { "" }
  let(:registration_email) { "" }
  let(:format_type) { ["online"] }
  let(:main_category) { "test" }
  let(:categories) { [] }
  let(:location_type) { "exact_address" }
  let(:online) { false }
  let(:in_person) { true }
  let(:street_name) { "Testowa" }
  let(:building_no) { "1" }
  let(:apartment_no) { "" }
  let(:postal_code) { "12345" }
  let(:city) { "Warszawa" }
  let(:district) { "test" }
  let(:place_name) { "" }
  let(:districts) { [] }
  let(:leading_person) { "" }

  let(:attributes) do
    {
      "event" => {
        "title_pl" => title[:pl],
        "title_en" => title[:en],
        "description_pl" => description[:pl],
        "description_en" => description[:en],
        "event_start_date" => event_start_date,
        "event_end_date" => event_end_date,
        "registration_method" => registration_method,
        "age" => age,
        "recipients" => recipients,
        "registration_url" => registration_url,
        "registration_email" => registration_email,
        "main_category" => main_category,
        "categories" => categories,
        "format_type" => format_type,
        "location_type" => location_type,
        "online" => online,
        "in_person" => in_person,
        "street_name" => street_name,
        "building_no" => building_no,
        "apartment_no" => apartment_no,
        "postal_code" => postal_code,
        "city" => city,
        "district" => district,
        "place_name" => place_name,
        "districts" => districts,
        "leading_person" => leading_person,
        "registration_start_date" => registration_start_date,
        "registration_end_date" => registration_end_date
      }
    }
  end

  context "when everything is OK" do
    it "is valid" do
      is_expected.to be_valid
    end
  end
  context "when default locale title is present" do
    let(:title) do
      { en: "Default locale title" }
    end

    it "is valid" do
      is_expected.to be_valid
    end
  end

  context "when title is missing" do
    let(:title) { {} }

    it "is invalid" do
      is_expected.to be_invalid
    end
  end

  context "when description is missing" do
    let(:description) { {} }

    it "is invalid" do
      is_expected.to be_invalid
    end
  end

  context "when default locale description is present" do
    let(:description) do
      { en: "Default locale description" }
    end

    it "is valid" do
      is_expected.to be_valid
    end
  end

  describe "dates validation" do
    describe "registration start date" do
      context "when is not present" do
        let(:registration_start_date) { nil }

        it "is not valid" do
          is_expected.to be_invalid
        end
      end

      context "when date is today" do
        let(:registration_start_date) { Time.zone.now }

        it "is valid" do
          is_expected.to be_valid
        end
      end
    end

    context "registration end date" do
      context "when date is not present" do
        let(:registration_end_date) { nil }

        it "is not valid" do
          is_expected.to be_invalid
        end
      end

      context "when date is in the past" do
        let(:registration_start_date) { 2.days.from_now }
        let(:registration_end_date) { 1.day.from_now }

        it "is not valid" do
          is_expected.to be_invalid
        end
      end
    end

    context "when registration start date is after registration end date" do
      let(:registration_start_date) { 2.days.from_now }
      let(:registration_end_date) { 1.day.from_now }

      it "is not valid" do
        is_expected.to be_invalid
      end
    end

    context "when registration start date and registration end date are the same day" do
      let(:registration_start_date) { 1.day.from_now.beginning_of_day }
      let(:registration_end_date) { 1.day.from_now.beginning_of_day + 1.hour }

      it "is valid" do
        is_expected.to be_valid
      end
    end

    describe "event visibility dates" do
      context "when event start date is not present" do
        let(:event_start_date) { nil }

        it "is not valid" do
          is_expected.to be_invalid
        end
      end

      context "when event start date is in the past" do
        let(:registration_start_date) { 6.days.ago }
        let(:registration_end_date) { 5.days.ago }
        let(:event_start_date) { 2.days.ago }
        let(:event_end_date) { 1.day.ago }

        it "is not valid" do
          is_expected.to be_invalid
        end
      end

      context "when event end date is not present" do
        let(:event_end_date) { nil }

        it "is not valid" do
          is_expected.to be_invalid
        end
      end

      context "when event end date is before event start date" do
        let(:event_end_date) { event_start_date - 1.day }

        it "is invalid" do
          is_expected.to be_invalid
        end
      end
    end

    context "when registration end date is same day as event start date" do
      let(:event_start_date) { registration_end_date.to_date }
      let(:event_end_date) { event_start_date + 1.day }

      it "is valid" do
        is_expected.to be_valid
      end
    end

    context "when registration day is same as event day" do
      let(:registration_start_date) { Time.zone.today.beginning_of_day }
      let(:registration_end_date) { registration_start_date + 5.hours }
      let(:event_start_date) { registration_start_date.beginning_of_day }
      let(:event_end_date) { event_start_date.end_of_day }

      it "is valid" do
        is_expected.to be_valid
      end
    end
  end

  context "when event duration takes up to 3 days" do
    let(:event_start_date) { 1.day.from_now }
    let(:event_end_date) { 3.days.from_now }

    it "is valid" do
      is_expected.to be_valid
    end
  end

  context "when event duration is longer than 3 days" do
    let(:event_start_date) { 1.day.from_now }
    let(:event_end_date) { 4.days.from_now }

    it "is invalid" do
      is_expected.to be_invalid
    end
  end
end