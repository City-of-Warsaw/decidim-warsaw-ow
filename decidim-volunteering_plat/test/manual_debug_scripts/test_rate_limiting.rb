#!/usr/bin/env ruby
# Test Rate Limiting for invisible_captcha
# This demonstrates how to test both honeypot and timestamp-based rate limiting

puts "=" * 80
puts "INVISIBLE CAPTCHA - RATE LIMITING TEST GUIDE"
puts "=" * 80
puts ""

# Configuration info
puts "Current Configuration:"
puts "  - Timestamp threshold: 2 seconds (can be changed in config/initializers/invisible_captcha.rb)"
puts "  - Honeypot fields: email, subtitle, website"
puts "  - Timestamp enabled: true"
puts ""

# Test 1: Honeypot spam
puts "=" * 80
puts "TEST 1: HONEYPOT SPAM DETECTION"
puts "=" * 80
puts ""
puts "Open browser console on registration page and run:"
puts ""

test1_code = <<~JAVASCRIPT
  // Test 1: Honeypot spam - bot fills hidden field
  (async () => {
    const csrf = document.querySelector('meta[name="csrf-token"]').content;
    
    console.log('[BOT] TEST 1: Honeypot spam');
    const response = await fetch('/registration/gus_data/fetch', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-CSRF-Token': csrf
      },
      body: JSON.stringify({ 
        regon: "123456789",
        email: "bot@example.com"  // Honeypot field
      })
    });
    
    const data = await response.json();
    console.log('Status:', response.status, '| Expected: 422');
    console.log('Error:', data.error);
    console.log(response.status === 422 ? '[OK] PASSED' : '[ERROR] FAILED');
  })();
JAVASCRIPT

puts test1_code
puts ""
puts "Expected result:"
puts "  - Status: 422"
puts "  - Error message: 'Żądanie zostało odrzucone. Spróbuj ponownie później.'"
puts "  - Rails log: 'Spam detected (honeypot) in GUS data fetch request...'"
puts ""

# Test 2: Rate limiting
puts "=" * 80
puts "TEST 2: RATE LIMITING (Timestamp Check)"
puts "=" * 80
puts ""
puts "This test requires the form to include timestamp field."
puts "The timestamp check works when form is submitted too quickly."
puts ""
puts "Option A - Manual test:"
puts "  1. Open registration form"
puts "  2. Fill REGON field"
puts "  3. Click 'Zweryfikuj dane z GUS' button IMMEDIATELY (within 2 seconds)"
puts "  4. Should be blocked as spam"
puts ""
puts "Option B - Automated test (requires timestamp injection):"
puts ""

test2_code = <<~JAVASCRIPT
  // Test 2: Rate limiting - form submitted too quickly
  (async () => {
    const csrf = document.querySelector('meta[name="csrf-token"]').content;
    
    // Inject old timestamp to simulate instant submission
    const oldTimestamp = Math.floor(Date.now() / 1000) - 1; // 1 second ago
    
    console.log('⚡ TEST 2: Rate limiting (form submitted too fast)');
    const response = await fetch('/registration/gus_data/fetch', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-CSRF-Token': csrf
      },
      body: JSON.stringify({ 
        regon: "123456789",
        timestamp: oldTimestamp  // Simulate instant submission
      })
    });
    
    const data = await response.json();
    console.log('Status:', response.status, '| Expected: 422');
    console.log('Error:', data.error);
    console.log(response.status === 422 ? '[OK] PASSED' : '[ERROR] FAILED');
  })();
JAVASCRIPT

puts test2_code
puts ""
puts "Expected result:"
puts "  - Status: 422"
puts "  - Error message: 'Żądanie zostało odrzucone. Spróbuj ponownie później.'"
puts "  - Rails log: 'Spam detected (rate_limit) in GUS data fetch request...'"
puts ""

# Test 3: Normal request
puts "=" * 80
puts "TEST 3: NORMAL REQUEST (Should Pass)"
puts "=" * 80
puts ""
puts "This simulates a legitimate user request:"
puts ""

test3_code = <<~JAVASCRIPT
  // Test 3: Normal request - should pass all checks
  (async () => {
    const csrf = document.querySelector('meta[name="csrf-token"]').content;
    
    // Wait 3 seconds to pass rate limit
    console.log('👤 TEST 3: Normal request (waiting 3 seconds...)');
    await new Promise(resolve => setTimeout(resolve, 3000));
    
    const response = await fetch('/registration/gus_data/fetch', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-CSRF-Token': csrf
      },
      body: JSON.stringify({ 
        regon: "123456789"
        // No honeypot fields, waited long enough
      })
    });
    
    const data = await response.json();
    console.log('Status:', response.status, '| Expected: NOT 422');
    console.log('Response:', data);
    console.log(response.status !== 422 ? '[OK] PASSED' : '[ERROR] FAILED');
  })();
JAVASCRIPT

puts test3_code
puts ""
puts "Expected result:"
puts "  - Status: 400 or other (NOT 422)"
puts "  - Response may contain error about REGON, but NOT spam detection"
puts ""

# Additional configuration options
puts "=" * 80
puts "CONFIGURATION OPTIONS"
puts "=" * 80
puts ""
puts "Edit config/initializers/invisible_captcha.rb to adjust:"
puts ""
puts "1. Rate limit threshold:"
puts "   config.timestamp_threshold = 2  # seconds (increase to be stricter)"
puts ""
puts "2. Honeypot field names:"
puts "   config.honeypots = %w[email subtitle website]  # add more fields"
puts ""
puts "3. Enable/disable timestamp check:"
puts "   config.timestamp_enabled = true  # set to false to disable rate limiting"
puts ""
puts "4. Storage method:"
puts "   config.persistence = :session  # or :db for database storage"
puts ""
puts "After changing config, restart the server:"
puts "   ./local/dev-up.sh  # or your preferred method"
puts ""
puts "=" * 80
puts "For more info: https://github.com/markets/invisible_captcha"
puts "=" * 80
