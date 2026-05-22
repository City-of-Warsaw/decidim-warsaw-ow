# frozen_string_literal: true

Geocoder.configure(
  http_headers: {
    "User-Agent" => Rails.application.secrets.nominatim[:user_agent]
  }
)