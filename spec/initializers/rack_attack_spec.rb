# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Rack::Attack throttled responder" do
  # rack-attack >= 6.7 passes a Rack::Attack::Request to throttled_responder, not the env hash.
  it "returns 429 with rate limit headers for a throttled GUS request" do
    env = Rack::MockRequest.env_for("/registration/gus_data/fetch", method: "POST")
    env["rack.attack.match_data"] = { limit: 10, period: 120, count: 11, epoch_time: Time.now.to_i }
    env["rack.attack.matched"] = "gus_api/ip"
    env["rack.attack.match_discriminator"] = "127.0.0.1"

    status, headers, body = Rack::Attack.throttled_responder.call(Rack::Attack::Request.new(env))

    expect(status).to eq(429)
    expect(headers["Retry-After"]).to be_present
    expect(JSON.parse(body.first)["error"]).to eq("RATE_LIMIT_EXCEEDED")
  end
end
