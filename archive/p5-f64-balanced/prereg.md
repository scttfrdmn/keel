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

## r1 and r2 result (`43ad90c`, 2026-12-23, go1.27.5): REFUTED on the identity clause; every other item held

**Runs.** One detached chain, `p5chain-43ad90c`, ran 01:46–15:28 UTC: amd64 r1 (2h59m), arm64's r3
(three RUNs, 7h49m), then amd64 r2 (2h54m). The two amd64 runs cost about $142.
- Every fleet was verified down, by its teardown and by a separate `spawn list` (0 `keel-`
  instances running).
- Files: `judged-r{1,2}-43ad90c.log` with their sub-gate logs, the six per-host `bench-gate-p5-…`
  files, and every candidate TSV. The five RUN logs concatenate byte-exactly to the chain's log.

| run | gate-p2 | gate-p4 | gate-p3 | gate-p5 |
|---|---|---|---|---|
| r1 | GREEN 29/0 | GREEN 67/0 | GREEN 55/0 | RED: 69 PASS / 3 FAIL / 0 UNMEASURED / 3 BASELINE / 3 REPORTED |
| r2 | GREEN 29/0 | GREEN 67/0 | GREEN 55/0 | RED: 67 PASS / 3 FAIL / 0 UNMEASURED / 2 BASELINE / 6 REPORTED |

1. **Sub-gates: held.** No family member failed #211's 1% check. The largest family line was 100.0%
   in r1 and 100.1% in r2.
2. **Moved rates: held, 12 of 12 in band.**

   | host | Dgemm 8T (band) | Dsymm 8T (band) |
   |---|---|---|
   | Zen 5 | 623.05 / 611.65 (592–629) | 613.8 / 621.8 (586–622) |
   | Zen 4 | 369.15 / 373.3 (368–391) | 370.6 / 367.85 (365–387) |
   | Skylake-SP | 254.7 / 248.9 (242–257) | 249.65 / 249.5 (238–253) |

   Borrowing float32's stage-C delta survives on all six rows.
3. **Identity rows: REFUTED as written.**
   - The 1T peaks are within 0.24% of the README, so arm B passes. The 8T ceilings are within 0.11%.
   - Six row-instances fall outside the 2% band:
     - Skylake-SP r1: Dgemm 1T +3.2%, Dsyrk 1T +3.4%, Dsymm 1T +3.6% and Dsyrk 8T +2.2%;
     - Zen 5 r2: Dsyrk 8T +2.9%;
     - Zen 4 r2: Dtrsm 8T −2.1%. Its r1 reading is −2.0%, which sits on the band's edge.
   - **The first five reproduce values f64init's pair had already drawn.** Skylake-SP's 1-thread
     rows read at two values about 3% apart:
     - Dgemm 1T read 34.86 / 33.76 in f64init's pair and 34.91 / 33.81 in this one. The pooled
       median the README printed (33.83) sits at the lower value, so a draw at the upper value
       reads +3.2%. Dsyrk and Dsymm 1T behave the same way.
     - Dsyrk 8T's 245.6 sits beside f64init's 244.4.
     - Zen 5's 606.15 is inside its README row's own CI, [587.6, 608].
     - So the prediction compared one draw with a pooled median at 2%, which is narrower than
       those rows' own published intervals (Skylake-SP Dgemm 1T's is [33.74, 34.82], 3.2% wide).
   - **Zen 4 Dtrsm 8T is not explained.** Both new draws (259.7, 259.35) sit below both of
     f64init's (263.7, 266.6). That fits a small partition effect on Dtrsm's update GEMM. But with
     two draws a side, "both below both" happens by chance 1 time in 6, so one pair cannot settle it.
4. **Criterion 9: held.** Each run has exactly one FAIL line per host, naming Dgemm and Dsymm 8T and
   nothing else. Arm B passes on every host.
5. **Shares: held for verdicts, with two partial misses.**
   - **Verdicts:** in r1, every registered share PASSes. In r2, Zen 5 Dsyrk and Dsymm are
     NOISE-LIMITED (3.50 and 3.00 points lost to the intervals). They are REPORTED, not judged, so
     "every registered share PASSes" misses in r2, and no share FAILs.
   - **Values against the table:**

     | host | Dgemm | Dsymm |
     |---|---|---|
     | Zen 5 | 53.5 / 52.3 (about 52.6) | 51.8 / 51.3 (about 52.4) |
     | Zen 4 | 76.9 / 78.0 (about 79.9) | 77.7 / 77.4 (about 79.7) |
     | Skylake-SP | 32.4 / 31.5 (about 31.5) | 31.8 / 31.8 (about 31.1) |

     Zen 4's two shares came in 2–3 points under the table's figures.
   - **Unregistered shares: never FAIL, as predicted.**
     - Zen 5 Dtrsm read BASELINE in both runs (39.0, 40.4).
     - Zen 4 Dtrsm read BASELINE in both runs (52.9, 54.4).
     - Zen 4 Dsyrk read BASELINE in r1 (77.0) and NOISE-LIMITED in r2.
6. **L1: held.** Every host reads "6 held, 0 first-sight" in both runs.
7. **Tally: held.**
   - The FAILs are exactly item 4's three per run, and there are no UNMEASURED lines.
   - The headline judges Skylake-SP (1/1) and passes.
   - REPORTED is the three sub-tier L1 lines, plus r2's three NOISE-LIMITED shares.

**Not predicted.** The headline excluded Zen 5 and Zen 4 as "BASELINE being the whole of their
verdict", although they PASSed 3 and 2 routines. Any one BASELINE routine sets the host's cleared flag
to 0, so the host falls in the baseline-only bucket.

## Landing (2026-12-23)

The landing was done as planned, except where noted. The REFUTED clause refutes a prediction about
which rows would move, not the data: every draw is a judged run in era f64init, and every row landed
below agrees across its pair within #178's 5%.
- **Manifest:** f64init's six amd64 rows in `readme-archives-f64.tsv` are `superseded`, and this
  pair's six are `canonical`.
- **README:** the float64 block is regenerated over this pair plus fomax64's r1b and r2.
  - All 27 amd64 rows are re-derived (each one's text changes, if only in its pooled denominator), and no
    arm64 row moved.
  - The caption now dates the page by the judged run: 9 of 24 pairs cleared their bars, and 23 of
    24 have a registered share.
- **Baselines:**
  - Five of the six Dgemm/Dsymm shares are re-landed: Zen 5 Dgemm 52.90; Zen 4 Dgemm 77.45 and
    Dsymm 77.55; Skylake-SP Dgemm 31.95 and Dsymm 31.80.
  - **Zen 5 Dsymm is not re-landed.** Its r2 draw is NOISE-LIMITED, and one admissible draw cannot
    land a row, so it keeps f64init's 48.80. That leaves its bar about 3 points under where this pair
    reads.
  - **Founded:** Zen 5 Dtrsm 39.70 (3.47% spread) and Zen 4 Dtrsm 53.65 (2.76%).
  - **Zen 4 Dsyrk stays `new`.** Its draws are 77.3 in f64init's r2 and 77.0 here. They agree, but
    this pre-registration founds a row only from this pair's two draws.
- **Witnesses:** Zen 5's lands, because every Zen 5 row is now registered. Zen 4's stays held, for
  Dsyrk.
- **Then: criterion 9 passes.** A replay of each r2 bench file against the landed README passes on all three
  hosts.
- **Exercised with `baseline_state` at production arguments:**
  - Zen 5 and Zen 4 Dtrsm moved `new` → `registered`, and Zen 4 Dsyrk stays `new`.
  - An absent-row control on Zen 5 moved `new` → `owing`, proving the witness landed.
  - Skylake-SP is unchanged.
