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

## Result (2026-12-20, `f9c66b0`, 4xlarge V1/V2/V3, 1404 rows, fleet verified down)

`tables.txt` has every cell; `loop-phase.txt` has the alignments.

1. **Holds.** V1's FO peak is bimodal: 8 binaries read 80.5–80.8 and 5 read 78.2, a 3.3% gap. `d4`
   is high and `d3` low, as predicted. `BenchmarkPeak/neon` and `Family/fo` agree within 0.3% in
   12 of 13 binaries; `s5` misses that clause at 0.33%.
   - **The mode follows the FMA loop's 32-byte phase, in 13 of 13 binaries.** The loop sits at
     entry+0x114 and is 96 bytes long in every build. A start at 4 mod 32 gives the high mode, and a
     start at 20 mod 32 gives the low one. An 8/5 split would separate perfectly by chance 1 time in
     1287. This is T31's class, the one that broke Sscal.
   - **It is not a toolchain effect.** The cross-built `d0` (go1.27.0) reads high, while the gate's
     on-host go1.27.0 cgo binary read low. **`d5` (go1.27.5, the dev host's go) reads low**, so the
     next judged V1 run built by default would pass V1's kernel share by layout.
2. **Holds.** V1's 5x16-pb kernel spread is 0.22% (67.45–67.60), so the `2eed9f7` FAIL was the
   denominator alone.
3. **Holds.** V2's FO spread is 0.13%. It reads 87.6 on c8g.4xlarge against 84.4–84.5 on the
   judged c8g.48xlarge. That is a size effect, outside this sweep's question and reported only.
4. V3's FO spread is 0.05% (103.30–103.35).
5. **Holds.** V1's x44 and shared read 41.4, 51–53% of FO, in every binary. On V2/V3 the
   non-canonical members are layout-sensitive (shared 3.4–4.1%, V3 x44 2.0%), but they stay
   11–28% below FO.
6. 7x12-pb is flat (≤0.12%) except V1 `s9`, whose median is 65.11 [63.4–66.7], a single-cell drop.

**What it means.** #198's rule is that a ceiling is at least every FMA rate a family member has
achieved. FO achieves 80.7 on V1 in 8 of 13 layouts, so a V1 denominator read in the low mode is
under-read by 3.3%.
- **The 9 float32 Neoverse-V1 README rows** divide by 78.15 / 625.2, which is the low mode.
- **The V1 kernel-share baseline** (86.25%, era famax) was registered in the low mode too.
- The V1 float64 denominator (39.06) was not swept; it is unmeasured whether `neonPeakFOD` has the
  same modes.

The remedy is Scott's ruling (#210).
