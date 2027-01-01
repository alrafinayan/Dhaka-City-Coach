#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../game"
log=$(mktemp)
trap 'rm -f "$log"' EXIT
timeout 180 godot --headless --script ../tests/smoke.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:|CHECK FAILED' "$log"; then exit 1; fi
grep -q 'DHAKA CHECKS PASSED' "$log"
timeout 35 godot --headless --script ../tests/gestures.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'Reference cockpit layouts and steering passed' "$log"
timeout 35 godot --headless --script ../tests/recovery.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'Checkpoint and memory warning tests passed' "$log"
timeout 150 godot --headless --script ../tests/west.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'HIGHWAY PASSED' "$log"
timeout 120 godot --headless --script ../tests/garage.gd 2>&1 | tee "$log"
grep -q "GARAGE PASSED" "$log"
timeout 60 godot --headless --script ../tests/ride.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'RIDE PASSED' "$log"
timeout 150 godot --headless --script ../tests/coast.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'COAST PASSED' "$log"
timeout 100 godot --headless --script ../tests/roadside.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'ROADSIDE PASSED' "$log"
timeout 75 godot --headless --script ../tests/drivers.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'DRIVERS PASSED' "$log"
timeout 90 godot --headless --script ../tests/passing.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'PASSING PASSED' "$log"
timeout 60 godot --headless --script ../tests/courtesy.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'COURTESY PASSED' "$log"
timeout 95 godot --headless --script ../tests/features.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'FEATURES PASSED' "$log"
timeout 90 godot --headless --script ../tests/immersion.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'IMMERSION PASSED' "$log"
timeout 155 godot --headless --script ../tests/return.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'RETURN PASSED' "$log"
timeout 65 godot --headless --script ../tests/tickets.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'TICKETS PASSED' "$log"
timeout 65 godot --headless --script ../tests/delta.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'DELTA PASSED' "$log"
timeout 65 godot --headless --script ../tests/meeting.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'MEETING PASSED' "$log"
timeout 65 godot --headless --script ../tests/response.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'RESPONSE PASSED' "$log"
timeout 60 godot --headless --script ../tests/rail.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'RAIL PASSED' "$log"
timeout 50 godot --headless --script ../tests/wide.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'WIDE PASSED' "$log"
timeout 55 godot --headless --script ../tests/journey.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'JOURNEY PASSED' "$log"
timeout 65 godot --headless --script ../tests/rush.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'RUSH PASSED' "$log"
bash ../tests/devices.sh
timeout 95 godot --headless --script ../tests/update.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'MISSIONS AND RAIL PASSED' "$log"
timeout 65 godot --headless --script ../tests/patrol.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'PATROL PASSED' "$log"
timeout 90 godot --headless --script ../tests/graphics.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'GRAPHICS PASSED' "$log"
timeout 65 godot --headless --script ../tests/clearance.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'SIGN CLEARANCE PASSED' "$log"
timeout 120 godot --headless --script ../tests/interchange.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'FLYOVER PASSED' "$log"
timeout 75 godot --headless --script ../tests/monsoon.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'MONSOON PASSED' "$log"
timeout 60 godot --headless --script ../tests/radio.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'RADIO PASSED' "$log"
timeout 150 godot --headless --script ../tests/network.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'DRIVER NETWORK PASSED' "$log"
timeout 30 godot --headless --script ../tests/accounts.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'ACCOUNT SYNC PASSED' "$log"
timeout 90 godot --headless --script ../tests/impact_view.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'IMPACT VIEWS PASSED' "$log"
timeout 100 godot --headless --script ../tests/upgrade.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'CAB AND ROAD PASSED' "$log"
timeout 90 godot --headless --script ../tests/launch.gd 2>&1 | tee "$log"
if grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then exit 1; fi
grep -q 'LAUNCH PASSED' "$log"
