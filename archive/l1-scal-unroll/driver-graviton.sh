#!/bin/bash
# Copyright 2026 Scott Friedman
# SPDX-License-Identifier: Apache-2.0
#
# #210 stage B: main (O = d49ae6b, one-vector neonScal) against branch exp-scal-unroll (N, 4-vector), stock
# go1.27.4, on the judged Graviton sizes: V1 c7g.16xlarge, V2 c8g.48xlarge, V3 c9g.48xlarge. BenchmarkL1
# {Sdot,Saxpy,Sscal,Sasum,Snrm,Isamax} at n=65536 and 1048576 (the judged L1 tier), 1T on core 2, 4
# -randlayout seeds x -test.count=3 per arm, arms alternating. The bench filter is the one positive-
# controlled on pollux (archive/l1-scal-unroll/prereg.md). Predictions: prereg.md, "stage B" section.
set -uo pipefail
cd /Users/scttfrdmn/src/keel
SELF="archive/l1-scal-unroll/driver-graviton.sh"
[[ "$(git rev-parse HEAD)" == "$(git log -1 --format=%H -- "$SELF")" ]] || { echo "!! HEAD is not the commit that froze this driver; refusing"; exit 2; }
[[ -z "$(git status --porcelain)" ]] || { echo "!! tree DIRTY; refusing"; exit 2; }
export AWS_PROFILE=aws AWS_REGION=us-east-1 KEEL_FLEET_MARKET=on-demand KEEL_FLEET_TTL=2h GOTOOLCHAIN=go1.27.4
export KEEL_FLEET="gvt3:c7g.16xlarge:Neoverse-V1
gvt4:c8g.48xlarge:Neoverse-V2
gvt5:c9g.48xlarge:Neoverse-V3"
HOSTS="keel-gvt3 keel-gvt4 keel-gvt5" D=~/.xtmp/scalB OLD=d49ae6b
mkdir -p $D && rm -rf $D/*.test $D/*.txt $D/*.rows $D/old
git worktree add -q --detach $D/old $OLD || exit 1
for s in 1 2 3 4; do
  (cd $D/old && GOOS=linux GOARCH=arm64 GOEXPERIMENT=simd go test -c -ldflags="-randlayout=$s" -o $D/O-s$s.test ./bench/) || exit 1
  GOOS=linux GOARCH=arm64 GOEXPERIMENT=simd go test -c -ldflags="-randlayout=$s" -o $D/N-s$s.test ./bench/ || exit 1
done
git worktree remove --force $D/old
echo "== built $(date -u +%T) N=$(git rev-parse --short HEAD) O=$OLD, $(go version | cut -d' ' -f3)"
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
P='^BenchmarkL1(Sdot|Saxpy|Sscal|Sasum|Snrm2|Isamax)$/^n=(65536|1048576)$'
host() {
  local h=$1 s a o n
  echo "== $h read-back"; timeout 120 ssh -o BatchMode=yes $h 'grep -m1 "CPU part" /proc/cpuinfo; nproc; uptime' 2>&1
  timeout 900 scp -q -o BatchMode=yes $D/*.test $h: || { echo "!! $h scp failed"; return; }
  for s in 1 2 3 4; do
    if [ $((s % 2)) = 1 ]; then o="O N"; else o="N O"; fi
    for a in $o; do
      n=$(timeout 1800 ssh -o BatchMode=yes $h "taskset -c 2 ./$a-s$s.test -test.run XXX -test.bench '$P' -test.benchtime 1s -test.count 3" 2>&1 | grep -E '^Benchmark' | sed "s/^/$h $a s$s /" | tee -a $D/$h.rows | wc -l | tr -d ' ')
      if [ $s = 1 ] && [ "$n" -lt 36 ]; then echo "!! $h seed 1 arm $a produced $n rows, want 36; stopping this host"; return; fi
    done
  done
}
for h in $HOSTS; do host $h > $D/$h.txt 2>&1 & done; wait
cat $D/keel-*.txt $D/keel-*.rows 2>/dev/null
echo "== done $(date -u +%T)"
