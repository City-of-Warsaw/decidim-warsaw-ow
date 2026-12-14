# frozen_string_literal: true

Geocoder.configure(
  http_headers: {
    "User-Agent" => ENV["NOMINATIM_USER_AGENT"]
  }
)