<!-- Copyright 2026 Scott Friedman -->
<!-- SPDX-License-Identifier: Apache-2.0 -->

# Does an FO member unrolled 2× read the high mode at both 32-byte phases? Predictions (#210)

**Why.** Scott ruled (a) on #210 (2026-12-20): make the arm64 ceiling placement-robust.
`archive/fo-layout/` found the canonical member's rate on Neoverse V1 follows its loop's 32-byte
phase:
- the loop is at entry+0x114 and is 96 bytes;
- a start at 4 mod 32 reads 80.5–80.8 GFLOP/s, and a start at 20 mod 32 reads 78.2;
- the split was perfect in 13 of 13 binaries.

For Sscal, unrolling removed the same class of sensitivity (T31). This step tests whether it does
the same here, before anything is promoted.

**The member.** `fo2` is in both families, on branch `exp-fo-unroll`.
- `neonPeakTileU2` and `neonPeakTileU2D` are `neonPeakTile`/`neonPeakTileD` with the K-loop body
  duplicated by text transform, plus the odd K-step after the loop.
- spill-audit `-mode nomemory`: 42 instructions for 36 FMAs (1.17 per FMA, against FO's 1.33), no
  memory, no copies. The loop also starts at entry+276.
- `TestPeakFamilyWitness` holds `fo2` to the exact witness at counts straddling `peakChunk`. A
  mutation that drops the odd step fails it (`Run(1) = 684, want 756`), and the code was restored.
- `fo` stays canonical, and nothing on `main` changes.

**Apparatus.** `driver.sh` is `archive/fo-layout/driver.sh` with this branch's tree and these
filters:
- `BenchmarkPeak/neon` and `BenchmarkFMAFamily/{f32,f64}/{fo,x44,shared,fo2}`, 9 rows;
- `BenchmarkKernel/5x16-pb/neon/kc=128`, 1 row, as the flat control;
- 30 rows per binary per pass, positive-controlled on the dev host.

It runs the same 13 binaries on the same 4xlarge V1/V2/V3. Adding `fo2` changes every binary's
layout, so each function's loop phase is read from that binary's own objdump after the run.

**Predictions.** "High mode" means fo-layout's 80.5–80.8 for float32, and half that, 40.25–40.4,
for float64. Every phase claim needs at least 2 binaries at that phase; a phase with fewer is
unmeasured, not passed.
1. **Replication.** `fo` on V1 is bimodal again, and its mode follows its own loop phase: high at
   4 mod 32, 78.2 at 20.
2. **The promotion criterion.** On V1, `fo2` reads at least 80.5 at both loop phases, and its spread
   across all 13 binaries is 0.5% or less.
3. **No regression elsewhere.** On V2 and V3, `fo2` is within 0.5% of `fo` in every binary.
4. **Float64, swept for the first time.**
   - `fo` (`neonPeakFOD`) on V1 is bimodal like float32's, at about 39.1 and 40.35, following its own
     loop phase.
   - `fo2` reads at least 40.25 at both phases.
   - On V2 and V3, `fo2` is within 0.5% of `fo`.
5. **Control.** The 5x16-pb kernel's spread on each host is 0.5% or less.

**What each outcome decides.**
- **Predictions 2, 3 and 4's `fo2` clauses all hold:** `fo2` is proposed as canonical for both
  elements, on `main` with a gate-p2/p3 audit entry. Then the judged arm64 pair re-registers the
  baselines and re-derives the rows.
- **Prediction 2 fails:** unrolling does not remove the sensitivity, and the fallback is ruling
  (b).
- **Prediction 3 fails** (`fo2` drops on V2/V3): `fo2` cannot be canonical as it stands, and that
  is reported.
