# frozen_string_literal: true

# Base class for every background job in the app.
# Currently empty (no app-wide retry / discard rules) but kept so
# any future job can inherit the same hooks.
#
# Jobs are queued via delayed_job (see config/application.rb).
class ApplicationJob < ActiveJob::Base
  # Automatically retry jobs that encountered a deadlock
  # retry_on ActiveRecord::Deadlocked

  # Most jobs are safe to ignore if the underlying records are no longer available
  # discard_on ActiveJob::DeserializationError
end
