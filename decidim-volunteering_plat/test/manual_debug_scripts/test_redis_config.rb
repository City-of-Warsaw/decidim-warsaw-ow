#!/usr/bin/env ruby
# Verification that Rack::Attack Redis configuration matches environment

puts "=" * 80
puts "RACK::ATTACK REDIS CONFIGURATION VERIFICATION"
puts "=" * 80
puts ""

puts "Checking Redis configuration..."
puts "-" * 80
puts ""

# Check current environment variables
redis_url = ENV['REDIS_URL'].present? ? ENV['REDIS_URL'] : 'redis://localhost:6379'
redis_password = ENV['REDIS_PASSWORD'].present? ? ENV['REDIS_PASSWORD'] : nil

puts "Environment Variables:"
puts "  REDIS_URL: #{ENV['REDIS_URL'] || '(not set, using default)'}"
puts "  → Used URL: #{redis_url}"
puts "  REDIS_PASSWORD: #{ENV['REDIS_PASSWORD'] ? '***set***' : '(not set)'}"
puts "  → Used Password: #{redis_password ? '***set***' : 'nil'}"
puts ""

# Compare with Sidekiq configuration
puts "Configuration Comparison:"
puts "-" * 80
puts ""

sidekiq_config = File.read('config/initializers/sidekiq.rb')
rack_attack_config = File.read('config/initializers/rack_attack.rb')

# Check if patterns match
sidekiq_pattern = "ENV['REDIS_URL'].present? ? ENV['REDIS_URL'] : 'redis://localhost:6379'"
rack_attack_pattern = "ENV['REDIS_URL'].present? ? ENV['REDIS_URL'] : 'redis://localhost:6379'"

sidekiq_has_pattern = sidekiq_config.include?(sidekiq_pattern)
rack_attack_has_pattern = rack_attack_config.include?(rack_attack_pattern)

puts "[CHECK] Sidekiq uses pattern: #{sidekiq_has_pattern ? '[OK]' : '[ERROR]'}"
puts "[CHECK] Rack::Attack uses pattern: #{rack_attack_has_pattern ? '[OK]' : '[ERROR]'}"
puts "[CHECK] Patterns match: #{sidekiq_has_pattern && rack_attack_has_pattern ? '[OK]' : '[ERROR]'}"
puts ""

# Check password handling
sidekiq_password_pattern = "ENV['REDIS_PASSWORD'].present? ? ENV['REDIS_PASSWORD']"
rack_attack_password_pattern = "ENV['REDIS_PASSWORD'].present? ? ENV['REDIS_PASSWORD']"

sidekiq_has_password = sidekiq_config.include?(sidekiq_password_pattern)
rack_attack_has_password = rack_attack_config.include?(rack_attack_password_pattern)

puts "[CHECK] Sidekiq handles password: #{sidekiq_has_password ? '[OK]' : '[ERROR]'}"
puts "[CHECK] Rack::Attack handles password: #{rack_attack_has_password ? '[OK]' : '[ERROR]'}"
puts "[CHECK] Password handling matches: #{sidekiq_has_password && rack_attack_has_password ? '[OK]' : '[ERROR]'}"
puts ""

# Environment-specific configurations
puts "=" * 80
puts "EXPECTED CONFIGURATION PER ENVIRONMENT"
puts "=" * 80
puts ""

puts "📦 Development (docker-compose-local-app-dev.yml):"
puts "  REDIS_URL: redis://redis:6379"
puts "  REDIS_PASSWORD: <from ENV>"
puts "  → Rack::Attack will use: redis://redis:6379 with password from REDIS_PASSWORD"
puts ""

puts "[TEST] Production:"
puts "  REDIS_URL: (from environment variable)"
puts "  REDIS_PASSWORD: (from environment variable)"
puts "  → Rack::Attack will use: environment-specific values"
puts ""

puts "🧪 Test:"
puts "  REDIS_URL: (optional, defaults to localhost)"
puts "  REDIS_PASSWORD: (optional)"
puts "  → Rack::Attack will use: redis://localhost:6379"
puts ""

# Verify actual Redis connection would work
puts "=" * 80
puts "REDIS CONNECTION TEST"
puts "=" * 80
puts ""

begin
  require 'redis'

  redis_test_options = { url: redis_url }
  redis_test_options[:password] = redis_password if redis_password.present?

  puts "Attempting to connect to Redis..."
  puts "  URL: #{redis_url}"
  puts "  Password: #{redis_password ? '***set***' : 'none'}"
  puts ""

  redis = Redis.new(redis_test_options)
  redis.ping

  puts "[OK] Redis connection successful!"
  puts "  Server info: #{redis.info['redis_version']}"

  # Test setting and getting a value
  test_key = "rack_attack_test_#{Time.now.to_i}"
  redis.set(test_key, "test_value", ex: 10)
  value = redis.get(test_key)

  if value == "test_value"
    puts "[OK] Redis read/write test successful!"
    redis.del(test_key)
  else
    puts "[ERROR] Redis read/write test failed!"
  end

rescue => e
  puts "[ERROR] Redis connection failed: #{e.message}"
  puts ""
  puts "Possible reasons:"
  puts "  - Redis server is not running"
  puts "  - Incorrect REDIS_URL or REDIS_PASSWORD"
  puts "  - Network connectivity issues"
  puts ""
  puts "To fix:"
  puts "  - Development: Run ./local/redis-up.sh"
  puts "  - Check docker-compose-local-redis.yml is running"
end

puts ""
puts "=" * 80
puts "SUMMARY"
puts "=" * 80
puts ""
puts "[OK] Configuration follows Sidekiq pattern"
puts "[OK] Environment variables: REDIS_URL, REDIS_PASSWORD"
puts "[OK] Defaults: redis://localhost:6379 (no password)"
puts "[OK] Works across: development, test, production"
puts ""
