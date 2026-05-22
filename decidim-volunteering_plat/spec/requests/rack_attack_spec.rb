# frozen_string_literal: true

require "spec_helper"

describe "Rack::Attack rate limiting" do
  let(:organization) { create(:organization) }
  let(:gus_endpoint) { "/registration/gus_data/fetch" }
  let(:valid_params) { { regon: "013271826" }.to_json }
  let(:headers) do
    {
      "CONTENT_TYPE" => "application/json",
      "HTTP_HOST" => organization.host
    }
  end

  before do
    # Clear rate limit cache before each test
    Rack::Attack.cache.store.clear
  end

  describe "GUS API endpoint throttling" do
    context "with requests under the limit" do
      it "allows requests within IP rate limit" do
        # Make 5 requests (under the 10/2min limit)
        5.times do
          post gus_endpoint, params: valid_params, headers: headers
          expect(response.status).not_to eq(429)
        end
      end
    end

    context "with requests exceeding IP rate limit" do
      it "blocks requests after exceeding 10 requests per 2 minutes" do
        # Make 11 requests rapidly
        11.times do |i|
          post gus_endpoint, params: valid_params, headers: headers
          
          if i < 10
            # First 10 should pass (or be blocked by invisible_captcha with 422)
            expect(response.status).not_to eq(429), "Request #{i + 1} should not be rate limited"
          else
            # 11th request should be rate limited
            expect(response.status).to eq(429), "Request #{i + 1} should be rate limited"
            
            json_response = JSON.parse(response.body)
            expect(json_response["error"]).to be_present
            
            # Check rate limit headers
            expect(response.headers["RateLimit-Limit"]).to be_present
            expect(response.headers["RateLimit-Remaining"]).to eq("0")
            expect(response.headers["RateLimit-Reset"]).to be_present
          end
        end
      end
    end
  end

  describe "other endpoints not rate limited" do
    let(:other_endpoints) do
      [
        "/registration/new",
        "/registration/volunteers/new",
        "/registration/joins/new",
        "/registration/organizations/new"
      ]
    end

    it "does not apply rate limiting to non-GUS endpoints" do
      other_endpoints.each do |endpoint|
        # Make 15 requests (more than GUS limit)
        15.times do
          get endpoint, headers: { "HTTP_HOST" => organization.host }
          
          # Should not return 429 (may return 404, 302, etc.)
          expect(response.status).not_to eq(429), "#{endpoint} should not be rate limited"
        end
        
        # Clear cache between endpoint tests
        Rack::Attack.cache.store.clear
      end
    end
  end

  describe "Redis cache store configuration" do
    it "uses RedisCacheStore for distributed rate limiting" do
      expect(Rack::Attack.cache.store).to be_a(ActiveSupport::Cache::RedisCacheStore)
    end

    it "connects to Redis with correct configuration" do
      redis_config = Rack::Attack.cache.store.instance_variable_get(:@redis)
      
      # Verify Redis connection works
      expect { Rack::Attack.cache.store.redis.ping }.not_to raise_error
    end

    it "stores rate limit counters in Redis with correct TTL" do
      # Make a request to create rate limit key
      post gus_endpoint, params: valid_params, headers: headers
      
      # Check Redis keys exist
      keys = Rack::Attack.cache.store.redis.keys("rack::attack:*")
      expect(keys).not_to be_empty
      
      # Check TTL is set (should be around 120 seconds for 2 minute window)
      keys.each do |key|
        ttl = Rack::Attack.cache.store.redis.ttl(key)
        expect(ttl).to be > 0
        expect(ttl).to be <= 120
      end
    end
  end

  describe "rate limit response format" do
    before do
      # Exceed rate limit
      11.times do
        post gus_endpoint, params: valid_params, headers: headers
      end
    end

    it "returns JSON error message" do
      expect(response.content_type).to match(/application\/json/)
      
      json_response = JSON.parse(response.body)
      expect(json_response).to have_key("error")
      expect(json_response["error"]).to include("wiele zapytań")
    end

    it "includes rate limit headers" do
      expect(response.headers["RateLimit-Limit"]).to be_present
      expect(response.headers["RateLimit-Remaining"]).to eq("0")
      expect(response.headers["RateLimit-Reset"]).to be_present
      expect(response.headers["Retry-After"]).to be_present
    end

    it "returns 429 status code" do
      expect(response.status).to eq(429)
    end
  end

  describe "multi-layer throttling" do
    it "has per-IP throttle configured" do
      throttles = Rack::Attack.throttles
      expect(throttles).to have_key("gus_api/ip")
    end

    it "has per-session throttle configured" do
      throttles = Rack::Attack.throttles
      expect(throttles).to have_key("gus_api/session")
    end

    it "has global throttle configured" do
      throttles = Rack::Attack.throttles
      expect(throttles).to have_key("gus_api/global")
    end
  end
end
