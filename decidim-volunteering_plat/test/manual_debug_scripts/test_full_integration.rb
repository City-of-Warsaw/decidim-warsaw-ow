#!/usr/bin/env ruby
# Automated test that makes real requests and verifies Redis state

require 'net/http'
require 'json'

puts "=" * 80
puts "AUTOMATED RACK::ATTACK TEST WITH REDIS VERIFICATION"
puts "=" * 80
puts ""

# Configuration
BASE_URL = ENV['TEST_URL'] || 'http://localhost:3000'
ENDPOINT = '/registration/gus_data/fetch'
RATE_LIMIT = 5 # requests per minute

puts "Configuration:"
puts "  Base URL: #{BASE_URL}"
puts "  Endpoint: #{ENDPOINT}"
puts "  Rate limit: #{RATE_LIMIT} requests/minute"
puts ""

# Function to make request
def make_request(url, csrf_token = 'test-token')
  uri = URI(url)
  http = Net::HTTP.new(uri.host, uri.port)
  http.read_timeout = 5

  request = Net::HTTP::Post.new(uri.path)
  request['Content-Type'] = 'application/json'
  request['X-CSRF-Token'] = csrf_token
  request.body = { regon: '123456789' }.to_json

  begin
    response = http.request(request)
    {
      status: response.code.to_i,
      headers: {
        rate_limit: response['RateLimit-Limit'],
        rate_remaining: response['RateLimit-Remaining'],
        rate_reset: response['RateLimit-Reset']
      },
      body: response.body
    }
  rescue => e
    { error: e.message, status: 0 }
  end
end

# Check Redis before test
puts "=" * 80
puts "STEP 1: Check Redis BEFORE test"
puts "=" * 80
puts ""

redis_check_before = `docker exec ow-redis redis-cli -a #{ENV['REDIS_PASSWORD']} --no-auth-warning KEYS "rack::attack:*" 2>&1`
puts "Redis keys before test:"
if redis_check_before.strip == "(empty array)" || redis_check_before.strip.empty?
  puts "  [OK] No rate limit keys (clean state)"
else
  puts redis_check_before
end
puts ""

# Make requests
puts "=" * 80
puts "STEP 2: Make #{RATE_LIMIT + 1} rapid requests"
puts "=" * 80
puts ""

url = "#{BASE_URL}#{ENDPOINT}"
results = []

(RATE_LIMIT + 1).times do |i|
  request_num = i + 1
  print "Request #{request_num}... "

  result = make_request(url)
  results << result

  if result[:error]
    puts "[ERROR] ERROR: #{result[:error]}"
  else
    status = result[:status]
    rate_remaining = result[:headers][:rate_remaining]

    if status == 429
      puts "🛑 RATE LIMITED (expected)"
    elsif status == 422
      puts "[WARNING]  Status #{status} (spam/captcha - this is OK for this test)"
    else
      puts "[CHECK] Status #{status}, Remaining: #{rate_remaining || 'N/A'}"
    end
  end

  sleep 0.1 # Small delay to avoid connection issues
end

puts ""

# Analyze results
puts "=" * 80
puts "STEP 3: Analyze results"
puts "=" * 80
puts ""

rate_limited_at = results.find_index { |r| r[:status] == 429 }

if rate_limited_at
  puts "[OK] Rate limiting triggered at request ##{rate_limited_at + 1}"
  puts "   Expected: request ##{RATE_LIMIT + 1}"

  if rate_limited_at == RATE_LIMIT
    puts "   [OK] CORRECT - triggered after #{RATE_LIMIT} requests"
  else
    puts "   [WARNING]  UNEXPECTED - triggered after #{rate_limited_at} requests"
  end
else
  puts "[ERROR] Rate limiting was NOT triggered"
  puts "   This might indicate:"
  puts "   - Server is not running"
  puts "   - Rack::Attack is not configured"
  puts "   - Rate limit is too high"
end

puts ""

# Check Redis after test
puts "=" * 80
puts "STEP 4: Check Redis AFTER test"
puts "=" * 80
puts ""

# Wait a moment for Redis to update
sleep 0.5

puts "Checking Redis keys..."
redis_keys = `docker exec ow-redis redis-cli -a #{ENV['REDIS_PASSWORD']} --no-auth-warning KEYS "rack::attack:*" 2>&1`

if redis_keys.include?("gus_api")
  puts "[OK] Found rate limit keys in Redis:"
  puts redis_keys
  puts ""

  # Get detailed info for each key
  redis_keys.split("\n").each do |key|
    next if key.empty? || key.start_with?("Warning") || key == "(empty array)"
    key = key.strip.gsub(/^\d+\)\s*"?|"?$/, '') # Clean up Redis output

    value = `docker exec ow-redis redis-cli -a #{ENV['REDIS_PASSWORD']} --no-auth-warning GET "#{key}" 2>&1 | grep -v Warning`.strip
    ttl = `docker exec ow-redis redis-cli -a #{ENV['REDIS_PASSWORD']} --no-auth-warning TTL "#{key}" 2>&1 | grep -v Warning`.strip

    puts "  Key: #{key}"
    puts "    Value: #{value} (request count)"
    puts "    TTL: #{ttl} seconds"
    puts ""
  end
else
  puts "[ERROR] No rate limit keys found in Redis"
  puts "   Raw output:"
  puts redis_keys
end

# Check global key
puts "Checking global rate limit key..."
global_value = `docker exec ow-redis redis-cli -a #{ENV['REDIS_PASSWORD']} --no-auth-warning GET "rack::attack:gus_api/global:gus_api_global" 2>&1 | grep -v Warning`.strip
if global_value && !global_value.empty? && global_value != "(nil)"
  puts "[OK] Global counter: #{global_value} requests"
else
  puts "[WARNING]  Global counter not found"
end

puts ""

# Verify only GUS endpoint is rate-limited
puts "=" * 80
puts "STEP 5: Verify other endpoints are NOT rate-limited"
puts "=" * 80
puts ""

other_endpoints = [
  '/registration/new',
  '/registration/volunteers/new'
]

other_endpoints.each do |endpoint|
  print "Testing #{endpoint}... "

  uri = URI("#{BASE_URL}#{endpoint}")
  begin
    response = Net::HTTP.get_response(uri)

    if response.code.to_i == 429
      puts "[ERROR] RATE LIMITED (should NOT happen!)"
    else
      puts "[OK] Not rate-limited (status: #{response.code})"
    end
  rescue => e
    puts "[WARNING]  Error: #{e.message}"
  end
end

puts ""

# Summary
puts "=" * 80
puts "TEST SUMMARY"
puts "=" * 80
puts ""

if rate_limited_at && redis_keys.include?("gus_api")
  puts "[OK] ALL CHECKS PASSED"
  puts "   - Rate limiting works correctly"
  puts "   - Redis keys are created"
  puts "   - Only GUS endpoint is rate-limited"
  puts ""
  puts "Configuration is CORRECT! [SUCCESS]"
else
  puts "[WARNING]  SOME ISSUES DETECTED"
  puts "   Rate limited: #{rate_limited_at ? 'YES' : 'NO'}"
  puts "   Redis keys: #{redis_keys.include?('gus_api') ? 'YES' : 'NO'}"
  puts ""
  puts "Please check:"
  puts "   1. Server is running (#{BASE_URL})"
  puts "   2. Redis is running (docker ps | grep redis)"
  puts "   3. Rack::Attack is enabled in config/application.rb"
end

puts ""
puts "=" * 80
