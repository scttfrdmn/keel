#!/bin/bash
# Copyright 2026 Scott Friedman
# SPDX-License-Identifier: Apache-2.0
#
# #210, V1's kernel-share FAIL: is the NEON FO peak (the arm64 denominator) placement-sensitive?
# Exploration on 4xlarge Gravitons: V1 c7g, V2 c8g, V3 c9g. One tree, 13 bench binaries: the default
# layout under go1.27.4, .3, .0 (what provisioning installs on the hosts) and .5 (the dev host's go
# since 2026-12-08), and go1.27.4 -randlayout seeds 1..9. Each binary runs
# BenchmarkPeak/neon + BenchmarkFMAFamily/f32 (4 rows) and BenchmarkKernel {5x16-pb,7x12-pb}/neon/
# kc=128 (2 rows), count 3, pinned to core 2. Two passes, the second in reverse order, so host drift
# and layout separate. Both filters were positive-controlled on the dev host (prereg.md).
set -uo pipefail
cd /Users/scttfrdmn/src/keel
SELF="archive/fo-layout/driver.sh"
[[ "$(git rev-parse HEAD)" == "$(git log -1 --format=%H -- "$SELF")" ]] || { echo "!! HEAD is not the commit that froze this driver; refusing"; exit 2; }
[[ -z "$(git status --porcelain)" ]] || { echo "!! tree DIRTY; refusing"; exit 2; }
export AWS_PROFILE=aws AWS_REGION=us-east-1 KEEL_FLEET_MARKET=on-demand KEEL_FLEET_TTL=2h
export KEEL_FLEET="gvt3:c7g.4xlarge:Neoverse-V1
gvt4:c8g.4xlarge:Neoverse-V2
gvt5:c9g.4xlarge:Neoverse-V3"
HOSTS="keel-gvt3 keel-gvt4 keel-gvt5" D=~/.xtmp/folayout
mkdir -p $D && rm -f $D/*.test $D/*.txt $D/*.rows
BINS="d4 d3 d0 d5 s1 s2 s3 s4 s5 s6 s7 s8 s9" BINR="s9 s8 s7 s6 s5 s4 s3 s2 s1 d5 d0 d3 d4"
b() { GOOS=linux GOARCH=arm64 GOEXPERIMENT=simd GOTOOLCHAIN=$1 go test -c "${@:3}" -o $D/$2.test ./bench/; }
b go1.27.4 d4 || exit 1
b go1.27.3 d3 || exit 1
b go1.27.0 d0 || exit 1
b go1.27.5 d5 || exit 1
for s in 1 2 3 4 5 6 7 8 9; do b go1.27.4 s$s -ldflags="-randlayout=$s" || exit 1; done
echo "== built $(date -u +%T) rev=$(git rev-parse --short HEAD)"; for x in $BINS; do echo "   $x $(go version $D/$x.test | cut -d' ' -f2)"; done
TORN=0
teardown() {
  [ "$TORN" = 1 ] && return; TORN=1
  echo "== TEARDOWN $(date -u +%T)"
  timeout 900 scripts/aws-fleet.sh down || echo "!! 'down' FAILED"
  local inv; inv="$(timeout 300 spawn list --state running --output json 2>/dev/null || true)"
  if ! jq -e 'type == "array"' >/dev/null 2>&1 <<<"$inv"; then echo "!! COULD NOT READ 'spawn list': fleet state UNKNOWN, assume BILLING"
  elif jq -e 'any(.[]; .name | startswith("keel-"))' >/dev/null <<<"$inv"; then echo "!! A keel- INSTANCE IS STILL BILLING"
  else echo "   no keel- instance running — fleet is down"; fi
}
trap teardown EXIT; trap 'teardown; exit 143' INT TERM HUP
echo "== launch $(date -u +%T)"; timeout 3600 scripts/aws-fleet.sh up || exit 1
PA='^(BenchmarkPeak|BenchmarkFMAFamily)$/^(neon|f32)$'
PK='^BenchmarkKernel$/^(5x16-pb|7x12-pb)$/^neon$/^kc=128$'
host() {
  local h=$1 p x n order
  echo "== $h read-back"; timeout 120 ssh -o BatchMode=yes $h 'grep -m1 "CPU part" /proc/cpuinfo; nproc; uptime' 2>&1
  timeout 900 scp -q -o BatchMode=yes $D/*.test $h: || { echo "!! $h scp failed"; return; }
  for p in 1 2; do
    if [ $p = 1 ]; then order=$BINS; else order=$BINR; fi
    for x in $order; do
      n=$(timeout 900 ssh -o BatchMode=yes $h "taskset -c 2 ./$x.test -test.run XXX -test.bench '$PA' -test.benchtime 1s -test.count 3; taskset -c 2 ./$x.test -test.run XXX -test.bench '$PK' -test.benchtime 1s -test.count 3" 2>&1 | grep -E '^Benchmark' | sed "s/^/$h p$p $x /" | tee -a $D/$h.rows | wc -l | tr -d ' ')
      if [ "$n" -lt 18 ]; then echo "!! $h pass $p binary $x produced $n rows, want 18; stopping this host"; return; fi
    done
  done
}
for h in $HOSTS; do host $h > $D/$h.txt 2>&1 & done; wait
cat $D/keel-*.txt $D/keel-*.rows 2>/dev/null
echo "== done $(date -u +%T)"
