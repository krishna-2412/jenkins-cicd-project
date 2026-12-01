#!/usr/bin/env bash
# Usage: smoke_test.sh <url>
# Passes if the page loads and contains "CI/CD Demo". Retries for ~20 seconds.

URL="${1:-http://localhost:8081}"

for i in $(seq 1 10); do
    if curl -fs "$URL" | grep -q "CI/CD Demo"; then
        echo "SMOKE TEST PASSED: $URL"
        exit 0
    fi
    echo "Attempt $i: not ready yet, retrying..."
    sleep 2
done

echo "SMOKE TEST FAILED: $URL"
exit 1
