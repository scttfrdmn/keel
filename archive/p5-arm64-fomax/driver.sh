#!/usr/bin/env bash
# Copyright 2026 Scott Friedman
# SPDX-License-Identifier: Apache-2.0
#
# gate-p5 runs for the founding pair of arm64 eras fomax (float32) and fomax64 (float64). Both
# use the raced fo/fo2 ceiling (#210 ruling (d), 94cc629). Predictions are in prereg.md.
#
# One file covers the three fleets the last pairs used. Fleets, TTLs, OpenBLAS pins and the
# fail-closed teardown are copied from:
#   f32-v1v2  archive/p5-arm64-scal/driver-arm64.sh   V1 + V2, OpenBLAS default pin
#   f32-v3    archive/p5-arm64-scal/driver-c9g.sh     V3, OpenBLAS v0.3.34 (#196)
#   f64       archive/p5-f64/driver-frozen.sh arm64   V1 + V2 + V3, OpenBLAS v0.3.34
# What differs: the era checks, and GOTOOLCHAIN is pinned so r1 and r2 build with one compiler.
#
#   driver.sh RUN TIER TAG   RUN is f32-v1v2, f32-v3 or f64. TIER is explore (4xlarge, the
#                            whole path, no verdict) or judged. TAG labels the run.
# Re-frozen for judged r1, after the exploration pass at 193ce36 (prereg.md); SELF below requires it.
# Re-frozen for the r1 re-run, TAG r1b, under the 1% race margin of 0da617b (prereg.md).
# Re-frozen for r2, the second draw, after the r1b result (prereg.md).
# Re-frozen for r3, the first run judged against the landed rows, chained with the amd64 float64
# pair of archive/p5-f64-balanced/ on one tree (prereg.md).
set -euo pipefail
cd "$(dirname "$0")/../.."

RUN="${1:?usage: driver.sh RUN TIER TAG -- RUN is f32-v1v2, f32-v3 or f64}"
TIER="${2:?usage: driver.sh RUN TIER TAG -- TIER is explore or judged}"
TAG="${3:?usage: driver.sh RUN TIER TAG -- TAG labels the run}"

say() { printf '\n========== %s  (%s) ==========\n' "$*" "$(date -u +%H:%M:%SZ)"; }

export AWS_PROFILE=aws AWS_REGION=us-east-1 KEEL_FLEET_MARKET=on-demand KEEL_FLEET_TTL=4h
export KEEL_GOARCH=arm64 GOTOOLCHAIN=go1.27.5
case "$RUN/$TIER" in
f32-v1v2/explore) KEEL_FLEET="gvt3:c7g.4xlarge:Neoverse-V1
gvt4:c8g.4xlarge:Neoverse-V2"; RATE="1.27" ;;
f32-v1v2/judged) KEEL_FLEET="gvt3:c7g.16xlarge:Neoverse-V1
gvt4:c8g.48xlarge:Neoverse-V2"; RATE="10.35" ;;
f32-v3/explore) KEEL_FLEET="gvt5:c9g.4xlarge:Neoverse-V3"; RATE="0.70" ;;
f32-v3/judged) KEEL_FLEET="gvt5:c9g.48xlarge:Neoverse-V3"; RATE="8.35" ;;
f64/explore) KEEL_FLEET="gvt3:c7g.4xlarge:Neoverse-V1
gvt4:c8g.4xlarge:Neoverse-V2
gvt5:c9g.4xlarge:Neoverse-V3"; RATE="1.97" ;;
f64/judged) KEEL_FLEET="gvt3:c7g.16xlarge:Neoverse-V1
gvt4:c8g.48xlarge:Neoverse-V2
gvt5:c9g.48xlarge:Neoverse-V3"; RATE="18.70"; KEEL_FLEET_TTL=5h ;;
*) echo "!! RUN must be f32-v1v2, f32-v3 or f64 and TIER explore or judged" >&2; exit 2 ;;
esac
export KEEL_FLEET
case "$RUN" in
f32-v1v2) LEDGER=scripts/measurement-eras.tsv WANT=fomax ;;
f32-v3) LEDGER=scripts/measurement-eras.tsv WANT=fomax; export KEEL_OPENBLAS_VERSION=v0.3.34 ;;
f64) LEDGER=scripts/measurement-eras-f64.tsv WANT=fomax64; export KEEL_ELEM=f64 KEEL_OPENBLAS_VERSION=v0.3.34 ;;
esac

# HEAD must be the commit that added this driver: a driver cannot name its own hash, so it
# checks that nothing has landed since it was committed.
SELF="archive/p5-arm64-fomax/driver.sh"
[[ "$(git rev-parse HEAD)" == "$(git log -1 --format=%H -- "$SELF")" ]] || { echo "!! HEAD is not the commit that froze this driver; refusing"; exit 2; }
[[ -z "$(git status --porcelain)" ]] || { echo "!! tree DIRTY; refusing"; exit 2; }
ERA="$(bash -c "source scripts/gate-lib.sh; era_current $LEDGER arm64")"
[[ "$ERA" == "$WANT" ]] || { echo "!! arm64 resolves era '$ERA' in $LEDGER, not $WANT; refusing"; exit 2; }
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

say "preflight (arm64 $RUN, tier=$TIER, tag=$TAG, TTL=$KEEL_FLEET_TTL, rate=\$$RATE/hr)"
echo "   HEAD=$(git rev-parse --short HEAD), tree clean, KEEL_GOARCH=$KEEL_GOARCH, KEEL_ELEM=${KEEL_ELEM:-f32}, OpenBLAS ${KEEL_OPENBLAS_VERSION:-default}, $(go version), era: $ERA"
say "co-tenant census at launch"
timeout 300 spawn list --state running 2>&1 | sed 's/^/   /' || true
say "launch"
timeout 3600 scripts/aws-fleet.sh up
timeout 600 scripts/aws-fleet.sh status || true
say "provision"
timeout 10800 scripts/provision-openblas.sh --yes
set +e
# gate-p2 first, for its maximality check: the judged chain (p5 -> p4 -> p3) does not run it,
# and it is what reads both raced loops' FMAFamily rows against the neon row per host. Its
# exit is recorded and does not stop gate-p5.
say "gate-p2 (arm64 $RUN) — the maximality witness"
KEEL_ARCH=arm64 timeout 5400 scripts/gate-p2.sh
say "gate-p2 exited $?"
say "gate-p5 (arm64 $RUN, era $ERA, tier $TIER) — product is the archive"
timeout 21600 scripts/gate-p5.sh
GATE_RC=$?
set -e
say "gate-p5 exited $GATE_RC"
exit "$GATE_RC"
