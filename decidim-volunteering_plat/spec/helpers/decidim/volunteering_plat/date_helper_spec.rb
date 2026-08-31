# frozen_string_literal: true

require "spec_helper"

describe Decidim::VolunteeringPlat::DateHelper do
  subject(:helper) do
    Class.new do
      include Decidim::VolunteeringPlat::DateHelper
    end.new
  end

  let(:now) { Time.zone.parse("2026-08-06 12:00:00") }

  around do |example|
    Time.use_zone("Europe/Warsaw") { example.run }
  end

  describe "#remaining_time_parts" do
    it "returns days when at least 24 hours remain (floor)" do
      ends_at = now + 24.hours
      expect(helper.remaining_time_parts(ends_at, now: now)).to eq(unit: :days, count: 1)
    end

    it "floors partial days to whole days" do
      ends_at = now + 47.hours + 50.minutes
      expect(helper.remaining_time_parts(ends_at, now: now)).to eq(unit: :days, count: 1)
    end

    it "returns hours when between 1 and 24 hours remain (floor)" do
      ends_at = now + 23.hours + 50.minutes
      expect(helper.remaining_time_parts(ends_at, now: now)).to eq(unit: :hours, count: 23)
    end

    it "never returns 0 hours — switches to minutes" do
      ends_at = now + 50.minutes
      expect(helper.remaining_time_parts(ends_at, now: now)).to eq(unit: :minutes, count: 50)
    end

    it "returns seconds below 1 minute" do
      ends_at = now + 59.seconds
      expect(helper.remaining_time_parts(ends_at, now: now)).to eq(unit: :seconds, count: 59)
    end

    it "returns minutes for exactly 1 minute" do
      ends_at = now + 1.minute
      expect(helper.remaining_time_parts(ends_at, now: now)).to eq(unit: :minutes, count: 1)
    end

    it "never returns 0 minutes — switches to seconds" do
      ends_at = now + 30.seconds
      expect(helper.remaining_time_parts(ends_at, now: now)).to eq(unit: :seconds, count: 30)
    end

    it "returns expired when time has passed" do
      ends_at = now - 1.second
      expect(helper.remaining_time_parts(ends_at, now: now)).to eq(unit: :expired, count: 0)
    end

    it "returns expired when remaining is exactly zero" do
      expect(helper.remaining_time_parts(now, now: now)).to eq(unit: :expired, count: 0)
    end
  end

  describe "#offer_card_remaining_time_text and #offer_card_remaining_time_counter" do
    it "builds card label for hours with feminine agreement" do
      ends_at = now + 1.hour

      I18n.with_locale(:pl) do
        expect(helper.offer_card_remaining_time_text(ends_at, now: now)).to eq("Na zgłoszenie została")
        expect(helper.offer_card_remaining_time_counter(ends_at, now: now)).to eq(" 1 godzina")
      end
    end

    it "builds card label for many hours" do
      ends_at = now + 23.hours + 50.minutes

      I18n.with_locale(:pl) do
        expect(helper.offer_card_remaining_time_text(ends_at, now: now)).to eq("Na zgłoszenie zostały")
        expect(helper.offer_card_remaining_time_counter(ends_at, now: now)).to eq(" 23 godziny")
      end
    end

    it "builds card label for seconds" do
      ends_at = now + 45.seconds

      I18n.with_locale(:pl) do
        expect(helper.offer_card_remaining_time_text(ends_at, now: now)).to eq("Na zgłoszenie zostało")
        expect(helper.offer_card_remaining_time_counter(ends_at, now: now)).to eq(" 45 sekund")
      end
    end

    it "returns expired message for card" do
      ends_at = now - 1.minute

      I18n.with_locale(:pl) do
        expect(helper.offer_card_remaining_time_text(ends_at, now: now)).to eq("Nabór zakończony")
        expect(helper.offer_card_remaining_time_counter(ends_at, now: now)).to eq("")
      end
    end
  end

  describe "#offer_details_remaining_time_label" do
    it "uses accusative for one hour" do
      ends_at = now + 1.hour

      I18n.with_locale(:pl) do
        label = helper.offer_details_remaining_time_label(ends_at, now: now)
        expect(label).to include("1 godzinę")
        expect(label).to include(I18n.l(ends_at.to_date, format: :long))
      end
    end

    it "uses accusative for seconds" do
      ends_at = now + 1.second

      I18n.with_locale(:pl) do
        label = helper.offer_details_remaining_time_label(ends_at, now: now)
        expect(label).to include("1 sekundę")
      end
    end

    it "includes relative time and end date" do
      ends_at = now + 23.hours + 50.minutes

      I18n.with_locale(:pl) do
        label = helper.offer_details_remaining_time_label(ends_at, now: now)
        expect(label).to include("23 godziny")
        expect(label).to include(I18n.l(ends_at.to_date, format: :long))
      end
    end

    it "returns recruitment closed when expired" do
      ends_at = now - 1.minute

      I18n.with_locale(:pl) do
        expect(helper.offer_details_remaining_time_label(ends_at, now: now)).to eq("Nabór zakończony")
      end
    end
  end
end
