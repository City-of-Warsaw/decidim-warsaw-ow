# frozen_string_literal: true

module Decidim
  module RestApi
    module V1
      # Aggregated statistics only: no single records and no personal data.
      class StatisticsController < ApplicationController
        include ValidableParams

        before_action :validate_params, :validate_range

        # Access is authorized by the API key in ApplicationController#authenticate_api.
        # rubocop:disable Decidim/EnforcePermissionTo

        # Daily rows: frozen snapshots of finished days plus the current day calculated live.
        def snapshots
          render json: {
            dane: snapshots_in_range.map { |snapshot| serializer.serialize(snapshot) },
            metadane: { od: from.iso8601, do: to.iso8601 }
          }
        end

        # Sums of the daily increments in the range. Without "to" the range ends on the current day.
        def totals
          rows = snapshots_in_range
          sums = StatisticsSnapshot::INCREMENT_METRICS.to_h { |metric| [StatisticsSnapshotSerializer::NAMES.fetch(metric), rows.sum { |row| row[metric].to_i }] }

          render json: { dane: { od: from.iso8601, do: to.iso8601, wstepne: rows.any?(&:new_record?) }.merge(sums) }
        end
        # rubocop:enable Decidim/EnforcePermissionTo

        private

        def snapshots_in_range
          rows = StatisticsSnapshot.where(organization: current_organization, day: from..to).order(:day).to_a
          rows << Statistics.live_snapshot(current_organization) if (from..to).cover?(today)
          rows
        end

        def validate_range
          errors = {}
          errors[:from] = ["is not a valid date"] unless from
          errors[:to] = ["is not a valid date"] unless to
          errors[:to] = ["must not be earlier than from"] if from && to && to < from

          render json: { bledy: errors }, status: :unprocessable_entity if errors.present?
        end

        def from
          @from ||= parse_date(params[:from])
        end

        def to
          @to ||= params[:to].present? ? parse_date(params[:to]) : today
        end

        def today
          @today ||= Statistics.today(current_organization)
        end

        def parse_date(value)
          Date.iso8601(value)
        rescue Date::Error
          nil
        end

        def serializer
          @serializer ||= StatisticsSnapshotSerializer.new
        end

        def permitted_params
          params.permit(:from, :to)
        end

        def params_schema
          Dry::Schema.Params do
            required(:from).filled(:string, format?: RestApi::Constants::DATE_FORMAT_PATTERN)
            optional(:to).maybe(:string, format?: RestApi::Constants::DATE_FORMAT_PATTERN)
          end
        end
      end
    end
  end
end
