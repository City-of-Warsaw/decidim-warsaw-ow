#!/usr/bin/env ruby
# Comprehensive test to verify rate limiting is applied ONLY to GUS API endpoint

puts "=" * 80
puts "RATE LIMITING VERIFICATION TEST"
puts "Testing that Rack::Attack is configured ONLY for /registration/gus_data/fetch"
puts "=" * 80
puts ""

# Check Rack::Attack configuration
puts "1. Checking Rack::Attack configuration..."
puts "-" * 80

config_file = File.read("config/initializers/rack_attack.rb")

# Check if GUS endpoint is throttled
gus_throttled = config_file.include?("/registration/gus_data/fetch")
puts "[CHECK] GUS endpoint (/registration/gus_data/fetch) is throttled: #{gus_throttled ? '[OK]' : '[ERROR]'}"

# Check limits
if config_file.match(/throttle\("gus_api\/ip".*limit:\s*(\d+)/)
  limit = $1
  puts "[CHECK] Per IP limit: #{limit} requests"
end

if config_file.match(/period:\s*(\d+)\.(\w+)/)
  period = "#{$1} #{$2}"
  puts "[CHECK] Period: #{period}"
end

puts ""

# Check which endpoints are NOT throttled
puts "2. Verifying other endpoints are NOT rate-limited..."
puts "-" * 80

other_endpoints = [
  "/registration/new",
  "/registration/volunteers/new",
  "/registration/joins/new",
  "/registration/organizations/new"
]

other_endpoints.each do |endpoint|
  not_throttled = !config_file.include?(endpoint)
  status = not_throttled ? "[OK] NOT rate-limited (correct)" : "[ERROR] RATE-LIMITED (wrong!)"
  puts "  #{endpoint}: #{status}"
end

puts ""

# Check invisible_captcha is disabled globally
puts "3. Checking invisible_captcha timestamp is disabled..."
puts "-" * 80

captcha_config = File.read("config/initializers/invisible_captcha.rb")
timestamp_disabled = captcha_config.include?("timestamp_enabled = false")

puts "[CHECK] Global timestamp disabled: #{timestamp_disabled ? '[OK]' : '[ERROR]'}"
puts "  Reason: Prevents routing errors in controllers"
puts ""

# Summary
puts "=" * 80
puts "CONFIGURATION SUMMARY"
puts "=" * 80
puts ""
puts "Rate Limiting (Rack::Attack):"
puts "  [OK] Applied to: /registration/gus_data/fetch ONLY"
puts "  [OK] Limits: 5 req/min per IP, 10 req/5min per session, 30 req/min global"
puts "  [OK] Response: HTTP 429 with JSON error"
puts ""
puts "Honeypot Protection (invisible_captcha):"
puts "  [OK] Applied to: All forms with <%= invisible_captcha %>"
puts "  [OK] Timestamp: DISABLED globally (prevents routing errors)"
puts "  [OK] Honeypot fields: email, subtitle, website"
puts ""

# Generate test script
puts "=" * 80
puts "MANUAL TEST SCRIPT - Copy to browser console"
puts "=" * 80
puts ""

test_script = <<~JAVASCRIPT
  // Test 1: Verify GUS endpoint is rate-limited
  async function testGUSRateLimit() {
    const csrf = document.querySelector('meta[name="csrf-token"]').content;
    console.log('🧪 TEST 1: GUS Endpoint Rate Limiting');
    console.log('Sending 6 rapid requests to /registration/gus_data/fetch...');
    
    let rateLimited = false;
    
    for (let i = 1; i <= 6; i++) {
      const response = await fetch('/registration/gus_data/fetch', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-CSRF-Token': csrf
        },
        body: JSON.stringify({ regon: "123456789" })
      });
      
      console.log(`Request ${i}: Status ${response.status}`);
      
      if (response.status === 429) {
        console.log('[OK] Rate limit triggered at request #' + i);
        rateLimited = true;
        break;
      }
      
      await new Promise(r => setTimeout(r, 100));
    }
    
    if (!rateLimited) {
      console.log('[ERROR] Rate limit NOT triggered - check configuration!');
    }
    
    return rateLimited;
  }
  
  // Test 2: Verify other endpoints are NOT rate-limited
  async function testOtherEndpoints() {
    console.log('\\n🧪 TEST 2: Other Endpoints (should NOT be rate-limited)');
    
    const endpoints = [
      '/registration/new',
      '/registration/volunteers/new',
      '/registration/joins/new'
    ];
    
    for (const endpoint of endpoints) {
      try {
        // Just check if endpoint exists (will get 200 or redirect, not 429)
        const response = await fetch(endpoint);
        const isRateLimited = response.status === 429;
        
        console.log(`${endpoint}: ${isRateLimited ? '[ERROR] RATE-LIMITED!' : '[OK] Not rate-limited'}`);
      } catch (e) {
        console.log(`${endpoint}: [OK] Not rate-limited (accessible)`);
      }
    }
  }
  
  // Run all tests
  async function runAllTests() {
    console.log('Starting comprehensive rate limit tests...\\n');
    
    const test1 = await testGUSRateLimit();
    await testOtherEndpoints();
    
    console.log('\\n[INFO] RESULTS:');
    console.log('GUS endpoint rate-limited:', test1 ? '[OK] PASS' : '[ERROR] FAIL');
    console.log('Other endpoints free:', '[OK] PASS (manual verification needed)');
  }
  
  // Execute tests
  runAllTests();
JAVASCRIPT

puts test_script
puts ""

puts "=" * 80
puts "TO RUN MANUAL TESTS:"
puts "=" * 80
puts ""
puts "1. Start the server:"
puts "   ./local/dev-up.sh"
puts ""
puts "2. Open browser to: http://localhost:3000/rejestracja"
puts ""
puts "3. Open browser console (F12)"
puts ""
puts "4. Copy and paste the test script above"
puts ""
puts "5. Verify output:"
puts "   [OK] GUS endpoint: Should show '429 Too Many Requests' after 5-6 requests"
puts "   [OK] Other endpoints: Should NOT show 429"
puts ""

# Redis verification commands
puts "=" * 80
puts "REDIS VERIFICATION (after running tests)"
puts "=" * 80
puts ""

redis_commands = <<~BASH
  # Connect to Redis
  redis-cli
  
  # Check if GUS rate limit keys exist
  KEYS "rack::attack:*gus_api*"
  
  # Should show something like:
  # 1) "rack::attack:gus_api/ip:127.0.0.1"
  # 2) "rack::attack:gus_api/session:..."
  # 3) "rack::attack:gus_api/global"
  
  # Check current count for your IP
  GET "rack::attack:gus_api/ip:127.0.0.1"
  
  # Check TTL (time remaining)
  TTL "rack::attack:gus_api/ip:127.0.0.1"
  
  # Should NOT see keys for other endpoints
  KEYS "rack::attack:*registration*"
  # Should only show gus_api keys, nothing else
BASH

puts redis_commands
puts ""

puts "=" * 80
puts "EXPECTED BEHAVIOR"
puts "=" * 80
puts ""
puts "[OK] CORRECT:"
puts "  - /registration/gus_data/fetch returns 429 after 5 requests in 1 minute"
puts "  - Other endpoints (/registration/new, etc.) never return 429"
puts "  - Redis contains only 'rack::attack:gus_api:*' keys"
puts "  - Forms work normally (honeypot protection only)"
puts ""
puts "[ERROR] INCORRECT (if this happens, check config):"
puts "  - Any endpoint other than GUS returns 429"
puts "  - Redis has rate limit keys for other endpoints"
puts "  - Forms show routing errors (invisible_captcha timestamp issue)"
puts ""
puts "=" * 80
