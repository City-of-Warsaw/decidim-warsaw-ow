# frozen_string_literal: true

# This spec_helper allows running tests from the main project directory
# For unit tests, we don't load the full Rails environment unless needed

# Load minimal dependencies
require "active_support"
require "active_support/concern"

# Load global constants (normally loaded by Rails initializer)
require_relative "../config/initializers/decidim_constants"

# Only load the concern module we're testing (lightweight approach)
require_relative "../decidim-volunteering_plat/app/concerns/decidim/sql_sanitizer"

RSpec.configure do |config|
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.shared_context_metadata_behavior = :apply_to_host_groups
  config.filter_run_when_matching :focus
  config.example_status_persistence_file_path = "spec/examples.txt"
  config.disable_monkey_patching!
  config.warnings = false

  if config.files_to_run.one?
    config.default_formatter = "doc"
  end

  config.order = :random
  Kernel.srand config.seed
end
