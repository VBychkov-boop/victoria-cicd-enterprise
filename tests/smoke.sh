#!/usr/bin/env bash
set -euo pipefail

STUDENT="${1:-victoria}"
FAILURES=0

echo "=== Smoke tests ==="

# --- Service tests ---
echo "--- Testing gitea ---"
if curl -sf http://127.0.0.1:4000 -o /dev/null; then
  echo "  OK: gitea responding on port 4000"
else
  echo "  FAIL: gitea not responding on port 4000"
  FAILURES=$((FAILURES + 1))
fi

echo "--- Testing apache ---"
if curl -sf http://127.0.0.1:4001 -o /dev/null; then
  echo "  OK: apache responding on port 4001"
else
  echo "  FAIL: apache not responding on port 4001"
  FAILURES=$((FAILURES + 1))
fi

# --- Windows VM tests ---
for vm in "${STUDENT}-win11:4002" "${STUDENT}-win2025:4004"; do
  NAME="${vm%%:*}"
  PORT="${vm##*:}"

  echo "--- Testing $NAME ---"

  # Check container is running
  STATE=$(docker inspect --format='{{.State.Status}}' "$NAME" 2>/dev/null || echo "missing")
  if [[ "$STATE" != "running" ]]; then
    echo "  FAIL: $NAME container state = $STATE"
    FAILURES=$((FAILURES + 1))
    continue
  fi
  echo "  OK: $NAME container is running"

  # RDP handshake check (port open = booting or booted, both pass)
  if timeout 5 bash -c "echo >/dev/tcp/127.0.0.1/$PORT" 2>/dev/null; then
    echo "  OK: $NAME RDP port $PORT is open"
  else
    echo "  FAIL: $NAME RDP port $PORT not reachable"
    FAILURES=$((FAILURES + 1))
  fi
done

echo "=== Smoke result: $FAILURES failure(s) ==="
exit $FAILURES
