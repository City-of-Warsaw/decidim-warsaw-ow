# Decidim::RestApi

REST API module for Decidim.

## Usage

RestApi will be available as a Component for a Participatory
Space.

## Installation

Add this line to your application's Gemfile:

```ruby
gem "decidim-rest_api"
```

And then execute:

```bash
bundle
```

## Contributing

Contributions are welcome !

We expect the contributions to follow the [Decidim's contribution guide](https://github.com/decidim/decidim/blob/develop/CONTRIBUTING.adoc).

## Security

Security is very important to us. If you have any issue regarding security, please disclose the information responsibly by sending an email to __kontakt [at] eversis [dot] com__ and not by creating a GitHub issue.

## License

This engine is distributed under the GNU AFFERO GENERAL PUBLIC LICENSE.

## Statistics API

Aggregated numbers for reporting tools such as Power BI. No single records and no personal data are returned.
Both endpoints require the same API key as the rest of the API.

- `GET /rest-api/v1/statistics/snapshots?from=YYYY-MM-DD&to=YYYY-MM-DD` returns one row per day.
- `GET /rest-api/v1/statistics/totals?from=YYYY-MM-DD&to=YYYY-MM-DD` returns the sums of the daily increments.

`from` is required. `to` defaults to the current day.

Response field names are in Polish, like the labels in the admin panel (`dane`, `data`, `wstepne`, `konta_nowe`...),
see `StatisticsSnapshotSerializer::NAMES`. Query parameters stay in English.

Translated fields of offers, events and organizers (`tytul`, `opis`, category `nazwa`) are plain text in the
language of the `locale` parameter (`pl` by default, or `en`). An empty translation falls back to Polish.

### How the numbers are produced

- Finished days are read from `decidim_rest_api_statistics_snapshots`. They are frozen and never recalculated,
  so records deleted later do not change numbers that were already reported.
- The current day is calculated on request, is not stored and is marked with `wstepne: true`.
- `Decidim::RestApi::Statistics::SnapshotJob` runs at 00:05 Europe/Warsaw (`config/schedule.yml`) and freezes the day
  that has just ended. It also fills the days missing since the last snapshot.
- Days are counted in the organization time zone.

Metrics that depend on a status without history (`coordinators_total`, `organizers_total`,
`organizers_with_active_offers`, `offers_active`, `events_*`, `offer_events_active`, `offer_events_finished`)
are only known for days frozen on time. For a day filled later they are `null`.

`offers_published_new` and `offers_published_cumulative` count every offer once, on its first publication.
The offers already counted are kept in `decidim_rest_api_statistics_published_offers`.

Accounts are counted once their e-mail address is confirmed, on the day of the confirmation: an account that is not
confirmed within 24 hours is deleted for good. An organizer is counted the same way, on the day its first coordinator
account is confirmed. The other `*_new` metrics count records created during the day.
The net change of a total between two days is the difference of the two snapshot rows.

### Rake tasks

```bash
# Freeze finished days manually. FROM fills missing days since that date, existing days are kept.
bin/rails decidim_rest_api:statistics:snapshot FROM=2026-12-01

# Load the values reported before daily counting started (config/statistics_history.csv).
# IDS is a file with one offer ID per line: the offers already included in the last reported cumulative value
# (scripts/statistics/offers_cumulative_ids.sql).
# HISTORY is the output of scripts/statistics/history_backfill.sql: daily values of the period before daily counting,
# calculated once from timestamps. They only fill empty values and never change a reported value or a frozen day.
bin/rails decidim_rest_api:statistics:seed IDS=offers_cumulative_ids_2026-11-30.csv HISTORY=statistics_history_2026-11-30.csv
```

Before daily counting, `config/statistics_history.csv` holds only month-end values. Its `offers_published_new` is the
difference of two reported cumulative values, so the whole month is on the last day of the month.

The history file holds the `*_new` metrics except `offers_published_new`, no totals: the accounts deleted for good on
2026-10-22 (WUM-2737) would make the totals of the earlier days far too low. `users_total` and `volunteers_total` start
on the first day counted by the job. The
values are approximate: they describe the records that still exist on the day the script is run. Load them once.
`scripts/statistics/history_backfill_check.sql` shows for every month how the change of `users_total` is explained by
confirmed and deleted accounts.

The job skips an organization without any snapshot, so nothing is frozen before `seed` has run: a day frozen
earlier would start `offers_published_cumulative` at 0. The job starts counting on the day after the last row of the
history file.

#### States exported before deployment

The status based metrics have no history. Between the last reported value and the deployment they are read from
production dumps, one dump per week, taken shortly after midnight:

```bash
# Local machine: restores the dump into a temporary container, writes statistics_states_<day>.csv, removes the container.
# day is the day the state belongs to: for a dump taken after midnight, the day that has just ended.
scripts/statistics/export_states_from_dump.sh <dump file> 2026-12-06
```

#### Installation order

The files used for the production install are kept in `migrations/statistics/`, which is part of the application image.

```bash
bin/rails db:migrate
bin/rails decidim_rest_api:statistics:seed IDS=offers_cumulative_ids_2026-11-30.csv HISTORY=statistics_history_2026-11-30.csv
# Fills every day since the last reported value. Run it right away instead of waiting for the first night.
bin/rails decidim_rest_api:statistics:snapshot
# Only after the snapshot task: a day without a row would be skipped by the job and lose its increments.
bin/rails decidim_rest_api:statistics:import_states FILE=statistics_states_2026-12-01.csv
bin/rails decidim_rest_api:statistics:import_states FILE=statistics_states_2026-12-06.csv
```

When the snapshot task runs during the day, the states of the previous day are the states at the moment of the run.

### Known limits

A day is frozen from the state of the records shortly after midnight, so a change that is undone before that moment is
not seen. All of these are covered by `spec/requests/decidim/rest_api/statistics_long_run_simulation_spec.rb`:

- A record created and deleted for good on the same day is not counted (a discarded draft, an offer published and
  hard deleted before the nightly job).
- A coordinator who leaves the organizer or deletes the account on the day of the confirmation is counted in
  `users_new`, but not in `coordinators_new` or `organizers_new`.
- An account that confirms a changed e-mail address within two days of the registration, on another day than the first
  confirmation, is counted in `users_new` twice.
- After a missed run of the job, an offer approved again before the catch-up is dated on the later approval. The
  cumulative value stays correct.
- After a missed run, `users_total` of the missed days does not include an account that confirmed a changed e-mail
  address before the catch-up.
