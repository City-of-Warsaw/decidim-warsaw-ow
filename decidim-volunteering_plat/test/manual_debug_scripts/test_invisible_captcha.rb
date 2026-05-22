#!/usr/bin/env ruby
# Test script for invisible_captcha in GUS data controller
# Run with: bundle exec rails runner decidim-volunteering_plat/test_invisible_captcha.rb

puts "Testing invisible_captcha on GUS data fetch endpoint..."
puts "=" * 60

# You can test this by:
# 1. Starting the Rails server
# 2. Opening browser console on registration page
# 3. Running this JavaScript code:

test_code = <<~JAVASCRIPT
  // Test invisible_captcha - simulate bot behavior
  async function testSpamDetection() {
    console.log("Testing spam detection...");
    
    // Get CSRF token
    const csrfToken = document.querySelector('meta[name="csrf-token"]').getAttribute('content');
    
    // Simulate bot - add honeypot field value
    const payload = {
      regon: "123456789",
      email: "bot@example.com"  // This is the honeypot field
    };
    
    const response = await fetch('/registration/gus_data/fetch', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-CSRF-Token': csrfToken
      },
      body: JSON.stringify(payload)
    });
    
    const data = await response.json();
    console.log("Response status:", response.status);
    console.log("Response data:", data);
    
    if (response.status === 422 && data.error) {
      console.log("[OK] Spam detected correctly:", data.error);
    } else {
      console.log("[ERROR] Spam not detected");
    }
  }
  
  testSpamDetection();
JAVASCRIPT

puts "Copy and paste this JavaScript code into browser console:"
puts "=" * 60
puts test_code
puts "=" * 60
puts "\nExpected result:"
puts "  Status: 422 (Unprocessable Entity)"
puts "  Error: 'Żądanie zostało odrzucone. Spróbuj ponownie później.'"
puts "\nAlternatively, check Rails logs for:"
puts "  'Spam detected in GUS data fetch request from IP: ...'"
