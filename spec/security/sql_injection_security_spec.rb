# frozen_string_literal: true

require "rails_helper"

RSpec.describe "SQL Injection Security", type: :request do
  let(:organization) { create(:organization) }

  before do
    host! organization.host
  end

  describe "Search endpoint - locale parameter injection" do
    let(:injection_payloads) do
      [
        "1') AND 5022=(SELECT 5022 FROM PG_SLEEP(6))--+",
        "1')) AND 7203=(SELECT 7203 FROM PG_SLEEP(3))--+",
        "en'; DROP TABLE decidim_users; --",
        "en' UNION SELECT * FROM decidim_users--",
        "en' OR '1'='1",
        "'; WAITFOR DELAY '0:0:5'--",
        "1; SELECT pg_sleep(5)--"
      ]
    end

    it "rejects SQL injection attempts in locale parameter" do
      injection_payloads.each do |payload|
        # The request should either reject the malicious locale or use a safe default
        start_time = Time.current
        
        get "/search", params: {
          "filter[term]" => "test",
          "filter[with_resource_type]" => "Institutions",
          "locale" => payload,
          "per_page" => "25"
        }
        
        elapsed_time = Time.current - start_time
        
        # If SQL injection worked, the request would take 5+ seconds due to PG_SLEEP
        expect(elapsed_time).to be < 3.seconds, 
          "Possible SQL injection vulnerability detected with payload: #{payload}"
        
        # Request should not cause a server error
        expect(response.status).not_to eq(500),
          "Server error with payload: #{payload}"
      end
    end
  end

  # NOTE: User-Agent header is NOT vulnerable to SQL injection
  # It's only used for audit logging (RequestStore), never in SQL queries.
  # Sanitization is implemented in MultiFactorAuthService#sanitize_user_agent
  # as defense-in-depth to prevent false positives in security scans.

  describe "Offers search with sort_dir injection" do
    let(:injection_payloads) do
      [
        "asc; DROP TABLE decidim_users; --",
        "DESC, (SELECT 1 FROM pg_sleep(5))",
        "asc UNION SELECT * FROM pg_shadow",
        "' OR '1'='1"
      ]
    end

    it "sanitizes sort direction parameters" do
      injection_payloads.each do |payload|
        start_time = Time.current
        
        get "/search", params: {
          "filter[term]" => "test",
          "sort" => "title_#{payload}"
        }
        
        elapsed_time = Time.current - start_time
        
        expect(elapsed_time).to be < 2.seconds,
          "Possible SQL injection via sort parameter with payload: #{payload}"
      end
    end
  end
end
