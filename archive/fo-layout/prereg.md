<!-- Copyright 2026 Scott Friedman -->
<!-- SPDX-License-Identifier: Apache-2.0 -->

# Is the NEON FO peak placement-sensitive? Predictions (#210)

**Why.** The arm64 pair at `2eed9f7` failed gate-p3 on V1's 5x16-pb kernel share: 83.6% against a
bar of 83.7% (`archive/p5-arm64-scal/prereg.md`, Result). The kernel did not move, but the
denominator did. In that one run on one V1 host, `BenchmarkPeak/neon` (`neonPeakFO`, #198's
canonical ceiling member) read 80.7 GFLOP/s in the go1.27.4 binaries and 78.2 in the go1.27.0
binary. The founding runs read 78.19 everywhere. go1.27.4 already moved the Sscal loop across a
32-byte fetch-block boundary (T31). The question is whether the ceiling loop is placement-sensitive
too, because if it is, every arm64 percent-of-peak carries a layout term.

**Apparatus.** `driver.sh`, on 4xlarge V1, V2 and V3. It runs 13 bench binaries from one tree:
- the default layout under four toolchains: go1.27.4 (`d4`), go1.27.3 (`d3`), go1.27.0 (`d0`,
  the version provisioning installs on hosts) and go1.27.5 (`d5`, the dev host's since 2026-12-08);
- go1.27.4 with `-randlayout` seeds 1–9.

Each binary measures `BenchmarkPeak/neon`, `BenchmarkFMAFamily/f32/{fo,x44,shared}` and
`BenchmarkKernel/{5x16-pb,7x12-pb}/neon/kc=128`, at count 3, pinned to core 2. Two passes run, the
second in reverse order. The filters were positive-controlled first:
- a single four-level filter silently dropped the two-level `BenchmarkPeak/neon` (a partial match
  runs only to find sub-benchmarks), so the driver uses two filters;
- the exact remote command gave 18 rows from a go1.27.5 binary on pollux's `build` queue
  (unmeasured).

`d0` is cross-built without cgo, so it is not the on-host cgo binary the gate read, only the same
toolchain.

**Predictions.** Each is stated as a ratio or a mode, not an absolute, because these are 4xlarge
hosts and the gate's were 16xlarge or 48xlarge.
1. **V1's FO peak is bimodal across the 13 binaries.** The two modes are about 3.2% apart, as
   78.2 and 80.7 are. `d4` is in the high mode. `d3` is in the low mode, as the founding runs' go1.27.3
   binaries were. `BenchmarkPeak/neon` and `Family/fo` agree within 0.3% in every binary, since
   they run the same loop.
2. **V1's 5x16-pb kernel is layout-insensitive.** Its spread across all 13 binaries is 1% or less.
   This is the claim that the gate-p3 FAIL is purely a denominator effect.
3. **V2's FO peak is unimodal.** Its spread across all 13 binaries is 0.5% or less. Its three
   binaries in `2eed9f7` read 84.4–84.5, and the founding runs agreed.
4. **V3 has no prediction.** It is a stated unknown, reported either way.
5. **x44 and shared stay below 60% of FO on V1 in every binary**, so the family maximum is FO's
   wherever FO lands. `archive/neon-raw/` found every counter loop on V1 at 2.0 FMA/cycle.
6. **7x12-pb has no prediction** on any host.

**What each outcome decides.** If prediction 1 holds, the V1 kernel-share baseline (86.25%) was
registered against FO's low mode, and the arm64 denominator carries a layout term. Whether to make
FO placement-robust or re-register against a stated mode is Scott's ruling, not this sweep's.
If prediction 1 fails because V1 is unimodal across seeds but `d0`/`d3` differ from `d4`, then the
effect is a toolchain effect, not a layout one, and is reported as that. If prediction 2 fails, the
FAIL was not purely the denominator, and the V1 diagnosis in `p5-arm64-scal` is reopened.
