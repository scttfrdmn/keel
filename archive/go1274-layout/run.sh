#!/bin/bash
cd ~/keel-scal-ab
for r in 1 2 3; do for v in go1.27.3 go1.27.4; do
  taskset -c 9 ./bench-$v.test -test.run XXX -test.bench '^BenchmarkL1Sscal$/^n=(1048576|65536)$' -test.benchtime 1s -test.count 3 2>&1 | grep -E '^Benchmark' | sed "s/^/r$r $v /"
done; done
