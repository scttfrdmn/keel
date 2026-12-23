<!-- Copyright 2026 Scott Friedman -->
<!-- SPDX-License-Identifier: Apache-2.0 -->

# Judged float64 pair on amd64 after the balanced partition (#209): predictions

**Why.** The balanced ic partition (#206, `64073d7`) reaches float64 through `tools/f64gen`, so on
amd64 float64's MC goes from 144 to 128. The README's amd64 float64 rows were founded at
`63cffc9`/`d1be420` (`archive/p5-f64/`), before the partition. arm64's half was re-derived in
`6136eae`. Scott, 2026-12-21: "recommendations accepted" on the plan below.

**Runs.** Judged r1 and r2 on the amd64 README fleet, era f64init, OpenBLAS default, go1.27.5,
`driver.sh` in this directory:
- c5n.18xlarge (Skylake-SP), c7a.48xlarge (Zen 4) and c8a.48xlarge (Zen 5);
- $24.09/hr, about 2h55m each, so about $70 a run.

One detached chain runs amd64 r1, then arm64's r3 (`archive/p5-arm64-fomax/prereg.md`), then
amd64 r2, all on one frozen tree. Fleets cannot overlap, because `aws-fleet.sh up` refuses a
`keel-` instance its fleet does not name.

**What differs from f64init's pair:**
- the partition;
- the toolchain, go1.27.3 → go1.27.5, which #118's ruling keeps inside an era;
- gate-p2 runs first, so the #211 maximality check has its first draws on judged amd64 hardware;
- gate-p5 now *judges* amd64 float64 shares and L1 rows (f64init's pair only recorded them);
- criterion 9 is live at float64 (#203);
- arm B's peak band is 1% (#210);
- arm B's peak-times-cores identity counts the 8-thread figure's own rounding (this commit).

**Path witness before spend.** No exploration fleet is run. Since the last live amd64 run
(`736f05c`), the gate and fleet scripts changed by 35 lines, and the float64 path ran live on arm64
at `8fa6516`. Instead, f64init r2's Zen 4 and Skylake bench files were replayed through gate-p5 at
this tree:
- **L1:** "6 held, 0 first-sight" on both hosts.
- **Criterion 9:** Skylake passes.
- **Zen 4 FAILed at HEAD**, on arm B's identity: `58.53 at 1 thread and 468.3 at 8 differ … by
  0.06, past the 0.04`. That pair is correct: both figures round one unrounded peak near 58.534, so
  the true band is 0.04 + 0.05. Fixed in this commit, and Zen 4 now passes on replay.
- **What the replay cannot see:** the host path (launch, provision, build, the test suite).

## Predictions (r1; r2 is predicted to reproduce r1)

The 8T bands use p5-balanced's construction: README × the float32 stage-C delta, ±3%. Borrowing
the float32 delta is the weaker basis, and it is supported by arm64, whose float64 rows moved by
float32's stage-C delta to within 0.6 points (V2 +7.0/7.1% against +6.8, V3 +7.3/7.4% against
+7.2/7.3, V1 +0.3/0.5% against +0.8/1.0). A rate outside its band refutes the borrow.

| host | row | README | f32 stage C | band | registered share → expected |
|---|---|---|---|---|---|
| Zen 5 | Dgemm 8T | 567.6 | +7.6% | 592–629 | 48.90 → about 52.6 |
| Zen 5 | Dsymm 8T | 562.5 | +7.4% | 586–622 | 48.80 → about 52.4 |
| Zen 4 | Dgemm 8T | 346.6 | +9.4% | 368–391 | 73.00 → about 79.9 |
| Zen 4 | Dsymm 8T | 341 | +10.3% | 365–387 | 72.25 → about 79.7 |
| Skylake-SP | Dgemm 8T | 226.2 | +10.1% | 242–257 | 28.60 → about 31.5 |
| Skylake-SP | Dsymm 8T | 223.9 | +9.8% | 238–253 | 28.30 → about 31.1 |

1. **Sub-gates:**
   - gate-p2 is GREEN with 0 FAIL, and every family member reads at most 101.0% of
     FMARoof64/avx512. The archived maximum is Zen 5 `shared` at 100.6%.
   - gate-p4 and gate-p3 are GREEN beneath gate-p5.
2. **Moved rates:** each of the six rows is in its band.
3. **Identity rows:**
   - every 1T row, and every Dsyrk and Dtrsm 8T row, is within 2% of its README value (on arm64,
     float64's held within 0.3%);
   - 1T peaks are within 1% of the README, so arm B passes;
   - 8T ceilings are within 2%.
4. **Criterion 9:**
   - **FAILs:** one FAIL line per host, naming exactly that host's Dgemm and Dsymm 8T, and only
     where the rate is more than 5% above its README value. At the predicted deltas that is all
     six. Only the low end of Zen 5's bands (Dgemm under 596, Dsymm under 591) would pass.
   - **No other row fails,** arm B included.
5. **Shares:**
   - every registered share (Zen 5 Dgemm/Dsymm/Dsyrk, Zen 4 Dgemm/Dsymm, Skylake all four)
     PASSes against its baseline less 2.6 points;
   - Dgemm/Dsymm shares land near the table's values;
   - the three unregistered shares (Zen 5 Dtrsm, Zen 4 Dsyrk/Dtrsm) render BASELINE or
     NOISE-LIMITED, as in f64init, never FAIL.
6. **L1:** every host reads "6 held, 0 first-sight".
7. **Tally:**
   - the FAIL lines are exactly item 4's three;
   - f64init's four UNMEASURED lines (criterion 9 before #203, and the headline) become verdicts,
     and the headline judges at least Skylake;
   - REPORTED is the three sub-tier L1 lines, plus any NOISE-LIMITED share.

**REFUTED if:**
- a sub-gate is RED;
- a FAIL appears outside item 4's lines;
- a moved rate lands outside its band;
- an identity row moves more than 2%.

**Not predicted:** the values of the three unregistered shares, beyond "not FAIL".

**Landing, after r2:**
- **Manifest:** in `readme-archives-f64.tsv`, f64init's six amd64 canonical rows become
  `superseded`, and this pair's six become `canonical`.
- **README:** the float64 block is regenerated over this pair and fomax64's r1b + r2 logs. The
  arm64 rows do not move.
- **Baselines:** the six Dgemm/Dsymm shares are re-landed as medians of this pair, under the #178
  same-claim rule. Each unregistered share is founded if both its draws settle.
- **Witnesses:** Zen 5's and Zen 4's witness rows are released if every one of their rows settles.
- **Then:** a replay of each r2 bench file must pass criterion 9 against the landed README, and #209
  closes.
