#!/usr/bin/env ruby
# Test Rate Limiting for GUS API using Rack::Attack

puts "=" * 80
puts "RACK::ATTACK - GUS API RATE LIMITING TEST"
puts "=" * 80
puts ""

# Configuration info
puts "Current Configuration (config/initializers/rack_attack.rb):"
puts ""
puts "  [INFO] Per IP:      5 requests per 1 minute"
puts "  [INFO] Per Session: 10 requests per 5 minutes"
puts "  [INFO] Global:      30 requests per 1 minute (all users)"
puts ""
puts "Response when limit exceeded:"
puts "  - Status: 429 (Too Many Requests)"
puts "  - Headers: RateLimit-Limit, RateLimit-Remaining, RateLimit-Reset"
puts "  - Error: 'Zbyt wiele zapytań do GUS. Spróbuj ponownie za chwilę.'"
puts ""

# Test 1: Test rate limit
puts "=" * 80
puts "TEST 1: Trigger Rate Limit (6 rapid requests)"
puts "=" * 80
puts ""
puts "Copy and paste this JavaScript code into browser console:"
puts ""

test1_code = <<~JAVASCRIPT
  // Test 1: Trigger rate limit by sending 6 rapid requests
  (async () => {
    const csrf = document.querySelector('meta[name="csrf-token"]').content;
    
    console.log('[TEST] Sending 6 rapid requests to GUS API endpoint...');
    
    for (let i = 1; i <= 6; i++) {
      console.log(`\\nRequest #${i}:`);
      
      const response = await fetch('/registration/gus_data/fetch', {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          'X-CSRF-Token': csrf
        },
        body: JSON.stringify({ regon: "123456789" })
      });
      
      const data = await response.json();
      
      console.log('  Status:', response.status);
      console.log('  RateLimit-Limit:', response.headers.get('RateLimit-Limit'));
      console.log('  RateLimit-Remaining:', response.headers.get('RateLimit-Remaining'));
      
      if (response.status === 429) {
        console.log('  [OK] RATE LIMITED (as expected)');
        console.log('  Error:', data.error);
        console.log('  Reset at:', new Date(parseInt(response.headers.get('RateLimit-Reset')) * 1000));
        break;
      } else {
        console.log('  [CHECK] Request passed');
      }
      
      // Small delay to avoid network issues
      await new Promise(resolve => setTimeout(resolve, 100));
    }
    
    console.log('\\n📝 Expected: First 5 requests pass, 6th request gets 429 status');
  })();
JAVASCRIPT

puts test1_code
puts ""

# Test 2: Check rate limit headers
puts "=" * 80
puts "TEST 2: Check Rate Limit Headers"
puts "=" * 80
puts ""
puts "After running Test 1, check the response headers:"
puts ""

test2_code = <<~JAVASCRIPT
  // Test 2: Check rate limit status
  (async () => {
    const csrf = document.querySelector('meta[name="csrf-token"]').content;
    
    console.log('[INFO] Checking current rate limit status...');
    
    const response = await fetch('/registration/gus_data/fetch', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-CSRF-Token': csrf
      },
      body: JSON.stringify({ regon: "123456789" })
    });
    
    console.log('Status:', response.status);
    console.log('RateLimit-Limit:', response.headers.get('RateLimit-Limit'));
    console.log('RateLimit-Remaining:', response.headers.get('RateLimit-Remaining'));
    console.log('RateLimit-Reset:', response.headers.get('RateLimit-Reset'));
    
    if (response.headers.get('RateLimit-Reset')) {
      const resetTime = new Date(parseInt(response.headers.get('RateLimit-Reset')) * 1000);
      console.log('Rate limit resets at:', resetTime.toLocaleString());
      console.log('Time until reset:', Math.round((resetTime - new Date()) / 1000), 'seconds');
    }
  })();
JAVASCRIPT

puts test2_code
puts ""

# Test 3: Wait and retry
puts "=" * 80
puts "TEST 3: Wait for Rate Limit Reset"
puts "=" * 80
puts ""
puts "After getting rate limited, wait 60 seconds and try again:"
puts ""

test3_code = <<~JAVASCRIPT
  // Test 3: Wait for rate limit to reset
  (async () => {
    const csrf = document.querySelector('meta[name="csrf-token"]').content;
    
    console.log('⏳ Waiting 61 seconds for rate limit to reset...');
    await new Promise(resolve => setTimeout(resolve, 61000));
    
    console.log('[OK] Time elapsed, sending request...');
    
    const response = await fetch('/registration/gus_data/fetch', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-CSRF-Token': csrf
      },
      body: JSON.stringify({ regon: "123456789" })
    });
    
    console.log('Status:', response.status);
    console.log('Expected: NOT 429 (rate limit should be reset)');
    console.log(response.status !== 429 ? '[OK] PASSED' : '[ERROR] STILL LIMITED');
  })();
JAVASCRIPT

puts test3_code
puts ""

# What to look for in logs
puts "=" * 80
puts "WHAT TO LOOK FOR IN RAILS LOGS"
puts "=" * 80
puts ""
puts "When rate limit is exceeded:"
puts "  [Rack::Attack][Throttled] IP: 127.0.0.1, Path: /registration/gus_data/fetch, Matched: gus_api/ip"
puts ""
puts "When request is allowed:"
puts "  Processing by GusDataController#fetch as JSON"
puts ""

# Configuration options
puts "=" * 80
puts "CONFIGURATION OPTIONS"
puts "=" * 80
puts ""
puts "Edit config/initializers/rack_attack.rb to adjust limits:"
puts ""
puts "1. More restrictive (fewer requests):"
puts "   throttle('gus_api/ip', limit: 3, period: 1.minute)"
puts ""
puts "2. Less restrictive (more requests):"
puts "   throttle('gus_api/ip', limit: 10, period: 1.minute)"
puts ""
puts "3. Longer time period:"
puts "   throttle('gus_api/ip', limit: 20, period: 1.hour)"
puts ""
puts "4. Track by different identifier:"
puts "   # By user ID (if authenticated):"
puts "   req.env['decidim.current_user']&.id"
puts ""
puts "   # By session ID:"
puts "   req.session[:session_id]"
puts ""
puts "After changing config, restart the server:"
puts "   ./local/dev-up.sh"
puts ""

# Testing from command line
puts "=" * 80
puts "TESTING FROM COMMAND LINE (curl)"
puts "=" * 80
puts ""
puts "# Send 6 requests rapidly:"
bash_test = <<~BASH
  for i in {1..6}; do
    echo "Request #$i:"
    curl -X POST http://localhost:3000/registration/gus_data/fetch \\
      -H "Content-Type: application/json" \\
      -H "X-CSRF-Token: <GET_FROM_PAGE>" \\
      -d '{"regon":"123456789"}' \\
      -w "Status: %{http_code}\\n" \\
      -s -o /dev/null
    sleep 0.2
  done
BASH

puts bash_test
puts ""

# Redis monitoring
puts "=" * 80
puts "MONITORING IN REDIS"
puts "=" * 80
puts ""
puts "Check rate limit keys in Redis:"
puts ""
redis_commands = <<~REDIS
  # Connect to Redis
  redis-cli
  
  # List all rate limit keys
  KEYS "rack::attack:*"
  
  # Check specific IP rate limit
  GET "rack::attack:gus_api/ip:127.0.0.1"
  
  # Check TTL (time to live)
  TTL "rack::attack:gus_api/ip:127.0.0.1"
  
  # Clear all rate limits (for testing)
  FLUSHDB
REDIS

puts redis_commands
puts ""

puts "=" * 80
puts "For more info: https://github.com/rack/rack-attack"
puts "=" * 80
