# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"
require "decidim/volunteering/events/test/factories"
require "rake"

RSpec.describe Decidim::RestApi::Statistics do
  include ActiveSupport::Testing::TimeHelpers

  # A non-UTC zone, as on production, so the day boundaries are actually exercised
  let(:organization) { create(:organization, time_zone: "Europe/Warsaw") }
  let(:today) { Date.new(2026, 12, 10) }
  let(:yesterday) { today - 1 }
  let(:token) { Decidim::RestApi::ApiKey.generate_for!(issued_to: "Test").last }
  let(:snapshots) { Decidim::RestApi::StatisticsSnapshot.where(organization:) }

  # Noon in Warsaw on the current day
  before do
    travel_to(Time.utc(2026, 12, 10, 11))
    host! organization.host
  end

  def at(day, hour = 12)
    Time.find_zone("Europe/Warsaw").local(day.year, day.month, day.day, hour)
  end

  def calculate(day, **)
    Decidim::RestApi::Statistics::Calculator.new(organization, day, **).call
  end

  def record(**)
    Decidim::RestApi::Statistics::SnapshotRecorder.new(organization).call(**)
  end

  # Confirmed an hour after the registration unless stated otherwise
  def create_account(role, created_at:, confirmed_at: created_at + 1.hour, **attributes)
    create(:user, organization:, roles: [role].compact, created_at:, confirmed_at:, **attributes)
  end

  def create_coordinator(institution, **attributes)
    user = create(:user, organization:, roles: ["vplat_organizer"], **attributes)
    Decidim::Volunteering::Accounts::UserAdditionalData.create!(user:, institution:, organization:)
    user
  end

  def api_get(path, params = {})
    get "/rest-api/v1/statistics/#{path}", params:, headers: { "Authorization" => "Bearer #{token}" }
    response.parsed_body
  end

  describe "accounts" do
    before do
      create_account("vplat_volunteer", created_at: at(today - 3))
      # 00:30 in Warsaw is still the previous day in UTC
      create_account("vplat_volunteer", created_at: at(yesterday, 0) + 30.minutes)
      # A deleted volunteer keeps the role
      create_account("vplat_volunteer", created_at: at(today - 3), deleted_at: at(yesterday))
      create_account("vplat_organizer", created_at: at(yesterday))
      # A coordinator removed from the organizer keeps the account without any role
      create_account(nil, created_at: at(yesterday))
      # Not confirmed accounts are deleted after 24 hours, so they are not counted at all
      create_account("vplat_volunteer", created_at: at(yesterday), confirmed_at: nil)
      create_account("vplat_organizer", created_at: at(yesterday), confirmed_at: nil)
      # Registered before midnight, confirmed after it: counted on the day of the confirmation
      create_account("vplat_volunteer", created_at: at(yesterday, 23), confirmed_at: at(today, 8))
      # Confirming a changed e-mail address moves confirmed_at, but the account is not new
      create_account("vplat_volunteer", created_at: at(today - 60), confirmed_at: at(yesterday))
    end

    it "counts accounts as of the end of the day" do
      expect(calculate(yesterday, current_states: true)).to include(
        users_total: 5, volunteers_total: 3, coordinators_total: 1,
        users_new: 3, volunteers_new: 1, coordinators_new: 1
      )
      expect(calculate(today, current_states: true)).to include(users_total: 6, volunteers_total: 4, users_new: 1, volunteers_new: 1)
    end

    it "reconstructs totals of a past day from the creation and deletion dates" do
      expect(calculate(today - 2)).to include(users_total: 2, volunteers_total: 2, users_new: 0, coordinators_total: nil)
    end
  end

  describe "organizers" do
    let!(:verified) { create(:institution, :confirmed, :verified, organization:, created_at: at(today - 5)) }
    let!(:reverified) { create(:institution, :requires_validation, :verified, organization:, created_at: at(today - 5)) }
    let!(:unverified) { create(:institution, organization:, created_at: at(today - 2)) }
    let!(:unconfirmed) { create(:institution, organization:, created_at: at(yesterday)) }
    let!(:without_coordinator) { create(:institution, :confirmed, :verified, organization:, created_at: at(today - 5)) }

    before do
      [verified, reverified].each { |institution| create_coordinator(institution, confirmed_at: at(today - 5)) }
      # Registered two days ago, the coordinator confirmed the account yesterday
      create_coordinator(unverified, confirmed_at: at(yesterday))
      # A second coordinator confirmed later does not make the organizer new again
      create_coordinator(unverified, confirmed_at: at(today, 8))
      # Deleted together with the account unless the coordinator confirms it within 24 hours
      create_coordinator(unconfirmed, confirmed_at: nil)
      create(:institution, :deleted, organization:, created_at: at(today - 5))
      create(:institution, :draft, organization:, parent_id: verified.id, created_at: at(yesterday))
      create(:offer, organization:, institution: verified, status: "active")
    end

    it "counts each organizer definition separately" do
      expect(calculate(yesterday, current_states: true)).to include(
        organizers_total: 4, organizers_active: 2, organizers_with_active_offers: 1, organizers_new: 1
      )
      expect(calculate(today)).to include(organizers_new: 0)
      expect(calculate(today - 2)).to include(organizers_new: 0)
    end

    it "reports the same number of organizers with active offers as the home page tile query" do
      tile = Decidim::Volunteering::Institutions::OrganizersWithActiveOffers.new(organization).query.count

      expect(tile).to eq(1)
    end
  end

  describe "offers and events" do
    it "counts active offers for the given day" do
      create(:offer, organization:, status: "active", visibility_start_date: today, created_at: at(today))
      create(:offer, organization:, status: "published_verifying", visibility_start_date: today, created_at: at(today))

      expect(calculate(today, current_states: true)).to include(offers_active: 1, offers_new: 2)
      expect(Decidim::Volunteering::Offers::OrganizationActiveOffers.new(organization, today - 5).query.count).to eq(0)
      expect(Decidim::Volunteering::Offers::OrganizationActiveOffers.new(organization).query.count).to eq(1)
    end

    it "counts offer events by status and skips the ones of another organization" do
      offer = create(:offer, organization:, status: "active")
      foreign_offer = create(:offer, organization: create(:organization), status: "active")
      { "upcoming" => offer, "in_progress" => offer, "finished" => offer, "finished " => foreign_offer }.each do |status, event_offer|
        Decidim::Volunteering::Offers::OfferEvent.new(
          offer: event_offer, status: status.strip, title: { "pl" => "Event" }, start_date: today, end_date: today,
          sign_up_start_date: at(today), sign_up_end_date: at(today), created_at: at(today, 9)
        ).save!(validate: false)
      end

      expect(calculate(today, current_states: true)).to include(offer_events_active: 2, offer_events_finished: 1, offer_events_new: 3)
    end

    it "counts portal events by status" do
      create(:event, :active, organization:)
      create(:event, :archived, organization:)
      create(:event, :cancelled, organization:)

      expect(calculate(today, current_states: true)).to include(events_active: 1, events_archived: 1, events_new: 3)
    end
  end

  describe "published offers" do
    let!(:baseline) { snapshots.create!(day: today - 4, organizers_active: 5, offers_published_cumulative: 10) }
    let!(:already_counted) { create(:offer, organization:, status: "active", visibility_start_date: today - 10, last_activated_at: at(today - 1)) }
    let!(:published_earlier) { create(:offer, organization:, status: "active", visibility_start_date: today - 10, last_activated_at: at(today - 2)) }
    let!(:published_today) { create(:offer, organization:, status: "active", visibility_start_date: today - 10, last_activated_at: at(today, 9)) }

    before do
      # Revisions of an offer copy last_activated_at and must not be counted
      create(:offer, organization:, status: "revision", parent_offer: published_earlier, last_activated_at: at(today - 2))
      Decidim::RestApi::StatisticsPublishedOffer.create!(organization:, offer_id: already_counted.id)
      record
    end

    it "fills the days missing since the last snapshot and reads statuses only for the last one" do
      expect(snapshots.order(:day).pluck(:day, :offers_published_new, :offers_published_cumulative)).to eq(
        [[today - 4, nil, 10], [today - 3, 0, 10], [today - 2, 1, 11], [yesterday, 0, 11]]
      )
      expect(snapshots.order(:day).pluck(:offers_active)).to eq([nil, nil, nil, 3])
    end

    it "keeps the values reported before daily counting started" do
      expect(baseline.reload).to have_attributes(organizers_active: 5, users_total: nil)
    end

    it "adds the offers published today to the live snapshot without storing it" do
      live = described_class.live_snapshot(organization)

      expect(live).to be_new_record
      expect(live).to have_attributes(day: today, offers_published_new: 1, offers_published_cumulative: 12)
    end

    it "counts an offer once, however many times it is published again or even when it is deleted" do
      published_earlier.update_column(:last_activated_at, at(today, 10)) # rubocop:disable Rails/SkipsModelValidations
      already_counted.update_column(:last_activated_at, at(today, 10)) # rubocop:disable Rails/SkipsModelValidations
      travel_to(Time.utc(2026, 12, 11, 11))
      record
      published_today.delete

      expect(snapshots.find_by(day: today)).to have_attributes(offers_published_new: 1, offers_published_cumulative: 12)
      expect(described_class.live_snapshot(organization)).to have_attributes(offers_published_new: 0, offers_published_cumulative: 12)
    end

    it "never overwrites a frozen day" do
      snapshots.find_by(day: yesterday).update!(users_new: 99)
      snapshots.find_by(day: today - 3).destroy!
      record(from: today - 3)

      expect(snapshots.find_by(day: yesterday).users_new).to eq(99)
      expect(snapshots.find_by(day: today - 3)).to have_attributes(users_new: 0, offers_active: nil)
    end
  end

  describe "day boundaries" do
    # 2026-03-29 has 23 hours and 2026-10-25 has 25 hours in Warsaw
    [Date.new(2026, 3, 29), Date.new(2026, 10, 25)].each do |day|
      it "counts the whole local day #{day} across the time change" do
        create_account("vplat_volunteer", created_at: at(day - 1, 22), confirmed_at: at(day - 1, 23) + 59.minutes)
        create_account("vplat_volunteer", created_at: at(day - 1, 23), confirmed_at: at(day, 0))
        create_account("vplat_volunteer", created_at: at(day, 22), confirmed_at: at(day, 23) + 59.minutes)
        create_account("vplat_volunteer", created_at: at(day, 23), confirmed_at: at(day + 1, 0))

        expect(calculate(day)).to include(users_new: 2, users_total: 3)
      end
    end
  end

  describe "organizations" do
    let(:other_organization) { create(:organization, time_zone: "Europe/Warsaw") }

    before do
      create_account("vplat_volunteer", created_at: at(yesterday))
      create(:user, organization: other_organization, roles: ["vplat_volunteer"], created_at: at(yesterday), confirmed_at: at(yesterday))
      create(:user, organization: other_organization, roles: ["vplat_volunteer"], created_at: at(yesterday), confirmed_at: at(yesterday))
      create(:offer, organization: other_organization, status: "active", visibility_start_date: today - 10, last_activated_at: at(yesterday))
      # The job counts only organizations with seeded history
      [organization, other_organization].each { |org| Decidim::RestApi::StatisticsSnapshot.create!(organization: org, day: yesterday - 1) }
    end

    it "skips an organization whose history has not been seeded yet" do
      third_organization = create(:organization, time_zone: "Europe/Warsaw")

      Decidim::RestApi::Statistics::SnapshotJob.perform_now

      expect(Decidim::RestApi::StatisticsSnapshot.where(organization: third_organization)).to be_empty
    end

    it "freezes a separate snapshot for every organization" do
      Decidim::RestApi::Statistics::SnapshotJob.perform_now

      expect(snapshots.where(day: yesterday).pluck(:users_new, :offers_published_new, :offers_active)).to eq([[1, 0, 0]])
      expect(Decidim::RestApi::StatisticsSnapshot.where(organization: other_organization, day: yesterday).pluck(:users_new, :offers_published_new, :offers_active))
        .to eq([[2, 1, 1]])
    end

    it "does nothing when the job runs again on the same day" do
      2.times { Decidim::RestApi::Statistics::SnapshotJob.perform_now }

      expect(Decidim::RestApi::StatisticsSnapshot.count).to eq(4)
      expect(Decidim::RestApi::StatisticsPublishedOffer.count).to eq(1)
    end

    it "returns only the statistics of the organization of the request" do
      Decidim::RestApi::Statistics::SnapshotJob.perform_now

      expect(api_get("snapshots", from: yesterday.iso8601)["dane"].pluck("konta_nowe")).to eq([1, 0])
    end
  end

  describe "history seed task" do
    let(:ids_file) { Rails.root.join("tmp/statistics_seed_ids_spec.csv") }

    before do
      Rails.application.load_tasks unless Rake::Task.task_defined?("decidim_rest_api:statistics:seed")
      organization
      File.write(ids_file, "offer_id\n101\n102\n\n102\nnot-an-id\n")
    end

    after { FileUtils.rm_f(ids_file) }

    def seed
      Rake::Task["decidim_rest_api:statistics:seed"].reenable
      Rake::Task["decidim_rest_api:statistics:seed"].invoke
    end

    it "loads the reported values and the offers already counted, and can be repeated" do
      stub_const("ENV", ENV.to_h.merge("ORGANIZATION_ID" => organization.id.to_s, "IDS" => ids_file.to_s))

      expect { 2.times { seed } }.to output(/counted offers: 2/).to_stdout

      expect(snapshots.order(:day).pick(:day, :organizers_active, :offers_published_cumulative)).to eq([Date.new(2026, 3, 31), 81, 43])
      expect(snapshots.where(users_total: nil).count).to eq(snapshots.count)
      # The monthly increments of the reported file add up to the reported cumulative values
      cumulative = snapshots.order(:day).pluck(:offers_published_cumulative)
      expect(snapshots.order(:day).pluck(:offers_published_new)).to eq(cumulative.zip([0] + cumulative).map { |now, before| now - before })
      expect(Decidim::RestApi::StatisticsPublishedOffer.where(organization:).pluck(:offer_id, :published_on)).to contain_exactly([101, nil], [102, nil])
    end

    it "starts daily counting on the day after the last reported value" do
      stub_const("ENV", ENV.to_h.merge("ORGANIZATION_ID" => organization.id.to_s, "IDS" => ""))
      expect { seed }.to output.to_stdout
      last_reported = snapshots.maximum(:day)
      travel_to(at(last_reported + 3))
      create(:offer, organization:, status: "active", last_activated_at: at(last_reported + 1))
      record

      expect(snapshots.where(day: (last_reported + 1)..).order(:day).pluck(:day, :offers_published_cumulative)).to eq(
        [[last_reported + 1, snapshots.find_by(day: last_reported).offers_published_cumulative + 1],
         [last_reported + 2, snapshots.find_by(day: last_reported).offers_published_cumulative + 1]]
      )
    end
  end

  describe "history calculated afterwards" do
    let(:script) { Rails.root.join("scripts/statistics/history_backfill.sql").read }
    let(:timestamp_metrics) { %w(users_new volunteers_new coordinators_new organizers_new offers_new events_new offer_events_new) }

    def run_script(first_day, last_day)
      sql = script.sub("DATE '2026-03-01' AS first_day", "DATE '#{first_day}' AS first_day")
                  .sub("DATE '2026-11-30' AS last_day", "DATE '#{last_day}' AS last_day")
                  .sub("(SELECT min(id) FROM decidim_organizations)", organization.id.to_s)
      ActiveRecord::Base.connection.exec_query(sql).to_a
    end

    def import(rows, **)
      Decidim::RestApi::Statistics::HistoryImporter.new(organization).call(rows, **)
    end

    it "returns the same numbers as the calculator, also on the days with a time change" do
      [Date.new(2026, 3, 28), Date.new(2026, 3, 29), Date.new(2026, 10, 25), Date.new(2026, 10, 26)].each do |day|
        institution = create(:institution, organization:, created_at: at(day, 1))
        create_coordinator(institution, created_at: at(day, 1), confirmed_at: at(day, 2))
        create_account("vplat_volunteer", created_at: at(day, 0), confirmed_at: at(day, 0) + 20.minutes)
        create_account("vplat_volunteer", created_at: at(day, 22), confirmed_at: at(day, 23) + 50.minutes)
        create_account("vplat_volunteer", created_at: at(day - 20), confirmed_at: at(day, 5))
        create_account("vplat_volunteer", created_at: at(day - 20), deleted_at: at(day, 6))
        create_account("vplat_volunteer", created_at: at(day, 9), confirmed_at: nil)
        offer = create(:offer, organization:, institution:, status: "active", created_at: at(day, 23) + 59.minutes)
        create(:offer, organization:, institution:, status: "revision", parent_offer: offer, created_at: at(day, 12))
        create(:event, :active, organization:, created_at: at(day, 0))
        Decidim::Volunteering::Offers::OfferEvent.new(
          offer:, status: "upcoming", title: { "pl" => "Event" }, start_date: day, end_date: day,
          sign_up_start_date: at(day), sign_up_end_date: at(day), created_at: at(day, 7)
        ).save!(validate: false)
      end
      create(:user, organization: create(:organization), roles: ["vplat_volunteer"], created_at: at(Date.new(2026, 3, 29)), confirmed_at: at(Date.new(2026, 3, 29)))

      rows = run_script(Date.new(2026, 3, 27), Date.new(2026, 10, 27))

      expect(rows.size).to eq(215)
      # Three accounts on each of the four days, plus the two accounts deleted in October that were confirmed inside the period
      expect(rows.sum { |row| row["users_new"] }).to eq(14)
      rows.each do |row|
        expected = calculate(Date.iso8601(row["day"])).stringify_keys.slice(*timestamp_metrics)

        expect(row.slice(*timestamp_metrics)).to eq(expected), "#{row["day"]}: script #{row.except("day")}, calculator #{expected}"
      end
    end

    it "fills only empty values, so reported values and frozen days never change" do
      import([{ "day" => "2026-10-31", "organizers_active" => "154", "offers_published_cumulative" => "317" }], reported: true)
      frozen = snapshots.create!(day: Date.new(2026, 12, 1), users_new: 7, users_total: 100)
      calculated = [
        { "day" => "2026-10-30", "users_new" => 3, "users_total" => 40, "organizers_active" => 999 },
        { "day" => "2026-10-31", "users_new" => 4, "users_total" => 44, "organizers_active" => 999, "offers_published_cumulative" => 999 },
        { "day" => "2026-12-01", "users_new" => 999, "users_total" => 999 },
        { "day" => "2026-12-02", "users_new" => 999 }
      ]
      2.times { import(calculated, reported: false, last_day: Date.new(2026, 10, 31)) }
      import([{ "day" => "2026-10-31", "users_new" => 5 }], reported: false, last_day: Date.new(2026, 10, 31))

      expect(snapshots.order(:day).pluck(:day, :users_new, :users_total, :organizers_active, :offers_published_cumulative)).to eq(
        [[Date.new(2026, 10, 30), 3, 40, 999, nil], [Date.new(2026, 10, 31), 4, 44, 154, 317], [Date.new(2026, 12, 1), 7, 100, nil, nil]]
      )
      expect(frozen.reload.updated_at).to eq(frozen.created_at)
    end

    it "does not disturb the cumulative offers series or the start of daily counting" do
      import([{ "day" => (today - 5).iso8601, "organizers_active" => "154", "offers_published_cumulative" => "317" }], reported: true)
      import(((today - 9)..(today - 5)).map { |day| { "day" => day.iso8601, "users_new" => 1, "offers_new" => 2 } }, reported: false, last_day: today - 5)
      create(:offer, organization:, status: "active", last_activated_at: at(today - 2))
      record

      expect(snapshots.where(day: (today - 4)..).order(:day).pluck(:day, :offers_published_new, :offers_published_cumulative)).to eq(
        [[today - 4, 0, 317], [today - 3, 0, 317], [today - 2, 1, 318], [yesterday, 0, 318]]
      )
      expect(api_get("totals", from: (today - 9).iso8601, to: (today - 5).iso8601)["dane"]).to include("konta_nowe" => 5, "oferty_nowe" => 10, "oferty_opublikowane_nowe" => 0)
    end
  end

  describe "states exported from a dump before deployment" do
    let(:state_metrics) { Decidim::RestApi::Statistics::Calculator::CURRENT_STATE_METRICS.map(&:to_s) }

    before do
      Rails.application.load_tasks unless Rake::Task.task_defined?("decidim_rest_api:statistics:import_states")
      confirmed = create(:institution, :confirmed, :verified, organization:)
      fresh = create(:institution, organization:)
      unconfirmed = create(:institution, organization:)
      create(:institution, :deleted, organization:)
      create(:institution, :draft, organization:, parent_id: confirmed.id)
      create_coordinator(confirmed, confirmed_at: at(today - 5))
      create_coordinator(confirmed, confirmed_at: at(today - 5), deleted_at: at(today - 1))
      create_coordinator(fresh, confirmed_at: at(today - 1))
      create_coordinator(unconfirmed, confirmed_at: nil)
      create(:offer, organization:, institution: confirmed, status: "active", visibility_start_date: yesterday, visibility_end_date: yesterday)
      create(:offer, organization:, institution: confirmed, status: "active", visibility_start_date: today, visibility_end_date: today + 5)
      create(:offer, organization:, institution: fresh, status: "active", visibility_start_date: today - 5, visibility_end_date: today - 2)
      create(:offer, organization:, institution: unconfirmed, status: "published_verifying", visibility_start_date: today - 5, visibility_end_date: today + 5)
      offer = create(:offer, organization: create(:organization), status: "active", visibility_start_date: today - 5, visibility_end_date: today + 5)
      create(:event, :active, organization:)
      create(:event, :archived, organization:)
      create(:event, :cancelled, organization:)
      %w(upcoming in_progress finished).each do |status|
        [offer, Decidim::Volunteering::Offer.where(organization:).first].each do |event_offer|
          Decidim::Volunteering::Offers::OfferEvent.new(
            offer: event_offer, status:, title: { "pl" => "Event" }, start_date: today, end_date: today,
            sign_up_start_date: at(today), sign_up_end_date: at(today)
          ).save!(validate: false)
        end
      end
    end

    def export(day)
      ActiveRecord::Base.connection.execute("SET statistics.day = '#{day.iso8601}'")
      ActiveRecord::Base.connection.exec_query(Rails.root.join("scripts/statistics/status_states.sql").read).to_a.sole
    end

    def import_states(rows)
      file = Rails.root.join("tmp/statistics_states_spec.csv")
      File.write(file, (["day;#{state_metrics.join(";")}"] + rows.map { |row| row.values_at("day", *state_metrics).join(";") }).join("\n"))
      stub_const("ENV", ENV.to_h.merge("ORGANIZATION_ID" => organization.id.to_s, "FILE" => file.to_s))
      Rake::Task["decidim_rest_api:statistics:import_states"].reenable
      Rake::Task["decidim_rest_api:statistics:import_states"].invoke
    ensure
      FileUtils.rm_f(file)
    end

    it "returns the same states as the calculator" do
      [yesterday, today].each do |day|
        expected = calculate(day, current_states: true).stringify_keys.slice(*state_metrics)

        expect(export(day).except("day")).to eq(expected)
      end
      expect(export(yesterday)).to include("coordinators_total" => 2, "organizers_total" => 2, "offers_active" => 1, "events_active" => 1)
    end

    it "fills only the empty states of days the snapshot task has already created" do
      row = export(today - 3)

      expect { import_states([row]) }.to raise_error(SystemExit).and output(/Run decidim_rest_api:statistics:snapshot first/).to_stderr
      expect(snapshots).to be_empty

      record(from: today - 3)
      snapshots.find_by(day: yesterday).update!(events_active: 42)
      import_states([row, export(yesterday)])

      expect(snapshots.find_by(day: today - 3)).to have_attributes(row.except("day").symbolize_keys)
      expect(snapshots.find_by(day: today - 2).offers_active).to be_nil
      expect(snapshots.find_by(day: yesterday).events_active).to eq(42)
    end
  end

  describe "GET /statistics" do
    before do
      create_account("vplat_volunteer", created_at: at(yesterday))
      create_account("vplat_volunteer", created_at: at(today, 9))
      record
    end

    it "requires an API key" do
      get "/rest-api/v1/statistics/snapshots", params: { from: yesterday.iso8601 }

      expect(response).to have_http_status(:unauthorized)
    end

    it "rejects a missing, malformed or reversed date range" do
      [{}, { from: "2026-02-30" }, { from: "10.12.2026" }, { from: today.iso8601, to: yesterday.iso8601 }].each do |params|
        api_get("snapshots", params)

        expect(response).to have_http_status(:unprocessable_content), "expected 422 for #{params}"
      end
    end

    it "returns frozen days followed by the provisional current day" do
      data = api_get("snapshots", from: (today - 30).iso8601)["dane"]

      expect(data.pluck("data", "wstepne", "konta_nowe", "konta_lacznie")).to eq(
        [[yesterday.iso8601, false, 1, 1], [today.iso8601, true, 1, 2]]
      )
      expect(data.first.keys).to match_array(%w(data wstepne) + Decidim::RestApi::V1::StatisticsSnapshotSerializer::NAMES.values)
    end

    it "sums the increments up to the current day when no end date is given" do
      expect(api_get("totals", from: yesterday.iso8601)["dane"]).to include(
        "od" => yesterday.iso8601, "do" => today.iso8601, "wstepne" => true, "konta_nowe" => 2, "wolontariusze_nowi" => 2
      )
    end

    it "sums only frozen days when the range ends before the current day" do
      expect(api_get("totals", from: (today - 30).iso8601, to: yesterday.iso8601)["dane"]).to include("wstepne" => false, "konta_nowe" => 1)
    end

    it "returns an empty list for a range in the future and no provisional row for a past range" do
      expect(api_get("snapshots", from: (today + 1).iso8601, to: (today + 5).iso8601)["dane"]).to eq([])
      expect(api_get("snapshots", from: yesterday.iso8601, to: yesterday.iso8601)["dane"].pluck("wstepne")).to eq([false])
      expect(api_get("totals", from: (today + 1).iso8601, to: (today + 5).iso8601)["dane"]).to include("wstepne" => false, "konta_nowe" => 0)
    end

    it "rejects a deactivated API key" do
      headers = { "Authorization" => "Bearer #{token}" }
      Decidim::RestApi::ApiKey.update_all(active: false) # rubocop:disable Rails/SkipsModelValidations
      get("/rest-api/v1/statistics/totals", params: { from: yesterday.iso8601 }, headers:)

      expect(response).to have_http_status(:unauthorized)
    end

    it "returns only aggregated numbers" do
      values = api_get("snapshots", from: yesterday.iso8601)["dane"].flat_map { |row| row.except("data", "wstepne").values }

      expect(values).to all(be_nil.or(be_an(Integer)))
    end
  end
end
