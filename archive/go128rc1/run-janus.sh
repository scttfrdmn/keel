#!/bin/bash
# Copyright 2026 Scott Friedman
# SPDX-License-Identifier: Apache-2.0
#
# Runs on janus inside its `measured` pueue slot, in ~/vzu, against the arm binaries prereg.md
# names. 3 passes, the arm order rotating each pass; count 3; one thread pinned to core 2. Each
# filter was positive-controlled on janus's `build` queue (26 rows per arm per count).
cd ~/vzu || exit 3
F1='^BenchmarkPackAfterKernel$'
F2='^BenchmarkKernel$/^(2x32|4x32)$/^avx512$/^kc=128$'
F3='^BenchmarkL1(Sdot|Saxpy|Sscal|Sasum)$/^n=(256|4096)$'
F4='^BenchmarkL2Par$/^Sgemv(N|T)$/^m=(64|128|256)$/^n=(64|128|256)$'
run() {
  taskset -c 2 ./$1-block.test -test.run XXX -test.bench "$F1" -test.benchtime 1s -test.count 3
  taskset -c 2 ./$1-bench.test -test.run XXX -test.bench "$F2" -test.benchtime 1s -test.count 3
  taskset -c 2 ./$1-bench.test -test.run XXX -test.bench "$F3" -test.benchtime 1s -test.count 3
  taskset -c 2 ./$1-keel.test -test.run XXX -test.cpu 1 -test.bench "$F4" -test.benchtime 1s -test.count 3
}
uname -srm; hostname -s; grep -m1 'model name' /proc/cpuinfo; cat /sys/devices/system/cpu/cpu2/cpufreq/scaling_governor 2>/dev/null
for p in 1 2 3; do
  case $p in 1) o="A0 A1 A2" ;; 2) o="A1 A2 A0" ;; 3) o="A2 A0 A1" ;; esac
  for a in $o; do
    n=$(run $a 2>&1 | grep -E '^Benchmark' | sed "s/^/p$p $a /" | tee -a rows.txt | wc -l)
    [ "$n" -ge 78 ] || { echo "!! pass $p arm $a produced $n rows, want 78"; exit 1; }
  done
done
echo "rows: $(wc -l < rows.txt)"
