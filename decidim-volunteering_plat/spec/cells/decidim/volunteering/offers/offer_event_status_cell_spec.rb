# frozen_string_literal: true

require File.expand_path("../../../../../../spec/rails_helper", __dir__)
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"

RSpec.describe Decidim::Volunteering::Offers::OfferEventStatusCell do
  subject { described_class.new(offer_event) }

  let(:organization) { create(:organization, available_locales: [:en]) }
  let(:institution) { create(:institution, :confirmed, organization:) }
  let(:offer) { create(:offer, organization:, institution:, status: :active) }

  around do |example|
    Decidim::Volunteering::Offer.skip_callback(:validation, :after, :geocode)
    example.run
  ensure
    Decidim::Volunteering::Offer.set_callback(
      :validation,
      :after,
      :geocode,
      if: -> { address.present? && address_changed? }
    )
  end

  def build_event(**attributes)
    Decidim::Volunteering::Offers::OfferEvent.create!(
      {
        offer:,
        title: { en: "Training", pl: "Szkolenie" },
        description: { en: "Desc", pl: "Opis" },
        allowed_application_statuses: []
      }.merge(attributes)
    )
  end

  def filtered_ids(status)
    offer.offer_events.with_registrations_count.ransack(status_eq: status).result.map(&:id)
  end

  context "when registration has started and the last block has already ended" do
    let(:offer_event) do
      event = build_event(
        status: "in_progress",
        has_blocks: true,
        start_date: Date.current,
        end_date: Date.current,
        sign_up_start_date: 2.days.ago,
        sign_up_end_date: Date.current.end_of_day
      )
      Decidim::Volunteering::Offers::OfferEventBlock.create!(
        offer_event: event,
        title: { en: "Morning block", pl: "Blok poranny" },
        start_at: 3.hours.ago,
        end_at: 1.hour.ago,
        capacity: 10,
        virtual_block: false
      )
      event
    end

    it "shows the event as finished and keeps it out of the in-progress filter" do
      expect(offer_event.list_status).to eq("finished")
      expect(subject.send(:status)).to eq("finished")
      expect(subject.send(:success?)).to be(false)
      expect(subject.send(:warning?)).to be(false)
      expect(filtered_ids("finished")).to contain_exactly(offer_event.id)
      expect(filtered_ids("in_progress")).to be_empty
    end
  end

  context "when registration has not opened and the event is still ahead" do
    let(:offer_event) do
      build_event(
        status: "in_progress",
        has_blocks: false,
        start_date: Date.current + 2.days,
        end_date: Date.current + 2.days,
        sign_up_start_date: 1.day.from_now,
        sign_up_end_date: 2.days.from_now
      )
    end

    it "shows the event as upcoming" do
      expect(offer_event.list_status).to eq("upcoming")
      expect(subject.send(:status)).to eq("upcoming")
      expect(subject.send(:success?)).to be(false)
      expect(subject.send(:warning?)).to be(true)
      expect(filtered_ids("upcoming")).to contain_exactly(offer_event.id)
      expect(filtered_ids("in_progress")).to be_empty
    end
  end

  context "when registration has opened and the event has not ended" do
    let(:offer_event) do
      build_event(
        status: "upcoming",
        has_blocks: false,
        start_date: Date.current + 2.days,
        end_date: Date.current + 2.days,
        sign_up_start_date: 1.day.ago,
        sign_up_end_date: 2.days.from_now
      )
    end

    it "shows the event as in progress" do
      expect(offer_event.list_status).to eq("in_progress")
      expect(subject.send(:status)).to eq("in_progress")
      expect(subject.send(:success?)).to be(true)
      expect(subject.send(:warning?)).to be(false)
      expect(filtered_ids("in_progress")).to contain_exactly(offer_event.id)
      expect(filtered_ids("upcoming")).to be_empty
    end
  end

  context "when registration has ended and the event has not ended" do
    let(:offer_event) do
      build_event(
        status: "upcoming",
        has_blocks: false,
        start_date: Date.current + 1.day,
        end_date: Date.current + 1.day,
        sign_up_start_date: 3.days.ago,
        sign_up_end_date: 1.day.ago
      )
    end

    it "keeps the event in progress until the event ends" do
      expect(offer_event.list_status).to eq("in_progress")
      expect(filtered_ids("in_progress")).to contain_exactly(offer_event.id)
    end
  end

  context "when the event ended before registration opened" do
    let(:offer_event) do
      build_event(
        status: "upcoming",
        has_blocks: false,
        start_date: Date.current - 2.days,
        end_date: Date.current - 1.day,
        sign_up_start_date: 1.day.from_now,
        sign_up_end_date: 2.days.from_now
      )
    end

    it "shows the event as finished" do
      expect(offer_event.list_status).to eq("finished")
      expect(subject.send(:status)).to eq("finished")
      expect(filtered_ids("finished")).to contain_exactly(offer_event.id)
      expect(filtered_ids("upcoming")).to be_empty
    end
  end
end
