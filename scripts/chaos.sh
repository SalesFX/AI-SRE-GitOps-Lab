#!/usr/bin/env bash
# Chaos testing script — generates error and latency traffic for Grafana demo.
# Usage: ./scripts/chaos.sh [--host demo.local] [--rounds 20]
set -euo pipefail

HOST="demo.local"
ROUNDS=20

while [[ $# -gt 0 ]]; do
  case $1 in
    --host)   HOST="$2";   shift 2 ;;
    --rounds) ROUNDS="$2"; shift 2 ;;
    *) echo "Unknown option: $1"; exit 1 ;;
  esac
done

BASE_URL="http://${HOST}"

echo "[chaos] Targeting $BASE_URL for $ROUNDS rounds"
echo "[chaos] Watch Grafana dashboard at http://localhost:3000"
echo ""

for i in $(seq 1 "$ROUNDS"); do
  echo -n "[round $i] "

  # Normal traffic
  curl -sf -H "Host: $HOST" "$BASE_URL/" -o /dev/null && echo -n "/ "

  # Inject error
  curl -sf -H "Host: $HOST" "$BASE_URL/error" -o /dev/null || echo -n "/error(500) "

  # Inject latency (random 1-3s)
  DELAY=$((RANDOM % 3 + 1))
  curl -sf -H "Host: $HOST" "$BASE_URL/slow?delay=$DELAY" -o /dev/null && echo -n "/slow(${DELAY}s) "

  echo ""
  sleep 1
done

echo ""
echo "[chaos] Done. Check Grafana for error rate and P95 latency spikes."
