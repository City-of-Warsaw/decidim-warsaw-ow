# frozen_string_literal: true

# Add password filtering for bulletin module parameters
Rails.application.config.filter_parameters += [
  :password, :encrypted_password
] 