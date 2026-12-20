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

## Result (run `founroll-7186e4f`, 2026-12-20)

**Run.** Started 07:14 and finished 07:41 UTC, with 780 rows per host (13 binaries × 2 passes × 30).
- The hosts read back as V1 `0xd40`, V2 `0xd4f` and V3 `0xd84`.
- Teardown printed "fleet is down", and a separate `spawn list` confirmed no `keel-` instance.
- Files: `run-7186e4f.log` and `tables.txt` (from `tabulate.py`). `loop-phase.txt` gives each tile's
  loop phase in each binary. Every tile's loop starts at entry+0x114, and `fo2`'s loop is 168 bytes.
- Every phase claim has at least 4 binaries at each phase: `fo` 9 and 4, `fo2` 8 and 5, float64 `fo`
  7 and 6, float64 `fo2` 6 and 7.

| Prediction | Verdict | Reading |
|---|---|---|
| 1. `fo` on V1 bimodal, following its phase | **failed in 1 of 13** | At 20 mod 32: 78.17–78.18 (4 of 4). At 4 mod 32: 8 of 9 in 80.5–80.8, but s1 reads 80.34. Phase 20 is enough for the low mode; phase 4 is necessary but not enough for the high one. |
| 2. `fo2` ≥ 80.5 at both phases on V1, spread ≤ 0.5% | **held** | 81.26–81.30 at both phases, spread 0.05%. This is **0.7% above `fo`'s high mode and 4.0% above its low mode.** |
| 3. `fo2` within 0.5% of `fo` on V2 and V3 | **failed on V3** | V2: +0.07 to +0.30%. V3: −3.61 to −0.10%. `fo2` reads 99.5 in 12 of 13 binaries and 103.10 only in s4; `fo` is flat at 103.10–103.20. |
| 4. float64 | **`fo` failed in 3 of 13; `fo2` held on V1, failed on V3** | V1 `fo`: 39.07–39.08 at phase 20 (6 of 6). At phase 4 it reads 40.34–40.36 in 4 of 7 and 40.14, 39.72 and 39.29 in the other three, so it is not bimodal. V1 `fo2`: 40.62–40.66 at both phases (0.10%). V2 `fo2`: +0.22 to +0.42% over `fo`. V3 `fo2`: within 0.5% only in d4. s4's six samples span 49.8–51.6, which is bistable inside one binary. |
| 5. 5x16-pb control spread ≤ 0.5% | **held** | V1 0.23%, V2 0.08%, V3 0.10%. |

**By the registered decision rule:** prediction 3 failed, so `fo2` cannot be canonical as it stands.
Prediction 2 held, so unrolling does remove V1's sensitivity.

**What the run shows that the rule did not anticipate:**
- **Neither loop shape is a ceiling everywhere.** `fo2` is V1's (81.3) and `fo` is V3's (103.2).
- **The per-binary maximum of the two is flat on every host and element** (computed after the run,
  not pre-registered):

  | Host | float32 | float64 |
  |---|---|---|
  | V1 | 81.26–81.30 (0.05%) | 40.62–40.66 (0.10%) |
  | V2 | 87.75–87.88 (0.14%) | 43.86–43.96 (0.22%) |
  | V3 | 103.10–103.20 (0.10%) | 51.58–51.61 (0.06%) |

- **Remedy (b) as filed is refuted on V1.** It proposed two copies of `fo` at opposite phases. That
  is bounded by `fo`'s high mode, which is 0.7% under `fo2`, and phase 4 alone did not reach that mode
  in s1 or in three float64 binaries.
- **The V1 understatement is larger than #210 filed.** `fo2` exceeds `Peak/neon` by 0.64% at best and
  by 3.97% in the low-mode builds, the default go1.27.5 layout included. So against a ceiling of 81.3,
  the 9 float32 V1 README rows overstate percent-of-peak by about 4.0%, not 3.3%. The float64 V1
  denominator (39.06) is understated by the same 4.0% (40.64 / 39.08).
