# frozen_string_literal: true

GusBir1.production = ActiveModel::Type::Boolean.new.cast(ENV.fetch("GUS_API_PRODUCTION", "false"))
GusBir1.client_key = ENV.fetch("GUS_API_CLIENT_KEY", "abcde12345abcde12345")
