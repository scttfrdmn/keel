#!/usr/bin/env bash
# Copyright 2026 Scott Friedman
# SPDX-License-Identifier: Apache-2.0
#
# gate-p5 at float64 on the three amd64 README hosts, era f64init, after the balanced ic
# partition (#206, 64073d7) reached float64 through tools/f64gen (#209). Judged r1 and r2 on one
# frozen tree, with arm64's first judged fomax/fomax64 run (archive/p5-arm64-fomax/, r3) between
# them. Predictions: prereg.md, committed with this file, before launch.
#
# Copied from archive/p5-f64/driver-frozen.sh's amd64 judged arm (fleet, TTL, rate, OpenBLAS
# default, the fail-closed teardown). What differs:
# - GOTOOLCHAIN is pinned to go1.27.5, the toolchain the arm64 fomax runs used. f64init ran
#   go1.27.3, and #118's ruling keeps a patch release inside an era.
# - gate-p2 runs first. Its maximality check (#211, point against point since e38e424) has not
#   run on judged amd64 hardware, and its nearest archived reading is Zen 5's 100.6%.
#
#   driver.sh TAG   TAG labels the run (r1 or r2).
set -euo pipefail
cd "$(dirname "$0")/../.."

TAG="${1:?usage: driver.sh TAG -- TAG labels the run}"

say() { printf '\n========== %s  (%s) ==========\n' "$*" "$(date -u +%H:%M:%SZ)"; }

export AWS_PROFILE=aws AWS_REGION=us-east-1 KEEL_FLEET_MARKET=on-demand KEEL_FLEET_TTL=5h
export KEEL_GOARCH=amd64 KEEL_ELEM=f64 GOTOOLCHAIN=go1.27.5
export KEEL_FLEET="skx:c5n.18xlarge:Intel Skylake-SP
zen4:c7a.48xlarge:AMD EPYC Genoa
zen5:c8a.48xlarge:AMD EPYC Turin"
RATE="24.09"

# HEAD must be the commit that added this driver: a driver cannot name its own hash, so it
# checks that nothing has landed since it was committed.
SELF="archive/p5-f64-balanced/driver.sh"
[[ "$(git rev-parse HEAD)" == "$(git log -1 --format=%H -- "$SELF")" ]] || { echo "!! HEAD is not the commit that froze this driver; refusing"; exit 2; }
[[ -z "$(git status --porcelain)" ]] || { echo "!! tree DIRTY; refusing"; exit 2; }
ERA="$(bash -c 'source scripts/gate-lib.sh; era_current scripts/measurement-eras-f64.tsv amd64')"
[[ "$ERA" == f64init ]] || { echo "!! amd64 resolves float64 era '$ERA', not f64init; refusing"; exit 2; }
[[ "$(go version)" == *"go1.27.5 "* ]] || { echo "!! go is '$(go version)', not go1.27.5; refusing"; exit 2; }

TORN=0
teardown() {
  local rc=$?
  [[ "$TORN" -eq 0 ]] || return 0
  TORN=1
  say "TEARDOWN (driver rc=$rc) — \$$RATE/hr"
  timeout 900 scripts/aws-fleet.sh down || echo "!! 'down' FAILED — read 'spawn list' below"
  say "teardown verification — the LAUNCHER's own list"
  # An unreadable inventory is UNKNOWN, never "down" (#201).
  local inv
  inv="$(timeout 300 spawn list --state running --output json 2>/dev/null || true)"
  if ! jq -e 'type == "array"' >/dev/null 2>&1 <<<"$inv"; then
    echo "!! COULD NOT READ 'spawn list': fleet state UNKNOWN, assume it is BILLING. Check by hand."
  elif jq -e 'any(.[]; .name | startswith("keel-"))' >/dev/null <<<"$inv"; then
    echo "!! A keel- INSTANCE IS STILL RUNNING AND BILLING. Terminate it by hand."
  else
    echo "   no keel- instance in 'spawn list --state running' — fleet is down"
  fi
}
trap teardown EXIT
trap 'teardown; exit 143' INT TERM HUP

say "preflight (amd64 float64, tier=judged, tag=$TAG, TTL=$KEEL_FLEET_TTL, rate=\$$RATE/hr)"
echo "   HEAD=$(git rev-parse --short HEAD), tree clean, KEEL_GOARCH=$KEEL_GOARCH, KEEL_ELEM=$KEEL_ELEM, OpenBLAS ${KEEL_OPENBLAS_VERSION:-default}, $(go version), era: $ERA"
say "co-tenant census at launch"
timeout 300 spawn list --state running 2>&1 | sed 's/^/   /' || true
say "launch"
timeout 3600 scripts/aws-fleet.sh up
timeout 600 scripts/aws-fleet.sh status || true
say "provision"
timeout 10800 scripts/provision-openblas.sh --yes
set +e
# Its exit is recorded and does not stop gate-p5, as in archive/p5-arm64-fomax/driver.sh.
say "gate-p2 (amd64 float64) — the maximality witness"
KEEL_ARCH=amd64 timeout 5400 scripts/gate-p2.sh
say "gate-p2 exited $?"
say "gate-p5 (amd64 float64, era $ERA, tier judged) — product is the archive"
timeout 21600 scripts/gate-p5.sh
GATE_RC=$?
set -e
say "gate-p5 exited $GATE_RC"
exit "$GATE_RC"
