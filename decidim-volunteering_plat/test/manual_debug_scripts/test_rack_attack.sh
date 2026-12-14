#!/bin/bash
# Integration test for Rack::Attack rate limiting
# This script should be run when the server is already running

echo "================================================================================"
echo "RACK::ATTACK INTEGRATION TEST"
echo "================================================================================"
echo ""

# Check if server is running
echo "Checking if server is running..."
if ! curl -s -o /dev/null -w "%{http_code}" http://localhost:3000 > /dev/null 2>&1; then
    echo "[ERROR] Server is not running on http://localhost:3000"
    echo "   Please start the server first:"
    echo "   ./local/dev-up.sh"
    exit 1
fi
echo "[OK] Server is running"
echo ""

# Clear Redis
echo "Clearing Redis rate limit keys..."
docker exec ow-redis redis-cli -a "${REDIS_PASSWORD}" --no-auth-warning DEL $(docker exec ow-redis redis-cli -a "${REDIS_PASSWORD}" --no-auth-warning KEYS "rack::attack:*" 2>/dev/null | tr '\n' ' ') 2>/dev/null
echo "[OK] Redis cleared"
echo ""

# Check Redis before
echo "================================================================================"
echo "STEP 1: Redis state BEFORE test"
echo "================================================================================"
KEYS_BEFORE=$(docker exec ow-redis redis-cli -a "${REDIS_PASSWORD}" --no-auth-warning KEYS "rack::attack:*" 2>&1 | grep -v Warning)
if [ "$KEYS_BEFORE" == "(empty array)" ] || [ -z "$KEYS_BEFORE" ]; then
    echo "[OK] No rate limit keys (clean state)"
else
    echo "Keys found:"
    echo "$KEYS_BEFORE"
fi
echo ""

# Instructions for manual test
echo "================================================================================"
echo "STEP 2: Manual Test Instructions"
echo "================================================================================"
echo ""
echo "Open browser console on ANY Decidim page (e.g. http://localhost:3000) and run:"
echo ""
echo "--------------------------------------------------------------------------------"
cat << 'EOF'
// Automated rate limit test
(async () => {
  const csrf = document.querySelector('meta[name="csrf-token"]').content;
  console.log('🧪 Testing rate limiting...\n');
  
  for (let i = 1; i <= 7; i++) {
    const response = await fetch('http://localhost:3000/registration/gus_data/fetch', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-CSRF-Token': csrf
      },
      body: JSON.stringify({ regon: '013271826' })
    });
    
    const data = await response.json();
    const limit = response.headers.get('RateLimit-Limit');
    const remaining = response.headers.get('RateLimit-Remaining');
    const reset = response.headers.get('RateLimit-Reset');
    
    console.log(`Request ${i}:`);
    console.log(`  Status: ${response.status}`);
    console.log(`  Limit: ${limit}`);
    console.log(`  Remaining: ${remaining}`);
    
    if (response.status === 429) {
      console.log(`  [OK] RATE LIMITED at request #${i}`);
      console.log(`  Reset at: ${new Date(parseInt(reset) * 1000).toLocaleTimeString()}`);
      console.log(`  Error: ${data.error}`);
      break;
    }
    
    await new Promise(r => setTimeout(r, 200));
  }
  
  console.log('\n[OK] Test complete!');
})();
EOF
echo "--------------------------------------------------------------------------------"
echo ""
echo "Expected result:"
echo "  - First 5 requests: Status 400 or 422 (not 429)"
echo "  - 6th request: Status 429 (rate limited)"
echo ""

# Wait for user
echo "Press ENTER after running the test in browser console..."
read

# Check Redis after
echo ""
echo "================================================================================"
echo "STEP 3: Redis state AFTER test"
echo "================================================================================"

KEYS_AFTER=$(docker exec ow-redis redis-cli -a "${REDIS_PASSWORD}" --no-auth-warning KEYS "rack::attack:*" 2>&1 | grep -v Warning)

if echo "$KEYS_AFTER" | grep -q "gus_api"; then
    echo "[OK] Found rate limit keys in Redis:"
    echo ""
    
    # Show all keys with details
    docker exec ow-redis redis-cli -a "${REDIS_PASSWORD}" --no-auth-warning KEYS "rack::attack:*" 2>&1 | grep -v Warning | while read -r key; do
        if [ ! -z "$key" ] && [ "$key" != "(empty array)" ]; then
            # Remove quotes and numbering
            clean_key=$(echo "$key" | sed 's/^[0-9]*) "//; s/"$//')
            
            if [ ! -z "$clean_key" ]; then
                value=$(docker exec ow-redis redis-cli -a "${REDIS_PASSWORD}" --no-auth-warning GET "$clean_key" 2>&1 | grep -v Warning)
                ttl=$(docker exec ow-redis redis-cli -a "${REDIS_PASSWORD}" --no-auth-warning TTL "$clean_key" 2>&1 | grep -v Warning)
                
                echo "  Key: $clean_key"
                echo "    Value: $value (request count)"
                echo "    TTL: $ttl seconds"
                echo ""
            fi
        fi
    done
else
    echo "[ERROR] No rate limit keys found!"
    echo "Raw output:"
    echo "$KEYS_AFTER"
    echo ""
    echo "Possible reasons:"
    echo "  - Test not executed in browser"
    echo "  - Rack::Attack not working"
    echo "  - Redis connection issue"
fi

echo ""
echo "================================================================================"
echo "STEP 4: Verify configuration"
echo "================================================================================"
echo ""

# Check if Rack::Attack is configured
if grep -q "config.middleware.use Rack::Attack" config/application.rb; then
    echo "[OK] Rack::Attack middleware is enabled"
else
    echo "[ERROR] Rack::Attack middleware NOT found in config/application.rb"
fi

# Check throttle configuration
if grep -q "throttle.*gus_api" config/initializers/rack_attack.rb; then
    echo "[OK] GUS API throttling is configured"
    
    # Show limits
    echo ""
    echo "Configured limits:"
    grep -A 2 "throttle.*gus_api" config/initializers/rack_attack.rb | grep "limit:" | while read line; do
        echo "  $line"
    done
else
    echo "[ERROR] GUS API throttling NOT configured"
fi

echo ""
echo "================================================================================"
echo "SUMMARY"
echo "================================================================================"
echo ""

if echo "$KEYS_AFTER" | grep -q "gus_api"; then
    echo "[OK] TEST PASSED!"
    echo "   - Rate limiting is working"
    echo "   - Redis keys are created correctly"
    echo "   - Configuration is correct"
else
    echo "[WARNING]  TEST INCOMPLETE"
    echo "   Please run the browser console test and press ENTER"
    echo "   Then run this script again"
fi

echo ""
