# frozen_string_literal: true

class ApplicationJob < ActiveJob::Base
  # Automatically retry jobs that encountered a deadlock
  # retry_on ActiveRecord::Deadlocked

  # Discard jobs when the underlying records are no longer available
  # This prevents DeserializationError from clogging up the retry queue
  discard_on ActiveJob::DeserializationError do |job, error|
    Rails.logger.error(
      "[DISCARDED_JOB] #{job.class.name} " \
      "job_id=#{job.job_id} " \
      "arguments=#{job.arguments.inspect} " \
      "error=#{error.message}"
    )

    Sentry.capture_exception(error, extra: {
      job_class: job.class.name,
      job_id: job.job_id,
      arguments: job.arguments,
      discarded: true
    })
  end
end
