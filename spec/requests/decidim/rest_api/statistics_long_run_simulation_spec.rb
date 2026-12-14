# frozen_string_literal: true

require "rails_helper"
require "decidim/core/test/factories"
require "decidim/volunteering/institutions/test/factories"
require "decidim/volunteering/offers/test/factories"
require "decidim/volunteering/events/test/factories"

# Long run simulation: four months of portal activity, day by day, as if the statistics had been running
# for a long time. Every action is also written to an independent ledger (plain counters and sets, no SQL),
# and the frozen snapshots are compared with that ledger. The random generator has a fixed seed, so the run
# is repeatable. The record changes mirror what the application commands do (see the comments).
#
# The scenario is one long script with shared state by design, so the size and complexity cops are off here.
# rubocop:disable Metrics, RSpec/InstanceVariable, RSpec/ExampleLength, Rails/SkipsModelValidations
RSpec.describe Decidim::RestApi::Statistics, "long run simulation" do # rubocop:disable RSpec/DescribeMethod
  include ActiveSupport::Testing::TimeHelpers

  ZONE = "Europe/Warsaw"
  FIRST_DAY = Date.new(2026, 12, 1)
  # Crosses the end of the month and of the year, and the time change on 2027-03-28
  LAST_DAY = Date.new(2027, 4, 5)
  # Days on which the nightly job does not run: a four day outage, single misses and the time change day
  MISSED_RUNS = [
    *(Date.new(2026, 12, 24)..Date.new(2026, 12, 27)), Date.new(2027, 1, 1), Date.new(2027, 1, 2),
    Date.new(2027, 2, 14), Date.new(2027, 3, 28), Date.new(2027, 3, 29)
  ].freeze
  BASELINE = { day: Date.new(2026, 11, 30), organizers_active: 160, offers_published_cumulative: 330 }.freeze

  let(:organization) { create(:organization, time_zone: ZONE) }
  let(:token) { Decidim::RestApi::ApiKey.generate_for!(issued_to: "Simulation").last }
  # Another seed plays a different four months: STATISTICS_SIMULATION_SEED=7 rspec <this file>
  let(:rng) { Random.new(Integer(ENV.fetch("STATISTICS_SIMULATION_SEED", 2804))) }
  let(:snapshots) { Decidim::RestApi::StatisticsSnapshot.where(organization:) }
  let(:register) { Decidim::RestApi::StatisticsPublishedOffer.where(organization:) }

  # ---- independent ledger -------------------------------------------------------------------------------
  let(:accounts) { {} } # id => { role:, confirmed:, deleted:, institution: }
  let(:organizers) { {} } # id => { status:, verified:, deleted: }
  let(:offers) { {} } # id => { status:, institution:, from:, to: }
  let(:events) { {} } # id => status
  let(:counted_offers) { Set.new }
  let(:increments) { Hash.new { |hash, day| hash[day] = Hash.new(0) } }
  let(:expected_states) { {} } # day => states at the end of the day
  let(:on_time) { {} } # day => the job froze it on the following night
  let(:event_days) { {} } # id => day of creation

  # Factories geocode addresses and hash passwords, so the simulation builds one record of each kind
  # with a factory and then inserts copies of it.
  let(:user_template) { create(:user, organization:, confirmed_at: nil) }
  let(:offer_template) { create(:offer, organization:, status: "draft") }
  let(:event_template) { create(:event, :active, organization:) }

  before { host! organization.host }

  def at(day, hour, minute = 0)
    Time.find_zone(ZONE).local(day.year, day.month, day.day, hour, minute)
  end

  def insert_copy(template, **attributes)
    columns = template.class.column_names - ["id"]
    template.class.insert!(template.attributes.slice(*columns).merge(attributes.stringify_keys), returning: %w(id)).rows.first.first
  end

  # A record deleted for good before the nightly job freezes its day is not counted, see "known limits"
  def forget_unfrozen(day, metric)
    increments[day][metric] -= 1 if day > @last_frozen_day
  end

  def chance(probability)
    rng.rand < probability
  end

  def pick(collection)
    collection.to_a[rng.rand(collection.size)] if collection.any?
  end

  # ---- actions: each changes the records like the application does and notes it in the ledger ------------

  # UserCreator#create_user: one role from the registration form, not confirmed yet
  def register_account(role, institution_id: nil)
    number = accounts.size + rng.rand(1_000_000_000)
    id = insert_copy(user_template, roles: [role], email: "simulation-#{number}@example.org", nickname: "simulation#{number}",
                                    confirmation_token: nil, created_at: Time.current, updated_at: Time.current)
    Decidim::Volunteering::Accounts::UserAdditionalData.create!(decidim_user_id: id, organization:, volunteering_institution_id: institution_id)
    accounts[id] = { role:, confirmed: false, deleted: false, institution: institution_id, created: Time.current }
    id
  end

  # CreateOrganizerUser: the organizer is created in status "new" together with the first coordinator
  def register_organizer
    institution = create(:institution, organization:, created_at: Time.current)
    organizers[institution.id] = { status: "new", verified: false }
    register_account("vplat_organizer", institution_id: institution.id)
  end

  def confirm_account(id, day)
    Decidim::User.where(id:).update_all(confirmed_at: Time.current)
    account = accounts[id]
    account[:confirmed] = true
    account[:confirmed_on] = day
    increments[day][:users_new] += 1
    increments[day][:volunteers_new] += 1 if account[:role] == "vplat_volunteer"
    return unless account[:role] == "vplat_organizer"

    increments[day][:coordinators_new] += 1
    # An organizer is new once, when its first coordinator confirms the account
    organizer = organizers[account[:institution]]
    increments[day][:organizers_new] += 1 unless organizer[:counted]
    organizer[:counted] = true
  end

  # UnconfirmedUsersCleanupJob: accounts not confirmed within 24 hours are deleted for good,
  # together with an organizer that is still "new" and has no other coordinator and no offers
  def clean_up_unconfirmed
    accounts.select { |_, data| !data[:confirmed] && data[:created] < 24.hours.ago }.each do |id, data|
      Decidim::Volunteering::Accounts::UserAdditionalData.where(decidim_user_id: id).delete_all
      Decidim::User.where(id:).delete_all
      accounts.delete(id)
      institution_id = data[:institution]
      next unless institution_id && organizers[institution_id][:status] == "new" && accounts.none? { |_, other| other[:institution] == institution_id }

      Decidim::Volunteering::Institutions::Institution.where(id: institution_id).delete_all
      organizers.delete(institution_id)
    end
  end

  # DestroyAccount: soft delete, only the volunteer role is kept, the link to the organizer is removed
  def delete_account(id)
    user = Decidim::User.find(id)
    user.update_columns(deleted_at: Time.current, roles: user.roles & ["vplat_volunteer"])
    unlink_coordinator(id)
    accounts[id][:deleted] = true
  end

  # RemoveCoordinator: the role and the link are removed, the account stays. The organizer without any
  # coordinator is deleted (DeleteInstitution): status "deleted", its offers are archived or destroyed.
  def remove_coordinator(id)
    institution_id = accounts[id][:institution]
    Decidim::User.where(id:).update_all(roles: [])
    unlink_coordinator(id)
    accounts[id][:role] = nil
    return if accounts.any? { |_, data| data[:institution] == institution_id && !data[:deleted] }

    Decidim::Volunteering::Institutions::Institution.where(id: institution_id).update_all(status: "deleted", deleted_at: Time.current)
    organizers[institution_id][:status] = "deleted"
    offers.select { |_, data| data[:institution] == institution_id }.each do |offer_id, data|
      if %w(draft revision).include?(data[:status])
        destroy_offer(offer_id)
      elsif data[:status] != "deleted"
        set_offer_status(offer_id, "archived")
      end
    end
  end

  def unlink_coordinator(id)
    Decidim::Volunteering::Accounts::UserAdditionalData.where(decidim_user_id: id).update_all(volunteering_institution_id: nil)
    accounts[id][:institution] = nil
  end

  # Devise overwrites confirmed_at when a changed e-mail address is confirmed
  def reconfirm_changed_email(id)
    Decidim::User.where(id:).update_all(confirmed_at: Time.current)
  end

  def set_organizer_status(id, status, verified: nil)
    attributes = { status: }
    attributes[:verified_at] = Time.current if verified
    Decidim::Volunteering::Institutions::Institution.where(id:).update_all(attributes)
    organizers[id][:status] = status
    organizers[id][:verified] = true if verified
  end

  # Institution#create_draft_version: a working copy with parent_id, never counted
  def edit_organizer(id)
    create(:institution, :draft, organization:, parent_id: id, created_at: Time.current)
    set_organizer_status(id, "requires_validation")
  end

  def create_offer(institution_id, day)
    id = insert_copy(offer_template, decidim_volunteering_institution_id: institution_id, created_at: Time.current, updated_at: Time.current)
    offers[id] = { status: "draft", institution: institution_id, created: day }
    increments[day][:offers_new] += 1
    id
  end

  def set_offer_status(id, status, **attributes)
    Decidim::Volunteering::Offer.where(id:).update_all(status:, **attributes)
    offers[id][:status] = status
  end

  # ApproveOffer#update_offer_status!: active and last_activated_at on every approval
  def approve_offer(id, day, visible_days: rng.rand(3..40))
    last_day = day + visible_days
    set_offer_status(id, "active", last_activated_at: Time.current, visibility_start_date: at(day, 0), visibility_end_date: at(last_day, 23, 59))
    offers[id].merge!(from: day, to: last_day)
    Decidim::Volunteering::Offer.where(decidim_volunteering_offer_parent_id: id).delete_all
    offers[id][:published_on] ||= day
    increments[day][:offers_published_new] += 1 if counted_offers.add?(id)
  end

  # UpdateOffer: the edited offer waits for verification, a revision copies all attributes of the main offer
  def edit_published_offer(id)
    insert_copy(Decidim::Volunteering::Offer.find(id), decidim_volunteering_offer_parent_id: id, status: "revision", created_at: Time.current)
    set_offer_status(id, "published_verifying")
  end

  # OffersExpiredStatusUpdateJob
  def expire_offers
    offers.select { |_, data| data[:status] == "active" && at(data[:to], 23, 59) <= Time.current }.each_key { |id| set_offer_status(id, "expired") }
  end

  # DestroyOffer / DestroyDraftOffer: the record is gone for good
  def destroy_offer(id)
    Decidim::Volunteering::Offer.where(decidim_volunteering_offer_parent_id: id).delete_all
    Decidim::Volunteering::Offer.where(id:).delete_all
    forget_unfrozen(offers.delete(id)[:created], :offers_new)
  end

  def create_event(day)
    id = insert_copy(event_template, created_at: Time.current, updated_at: Time.current)
    events[id] = "active"
    event_days[id] = day
    increments[day][:events_new] += 1
  end

  def set_event_status(id, status)
    Decidim::Volunteering::Event.where(id:).update_all(event_status: status)
    events[id] = status
  end

  def destroy_event(id)
    Decidim::Volunteering::Event.where(id:).delete_all
    events.delete(id)
    forget_unfrozen(event_days.delete(id), :events_new)
  end

  # ---- the state the ledger expects at the end of a day ---------------------------------------------------

  def confirmed_coordinators_of(institution_id)
    accounts.count { |_, data| data[:institution] == institution_id && data[:confirmed] }
  end

  def ledger_states(day)
    existing = accounts.values.select { |data| data[:confirmed] && !data[:deleted] }
    active_offers = offers.values.select { |data| data[:status] == "active" }
    listed = organizers.reject { |_, data| data[:status] == "deleted" }
    {
      users_total: existing.size,
      volunteers_total: existing.count { |data| data[:role] == "vplat_volunteer" },
      coordinators_total: existing.count { |data| data[:role] == "vplat_organizer" },
      organizers_total: listed.count { |id, data| data[:status] != "new" || confirmed_coordinators_of(id).positive? },
      organizers_active: listed.count { |id, data| data[:verified] && confirmed_coordinators_of(id).positive? },
      organizers_with_active_offers: listed.count { |id, data| data[:status] != "new" && active_offers.any? { |offer| offer[:institution] == id } },
      offers_active: active_offers.count { |data| data[:from] <= day && data[:to] >= day },
      events_active: events.values.count("active"),
      events_archived: events.values.count("archived")
    }
  end

  # ---- one simulated day -----------------------------------------------------------------------------------

  def run_nightly_job(day)
    travel_to(at(day, 0, 5))
    expected_states[day - 1] = ledger_states(day - 1)
    on_time[day - 1] = MISSED_RUNS.exclude?(day)
    return unless on_time[day - 1]

    @last_frozen_day = day - 1
    # The job is also started twice now and then, the second run must change nothing
    (day.day % 7).zero? ? 2.times { Decidim::RestApi::Statistics::SnapshotJob.perform_now } : Decidim::RestApi::Statistics::SnapshotJob.perform_now
  end

  def simulate_accounts(day, pending_confirmations)
    travel_to(at(day, 1))
    pending_confirmations.delete(day)&.each { |id| confirm_account(id, day) if accounts.has_key?(id) }
    travel_to(at(day, 2))
    clean_up_unconfirmed

    rng.rand(0..3).times do
      travel_to(at(day, rng.rand(3..20), rng.rand(60)))
      id = chance(0.25) ? register_organizer : register_account("vplat_volunteer")
      case rng.rand
      when 0...0.6
        travel(rng.rand(1..120).minutes)
        confirm_account(id, day)
      when 0.6...0.8
        (pending_confirmations[day + 1] ||= []) << id
      end
    end

    travel_to(at(day, 21))
    # A second coordinator joins an existing organizer (AddNewOrganizerToInstitution)
    if chance(0.12) && (institution_id = pick(organizers.reject { |_, data| data[:status] == "deleted" }.keys))
      confirm_account(register_account("vplat_organizer", institution_id:), day)
    end
    existing = accounts.select { |_, data| data[:confirmed] && !data[:deleted] }
    # A coordinator who leaves before the day of the confirmation is frozen is not counted as a new one,
    # and a changed e-mail address confirmed within two days of the registration counts the account twice:
    # both are in the "known limits" examples, so here they only happen once the day is frozen.
    settled = existing.select { |_, data| data[:role] != "vplat_organizer" || data[:confirmed_on] <= @last_frozen_day }
    delete_account(pick(settled.keys)) if chance(0.25) && settled.size > 6
    coordinators = settled.select { |_, data| data[:role] == "vplat_organizer" && data[:institution] }
    remove_coordinator(pick(coordinators.keys)) if chance(0.08) && coordinators.size > 3
    long_standing = existing.select { |_, data| data[:created] < 3.days.ago && !data[:deleted] }
    reconfirm_changed_email(pick(long_standing.keys)) if chance(0.2) && on_time[day - 1] && long_standing.any?
  end

  def simulate_organizers(day)
    travel_to(at(day, 21, 30))
    waiting = organizers.select { |id, data| data[:status] == "new" && confirmed_coordinators_of(id).positive? }
    set_organizer_status(pick(waiting.keys), "confirmed", verified: true) if chance(0.6) && waiting.any?
    confirmed = organizers.select { |_, data| data[:status] == "confirmed" }
    edit_organizer(pick(confirmed.keys)) if chance(0.1) && confirmed.any?
    in_review = organizers.select { |_, data| data[:status] == "requires_validation" }
    set_organizer_status(pick(in_review.keys), "confirmed") if chance(0.5) && in_review.any?
    cyclic = organizers.select { |_, data| data[:status] == "confirmed" }
    set_organizer_status(pick(cyclic.keys), "requires_cyclic_validation") if (day.day == 15) && cyclic.any?
  end

  def simulate_offers(day)
    travel_to(at(day, 0, 30))
    expire_offers
    # After a missed run an offer approved again before the catch-up is dated on the later approval, see
    # "known limits". Here an offer is approved again on a later day only once its first day is frozen.
    with_status = ->(*statuses) { offers.select { |_, data| statuses.include?(data[:status]) }.keys }
    approvable = lambda do |*statuses|
      with_status.call(*statuses).select { |id| (first = offers[id][:published_on]).nil? || first == day || first <= @last_frozen_day }
    end
    verified = organizers.select { |_, data| %w(confirmed requires_validation requires_cyclic_validation).include?(data[:status]) }.keys

    travel_to(at(day, 9))
    rng.rand(0..2).times { create_offer(pick(verified), day) } if verified.any?
    travel_to(at(day, 10))
    rng.rand(0..2).times { (id = pick(approvable.call("draft", "verifying"))) && approve_offer(id, day) }
    # Several changes of one offer on the same day: published, edited, approved again
    if chance(0.3) && (id = pick(approvable.call("active")))
      travel_to(at(day, 11))
      edit_published_offer(id)
      travel_to(at(day, 12))
      approve_offer(id, day)
      travel_to(at(day, 13))
      edit_published_offer(id)
      approve_offer(id, day) if chance(0.5)
    end
    travel_to(at(day, 14))
    (id = pick(approvable.call("published_verifying"))) && chance(0.5) && approve_offer(id, day)
    # An expired offer is sent for verification again and published weeks or months after the first time
    (id = pick(with_status.call("expired"))) && chance(0.4) && set_offer_status(id, "verifying")
    (id = pick(with_status.call("active", "expired"))) && chance(0.15) && set_offer_status(id, "archived")
    (id = pick(with_status.call("active", "expired", "archived"))) && chance(0.1) && set_offer_status(id, "deleted")
    # Published in the morning and withdrawn the same evening
    if chance(0.1) && (id = pick(with_status.call("draft")))
      approve_offer(id, day)
      travel_to(at(day, 22))
      set_offer_status(id, "archived")
    end
    travel_to(at(day, 23))
    (id = pick(with_status.call("draft"))) && chance(0.2) && destroy_offer(id)
    # An administrator removes an offer for good after it was counted
    registered = with_status.call("deleted", "archived") & register.pluck(:offer_id)
    destroy_offer(pick(registered)) if chance(0.3) && registered.any?
  end

  def simulate_events(day)
    travel_to(at(day, 15))
    rng.rand(0..1).times { create_event(day) }
    active = events.select { |_, status| status == "active" }.keys
    set_event_status(pick(active), "archived") if chance(0.3) && active.any?
    set_event_status(pick(active & events.select { |_, status| status == "active" }.keys), "cancelled") if chance(0.1) && active.size > 1
    # UpdateEvent sets an edited event back to active
    archived = events.select { |_, status| status == "archived" }.keys
    set_event_status(pick(archived), "active") if chance(0.1) && archived.any?
    destroy_event(pick(events.keys)) if chance(0.08) && events.any?
  end

  # Data that exists before daily counting starts, including the values and the offers reported earlier
  def prepare_history
    travel_to(at(BASELINE[:day], 12))
    @last_frozen_day = BASELINE[:day]
    [user_template, offer_template, event_template].each(&:destroy!)
    snapshots.create!(**BASELINE)
    3.times { confirm_account(register_account("vplat_volunteer"), BASELINE[:day]) }
    2.times do
      confirm_account(register_organizer, BASELINE[:day])
      set_organizer_status(organizers.keys.last, "confirmed", verified: true)
    end
    4.times { approve_offer(create_offer(organizers.keys.first, BASELINE[:day]), BASELINE[:day], visible_days: 20) }
    # Published before, but being verified again on the day the earlier report was made: not on the list,
    # so it is counted when it is approved the next time
    not_reported = offers.keys.last
    edit_published_offer(not_reported)
    counted_offers.delete(not_reported)
    counted_offers.each { |offer_id| register.create!(offer_id:) }
    increments.clear
  end

  def simulate
    prepare_history
    pending_confirmations = {}
    (FIRST_DAY..LAST_DAY).each do |day|
      run_nightly_job(day) unless day == FIRST_DAY && (on_time[BASELINE[:day]] = true)
      simulate_offers(day)
      simulate_accounts(day, pending_confirmations)
      simulate_organizers(day)
      simulate_events(day)
    end
    run_nightly_job(LAST_DAY + 1)
  end

  def api_get(path, params)
    get "/rest-api/v1/statistics/#{path}", params:, headers: { "Authorization" => "Bearer #{token}" }
    response.parsed_body["dane"]
  end

  def name_of(metric)
    Decidim::RestApi::V1::StatisticsSnapshotSerializer::NAMES.fetch(metric.to_s)
  end

  def increment_metrics
    Decidim::RestApi::StatisticsSnapshot::INCREMENT_METRICS.map(&:to_sym) - [:offer_events_new]
  end

  def ledger_sum(metric, range)
    range.sum { |day| increments[day][metric] }
  end

  it "keeps the frozen snapshots equal to the independent ledger for every day" do
    simulate
    days = (FIRST_DAY..LAST_DAY).to_a
    rows = snapshots.where(day: FIRST_DAY..).order(:day).index_by(&:day)
    always_known = [:users_total, :volunteers_total]
    status_based = [:coordinators_total, :organizers_total, :organizers_with_active_offers, :offers_active, :events_active, :events_archived]

    expect(rows.keys).to eq(days), "one row for every day, also for the days the job missed"
    expect(on_time.values.count(false)).to eq(MISSED_RUNS.size)
    expect(counted_offers.size).to be > 60
    expect(accounts.size).to be > 100

    mismatches = []
    cumulative = BASELINE[:offers_published_cumulative]
    days.each do |day|
      row = rows[day]
      increment_metrics.each do |metric|
        mismatches << "#{day} #{metric}: snapshot #{row[metric]}, ledger #{increments[day][metric]}" if row[metric] != increments[day][metric]
      end
      cumulative += increments[day][:offers_published_new]
      mismatches << "#{day} offers_published_cumulative: snapshot #{row.offers_published_cumulative}, ledger #{cumulative}" if row.offers_published_cumulative != cumulative
      always_known.each do |metric|
        mismatches << "#{day} #{metric}: snapshot #{row[metric]}, ledger #{expected_states[day][metric]}" if row[metric] != expected_states[day][metric]
      end
      (status_based + [:organizers_active]).each do |metric|
        # A day frozen late has no status based values, and its organizers_active is read at the catch-up
        expected = expected_states[day][metric] if on_time[day]
        expected = row[metric] if !on_time[day] && metric == :organizers_active
        mismatches << "#{day} #{metric}: snapshot #{row[metric].inspect}, ledger #{expected.inspect}" if row[metric] != expected
      end
    end
    expect(mismatches).to eq([])

    # The values reported before daily counting started are untouched
    expect(snapshots.find_by(day: BASELINE[:day])).to have_attributes(organizers_active: 160, offers_published_cumulative: 330, users_total: nil)
    expect(snapshots.where(day: ...BASELINE[:day])).to be_empty

    # An offer is in the register once, revisions never, and deleted offers stay counted
    expect(register.group(:offer_id).having("count(*) > 1").count).to be_empty
    expect(register.pluck(:offer_id)).to match_array(counted_offers.to_a)
    expect(Decidim::Volunteering::Offer.where(id: register.select(:offer_id)).where.not(decidim_volunteering_offer_parent_id: nil)).to be_empty
    expect((register.pluck(:offer_id) - Decidim::Volunteering::Offer.pluck(:id)).size).to be > 3
    expect(rows.values.map(&:offers_published_cumulative).each_cons(2).all? { |earlier, later| later >= earlier }).to be(true)

    # Totals over the API for months, a range across the new year, a single day and the whole period
    travel_to(at(LAST_DAY + 1, 12))
    ranges = {
      "December" => Date.new(2026, 12, 1)..Date.new(2026, 12, 31),
      "January" => Date.new(2027, 1, 1)..Date.new(2027, 1, 31),
      "February" => Date.new(2027, 2, 1)..Date.new(2027, 2, 28),
      "new year" => Date.new(2026, 12, 28)..Date.new(2027, 1, 4),
      "outage" => Date.new(2026, 12, 23)..Date.new(2026, 12, 28),
      "time change" => Date.new(2027, 3, 27)..Date.new(2027, 3, 30),
      "one day" => Date.new(2027, 2, 14)..Date.new(2027, 2, 14),
      "whole period" => FIRST_DAY..LAST_DAY
    }
    ranges.each do |name, range|
      totals = api_get("totals", from: range.first.iso8601, to: range.last.iso8601)
      increment_metrics.each do |metric|
        expect(totals[name_of(metric)]).to eq(ledger_sum(metric, range)), "#{name} #{metric}: API #{totals[name_of(metric)]}, ledger #{ledger_sum(metric, range)}"
      end
      expect(totals["wstepne"]).to be(false)
    end

    # The net change of a total equals the confirmed accounts minus the deleted ones
    listing = api_get("snapshots", from: BASELINE[:day].iso8601)
    expect(listing.pluck("data")).to eq([BASELINE[:day], *days, LAST_DAY + 1].map(&:iso8601))
    expect(listing.last).to include("wstepne" => true, "konta_lacznie" => ledger_states(LAST_DAY + 1)[:users_total])
    expect(listing.last["oferty_opublikowane_narastajaco"]).to eq(cumulative)

    # Deleting records afterwards and running the job again does not change any frozen day
    frozen = snapshots.order(:day).map { |row| row.attributes.except("updated_at") }
    Decidim::Volunteering::Offer.where(organization:).delete_all
    Decidim::Volunteering::Event.where(organization:).delete_all
    Decidim::User.where(organization:).update_all(deleted_at: Time.current)
    Decidim::RestApi::Statistics::SnapshotJob.perform_now
    Decidim::RestApi::Statistics::SnapshotRecorder.new(organization).call(from: FIRST_DAY)
    expect(snapshots.order(:day).map { |row| row.attributes.except("updated_at") }).to eq(frozen)
    expect(api_get("totals", from: FIRST_DAY.iso8601, to: LAST_DAY.iso8601)["oferty_opublikowane_nowe"]).to eq(ledger_sum(:offers_published_new, FIRST_DAY..LAST_DAY))
  end

  describe "known limits" do
    let(:today) { Date.new(2026, 12, 10) }

    before { travel_to(at(today, 12)) }

    it "loses an offer that is published and deleted for good before the nightly job" do
      offer = create(:offer, organization:, status: "active", last_activated_at: at(today, 9))
      offer.delete
      snapshots.create!(day: today - 1)
      travel_to(at(today + 1, 0, 5))
      Decidim::RestApi::Statistics::SnapshotJob.perform_now

      expect(snapshots.find_by(day: today).offers_published_new).to eq(0)
    end

    it "undercounts a day frozen late when an account confirms a changed e-mail address in the meantime" do
      user = create(:user, organization:, roles: ["vplat_volunteer"], created_at: at(today - 30, 12), confirmed_at: at(today - 30, 13))
      snapshots.create!(day: today - 3)
      travel_to(at(today, 13))
      user.update_column(:confirmed_at, Time.current)
      travel_to(at(today + 1, 0, 5))
      Decidim::RestApi::Statistics::SnapshotJob.perform_now

      expect(snapshots.order(:day).pluck(:day, :users_total)).to eq([[today - 3, nil], [today - 2, 0], [today - 1, 0], [today, 1]])
    end

    it "dates an offer on its later approval when it is approved again before a missed day is caught up" do
      snapshots.create!(day: today - 3)
      offer = create(:offer, organization:, status: "active", last_activated_at: at(today - 2, 9))
      offer.update_column(:last_activated_at, at(today, 9))
      travel_to(at(today + 1, 0, 5))
      Decidim::RestApi::Statistics::SnapshotJob.perform_now

      expect(snapshots.where(day: (today - 2)..).order(:day).pluck(:offers_published_new)).to eq([0, 0, 1])
      expect(snapshots.order(:day).last.offers_published_cumulative).to eq(1)
    end

    it "counts an account twice when a changed e-mail address is confirmed within two days of the registration" do
      user = create(:user, organization:, roles: ["vplat_volunteer"], created_at: at(today - 1, 12), confirmed_at: at(today - 1, 13))
      first_day = Decidim::RestApi::Statistics::Calculator.new(organization, today - 1).call[:users_new]
      user.update_column(:confirmed_at, at(today, 9))

      expect([first_day, Decidim::RestApi::Statistics::Calculator.new(organization, today).call[:users_new]]).to eq([1, 1])
    end

    it "does not count a coordinator and the organizer when the coordinator leaves on the day of the confirmation" do
      institution = create(:institution, organization:, created_at: at(today, 8))
      user = create(:user, organization:, roles: ["vplat_organizer"], created_at: at(today, 8), confirmed_at: at(today, 9))
      data = Decidim::Volunteering::Accounts::UserAdditionalData.create!(user:, organization:, institution:)
      before_leaving = Decidim::RestApi::Statistics::Calculator.new(organization, today).call.slice(:users_new, :coordinators_new, :organizers_new)
      user.update_column(:roles, [])
      data.update_column(:volunteering_institution_id, nil)
      after_leaving = Decidim::RestApi::Statistics::Calculator.new(organization, today).call.slice(:users_new, :coordinators_new, :organizers_new)

      expect(before_leaving).to eq(users_new: 1, coordinators_new: 1, organizers_new: 1)
      expect(after_leaving).to eq(users_new: 1, coordinators_new: 0, organizers_new: 0)
    end
  end
end
# rubocop:enable Metrics, RSpec/InstanceVariable, RSpec/ExampleLength, Rails/SkipsModelValidations
