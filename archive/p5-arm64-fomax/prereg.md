<!-- Copyright 2026 Scott Friedman -->
<!-- SPDX-License-Identifier: Apache-2.0 -->

# Founding the arm64 eras fomax and fomax64 with the raced ceiling: predictions (#210)

**Why.** Under Scott's ruling (d) on #210, the arm64 ceiling is the faster of `fo` and `fo2`,
chosen per process by an in-process race (`94cc629`, DESIGN.md P2, 2026-12-20). That opens
provisional eras `fomax` (float32) and `fomax64` (float64) for arm64. These runs found them and
re-derive the arm64 README rows, including #37's Strsm rows.

**Plan.** `driver.sh RUN TIER TAG` runs three fleets in sequence. Their fleet names overlap, so
they cannot run at once.

| RUN | Element | Hosts | OpenBLAS |
|---|---|---|---|
| `f32-v1v2` | float32 | V1 + V2 | default pin |
| `f32-v3` | float32 | V3 | v0.3.34 |
| `f64` | float64 | V1 + V2 + V3 | v0.3.34 |

Each RUN does the following:
- runs gate-p2 first, as the maximality witness, because the judged chain does not run it;
- then runs gate-p5, which chains p4 and p3;
- builds with go1.27.5, pinned by the driver.

The tiers, in order:
1. **Exploration** (4xlarge): the whole path, with no verdict drawn from it.
2. **Founding run r1** (judged sizes): every per-host criterion REPORTS and emits candidates. A
   reviewed commit then registers them and fills each era's transition column.
3. **Confirmation run r2**: judged against r1's registrations.

r1's predictions are appended here, and committed, after the exploration and before r1 launches.
That is the order the famax and f64init pairs used.

**Exploration predictions.** The 4xlarge comparison figures are `archive/fo-unroll/`'s per-layout
max of the two loops.
1. **The path holds.**
   - Every RUN completes gate-p2 and gate-p5.
   - No criterion is UNMEASURED because a ceiling row is missing or misnamed.
   - Every `require_bench` that reads a ceiling echoes `keel-ceiling-race` lines.
2. **Race winners**, in every echoed line:
   - V1: `fo2` at both elements, by at least 0.5%.
   - V3: `fo` at both elements, by at least 0.5%.
   - V2: either loop; both are recorded.
3. **Ceilings** (`Peak/neon` and `FMARoof64/neon`) are within ±0.3% of:

   | | float32 | float64 |
   |---|---|---|
   | V1 | 81.28 | 40.64 |
   | V2 | 87.88 | 43.95 |
   | V3 | 103.20 | 51.60 |

4. **Maximality.** gate-p2 finds no family member above the `neon` row by more than 1% net of CI,
   on any host or element.
5. **Fresh eras.** Every per-host baseline criterion in gate-p3 and gate-p5 REPORTS. Neither
   `fomax` nor `fomax64` has any registration.

**Already known for r1, stated now so it cannot be explained afterwards.** Criterion 9 cannot pass
on V1 at either element. The published V1 denominators are 78.15 and 39.06, about 4.0% under the
raced ceiling, and the 8-thread `Ceiling/compute` row moves with them. That failure is the
correction this campaign exists to make.

## Exploration result (`193ce36`, 2026-12-20, 4xlarge, go1.27.5): all five predictions held

**Run.** The three RUNs ran in sequence from 09:06 to 16:32 UTC.
- Teardown printed "fleet is down" after each RUN, and a separate `spawn list` confirmed it.
- Files: `exploration-<RUN>-193ce36.log` with its two sub-gate logs, and the six per-host
  `bench-gate-p5-…` files.
- Tallies: every gate-p4 was GREEN. Every gate-p2 and gate-p5 was RED, for the expected exploration
  reasons only:
  - the floor and scaling criteria are UNMEASURED on 4xlarge hosts, which are not admitted;
  - criterion 9 FAILs on rate rows, because 4xlarge is not the judged size.

**Against the predictions:**
1. **Held.** No criterion was UNMEASURED for a missing or misnamed ceiling row, and every
   ceiling-reading `require_bench` echoed its race.
2. **Held.** Every echoed race:
   - V1 `fo2`, by 3.9–4.0% at float32 and 3.9–4.0% at float64;
   - V3 `fo`, by 3.2% and 3.4–3.5%;
   - V2 `fo2`, by 0.2–0.3% at both elements.
3. **Held.** The ceilings (predicted values in brackets):

   | | float32 | float64 |
   |---|---|---|
   | V1 | 81.28 (81.28) | 40.63 (40.64) |
   | V2 | 87.89 (87.88) | 43.97 (43.95) |
   | V3 | 103.3–103.4 (103.20) | 51.59 (51.60) |

4. **Held.** The highest family member is at 100.0% of the `neon` row on every host and element.
5. **Held in substance.** Nothing was judged, but the class is BASELINE (first sight, recorded as a
   candidate), not REPORTED as the prediction said. Every per-host criterion read BASELINE.
   - gate-p3 kernel shares: V1 82.9, V2 81.1, V3 81.3 (float32); 82.8, 81.1, 81.3 (float64).
   - For comparison, famax and f64init registered V1 at 86.25 and 86.20 against the low-mode `fo`.

**Not predicted: the 8-thread ceiling follows the 1-thread winner.** At threads=8 the winner of the
1-thread race is still the family max on every host and element, by the `Ceiling/family` and
`WideRoof64/family` rows in the bench files:

| | float32 | float64 |
|---|---|---|
| V1, `fo2` against `fo` | 438.8 against 429.5, +2.2% | 218.45 against 214.05, +2.1% |
| V2, `fo2` against `fo` | 622.25 against 620.0, +0.4% | 311.2 against 310.3 |
| V3, `fo` against `fo2` | 825.5 against 797.6 | 411.9 against 397.7 |

On V1, `fo2`'s gain at 8 threads is half its 1-thread gain.

**A statement above is VOID: "Criterion 9 cannot pass on V1 at either element."** I wrote it without
reading the criterion.
- Arm B compares the published 1-thread denominator to this run's at `README_TOL` = 5%.
  `|78.15 − 81.28| / 81.28` is 3.85%, inside that tolerance.
- The 8-thread `Ceiling/compute` row moves about 2.2%, also inside it.
- So **criterion 9 cannot see this campaign's correction**: a published denominator 4% low passes
  the check that compares it.
- The rows are corrected by re-deriving them from this era's archives (readme-numbers), not by a
  criterion-9 failure. That blind spot is stated here under §5 rule 12, rather than left inside a
  green tally.

## Founding run r1 predictions (judged sizes, go1.27.5)

The anchors are exploration values for V1 and V3, whose clocks match between sizes: famax read V1
at 78.15 judged and 78.18 at 4xlarge. V2 is anchored on its published judged rows, because
c8g.48xlarge reads lower than c8g.4xlarge (84.41 against 87.65).

1. **Race winners.**
   - V1 `fo2`, by at least 3% at both elements.
   - V3 `fo`, by at least 2%.
   - V2 recorded; `fo2` is expected, and this is not a pass condition.
2. **1-thread ceilings**, within ±0.3% of these values. V2 has a ±0.4% band (84.3–85.0 and 42.2–42.5):

   | | float32 | float64 |
   |---|---|---|
   | V1 | 81.28 | 40.63 |
   | V2 | 84.66 | 42.35 |
   | V3 | 103.3 | 51.59 |

   The V2 values are the published judged values times the fo2/fo gain at 4xlarge, +0.3%.
3. **8-thread ceilings**, within ±1.5% of these values:

   | | float32 | float64 |
   |---|---|---|
   | V1 | 568 | 283.9 |
   | V2 | 677 | 338.4 |
   | V3 | 824.2 | 412.1 |

   V1 and V2 are the published rows times the 4xlarge 8-thread gain. V3's values are unchanged.
4. **Maximality.** gate-p2 shows no family member above `neon` by more than 1% net of CI. The
   `Ceiling/family` rows at threads=8 show the race winner at least as fast as the other loop,
   within 0.3%.
5. **Kernel-share candidates** (gate-p3, `peak/5x16-pb` and `peak/5x8-pb`):

   | | float32 | float64 |
   |---|---|---|
   | V1 | 82.5–83.4 | 82.4–83.4 |
   | V2 | 80.6–81.5 | 80.6–81.5 |
   | V3 | 80.8–81.7 | 80.8–81.8 |

   Every gate-p3 and gate-p5 per-host criterion is BASELINE (first sight), on admitted hosts.
6. **Criterion 9.**
   - float32: V1 and V2 PASS. V3 FAILs on Strsm 8-thread only, because MB=128 (#37) moved it about
     6.4% (393.5 published, 418.75 in `archive/trsm-mb-b/`). V1's Strsm 8-thread moves about 4.3%,
     so it passes.
   - float64: PASS on all three. float64 MB is held at 64, and no float64 routine changed.
7. **Every sub-gate (p4, p3) is GREEN.** gate-p5's verdict is then decided by criterion 9 alone:
   RED on f32-v3, and GREEN on f32-v1v2 and f64 if nothing else fails.

## r1 result (`ee89bec`, 2026-12-20/21, judged sizes, go1.27.5): the race made one wrong pick on V3

**Run.** The three RUNs ran from 16:37 to 00:18 UTC.
- Every fleet was verified down, both by teardown and by a separate `spawn list`.
- Files: `judged-r1-<RUN>-ee89bec.log` with its sub-gate logs, the per-host `bench-gate-p5-…`
  files, and every candidate TSV.

| RUN | gate-p2 | gate-p4 | gate-p5 |
|---|---|---|---|
| f32-v1v2 | GREEN | GREEN | **GREEN**: 53 PASS / 0 FAIL / 2 BASELINE / 2 REPORTED |
| f32-v3 | GREEN | GREEN | RED: 35 PASS / 0 FAIL / 1 UNMEASURED / 5 BASELINE |
| f64 | GREEN | GREEN | RED: 60 PASS / 2 FAIL / 7 BASELINE / 3 REPORTED |

**Against the predictions:**
1. **Race winners: failed on V3.**
   - V1 picked `fo2` in all 12 races, by 3.9–4.2%.
   - V2 picked `fo2` in all 12, by 0.06–0.43%.
   - V3 picked `fo` in 11 of 12. The gate-p2 float64 process picked `fo2` (51.69 against `fo`'s
     51.60). Its `FMARoof64/neon` row then read **49.81, CI [49.78, 51.49]**, about 3.5% under
     `fo`.
   - A second V3 race, the float32 gate-p5 sweep, saw `fo2` at 103.23 against `fo`'s 103.38 and
     picked `fo` by 0.15%.
   - So on V3, `fo2`'s fast mode ties `fo`, and a race can catch it there and pick it. This is the
     bistability `archive/fo-unroll/` recorded on s4, where six samples spanned 49.8–51.6. The
     slow mode then reads during the measurement.
   - **VOID:** the claim that "the race cannot lose" on V1 and V3, in DESIGN.md P2 (2026-12-20)
     and `bench/ceiling_race_arm64_test.go`. It is false on V3.
2. **1-thread ceilings: held**, except that one process.

   | | float32 | float64 |
   |---|---|---|
   | V1 | 81.25 | 40.63 |
   | V2 | 84.59 | 42.33 |
   | V3 | 103.2 | 51.59 |

   The exception is gate-p2's V3 float64 reading, 49.81, the wrong pick above.
3. **8-thread ceilings: held**, every one within 0.4% of its prediction.

   | | float32 | float64 |
   |---|---|---|
   | V1 | 570 | 283.8 |
   | V2 | 676.5 | 338.4 |
   | V3 | 824 | 412.1 |

4. **Maximality: GREEN, but blind to the wrong pick.**
   - gate-p2 printed `family fo at 103.6% of FMARoof64/neon` on V3 and did not fail.
   - The check compares each member's interval with the `neon` row's, and the bimodal `neon` row's
     interval reaches the fast mode (51.49). So a denominator in two modes widens its own interval
     and shields itself from the check.
5. **Kernel-share candidates: held.**

   | | float32 | float64 |
   |---|---|---|
   | V1 | 82.9 | 82.8 |
   | V2 | 81.2 | 81.1 |
   | V3 | 81.3 | 81.3 |

   Every per-host criterion is BASELINE.
   - Every V3 process whose readings feed a candidate (gate-p3, gate-p4, gate-p5) raced `fo`. The
     one wrong pick was in gate-p2, which registers nothing.
6. **Criterion 9: failed twice.**
   - **float32 V3 Strsm 8-thread PASSED**, where the prediction was FAIL. It read 412.9, CI
     [399.8, 421.2], which is +4.9% on the README's 393.5. That is under the 5% band by 0.1.
   - **float64 FAILED on V2 and V3 Dgemm/Dsymm 8-thread**, where the prediction was PASS:
     - V2: Dgemm 229.3 against the README's 214.1 (+7.1%), and Dsymm 228.55 against 213.6 (+7.0%).
     - V3: Dgemm 309.75 against 288.4 (+7.4%), and Dsymm 309.35 against 287.8 (+7.5%).
   - My clause "no float64 routine changed" was wrong. CHANGELOG [0.4.0] records that the
     balanced partition reaches the generated float64 nest, unmeasured (#209). This is #209's
     first judged arm64 reading.
7. **Sub-gates GREEN: held.** gate-p5's verdicts:
   - f32-v1v2: GREEN, as predicted.
   - f64: RED, through criterion 9 as just described.
   - f32-v3: RED, but not through criterion 9. With one host, all of it BASELINE in a fresh era, the
     headline criterion has no host it may judge, so it is UNMEASURED. That is the founding-run
     shape of a one-host fleet, which I did not predict.

## r1 re-run (r1b) and r2 predictions, under the 1% race margin (`0da617b`, judged sizes, go1.27.5)

**Why a re-run.** Scott's ruling of 2026-12-21 on #210 gives the race a 1% margin: `fo2` runs only
where it beats `fo` by more than 1%. Then r1 is re-run on all three fleets, so that the founding
pair shares one instrument. The `ee89bec` r1 above stays as evidence and founds nothing. The re-run
is TAG `r1b`, at the commit that adds this section, which also re-freezes `driver.sh`. The three
RUNs chain as r1's did, about $105. Arm B of criterion 9 now has its own 1% band
(`README_PEAK_TOL`, same commit `0da617b`).

**r1b predictions.**
1. **Race winners**, in every `keel-ceiling-race` line, at both elements:
   - V1 `fo2`, by at least 3%.
   - V2 `fo`. `fo2` led by 0.06–0.43% in r1, so it never clears the margin.
   - V3 `fo`. No V3 process picks `fo2`.

   Every process on a host picks the same loop. A single race off this list fails the prediction.
2. **1-thread ceilings**, within ±0.3% of these values:

   | | float32 | float64 |
   |---|---|---|
   | V1 | 81.25 | 40.63 |
   | V2 | 84.41 | 42.22 |
   | V3 | 103.2 | 51.59 |

   - V2's values are famax's and f64init's published judged values, which were measured with `fo`.
   - No V3 process, gate-p2's included, reads a `neon` ceiling under 102.8 or 51.4. Those floors
     are 0.4% under the values above, against the 3.5% drop of the slow mode.
3. **8-thread ceilings**, within ±1.5% of these values:

   | | float32 | float64 |
   |---|---|---|
   | V1 | 570 | 283.8 |
   | V2 | 675 | 337.4 |
   | V3 | 824 | 412.1 |

   V1 and V3 are r1's readings. V2's are the published `fo` rows.
4. **Maximality.** gate-p2 shows no member above `neon` by more than 1% net of CI. Because #211
   shows that check can be blind, there is a second prediction. Every `family … at X% of …/neon`
   line reads X ≤ 101.0, on every host at both elements.
5. **Kernel-share candidates**, `peak/5x16-pb` and `peak/5x8-pb`, are r1's ±0.5 points. V2 rises by up
   to 0.4, because its denominator moves from `fo2` to `fo`:

   | | float32 | float64 |
   |---|---|---|
   | V1 | 82.4–83.4 | 82.3–83.3 |
   | V2 | 80.7–82.1 | 80.6–82.0 |
   | V3 | 80.8–81.8 | 80.8–81.8 |

   Every gate-p3 and gate-p5 per-host criterion is BASELINE, because neither era has a registration.
6. **Criterion 9.**
   - **Arm B fails on V1 at both elements:** 78.15 against about 81.25 (3.8%), and 39.06 against
     about 40.63 (3.9%), past 1%. This is the correction the campaign exists to make. It passed at 5%
     in r1.
   - **Arm B passes on V2 and V3:** each published peak is within 0.3% of item 2's values.
   - **float64 FAILs on V2 and V3 Dgemm/Dsymm 8-thread, at about +7%**, as in r1. That is #209's
     balanced partition, and no float64 routine has changed since r1.
   - **float32 V3 Strsm 8-thread is not predicted.** r1 read +4.9%, 0.1 under the band, so its
     verdict is a draw from the noise. It is recorded either way.
   - Every other row's rate arm PASSes, as in r1. The race does not move a routine's rate.
7. **Verdicts.** gate-p2, gate-p4 and gate-p3 are GREEN on every RUN. gate-p5:
   - f32-v1v2: RED, through V1's arm B only.
   - f32-v3: RED, because the headline criterion is UNMEASURED, the one-host fresh-era shape r1
     showed. It is also red through Strsm 8-thread if that row fails.
   - f64: RED, through V1's arm B and the four #209 rows.

**Between r1b and r2.** A reviewed commit registers r1b's candidates:
- host baselines, judged runs and README archives;
- each era's transition column.

That commit re-freezes the driver for r2, TAG `r2`.

**r2 predictions**, judged against r1b's registrations:
1. Race winners as in r1b item 1. Ceilings within ±0.3% (1 thread) and ±1.5% (8 threads) of
   r1b's own readings.
2. Every per-host criterion r1b registered is judged, and PASSes. No criterion is BASELINE, and on
   f32-v3 the headline criterion is judged, not UNMEASURED.
3. Criterion 9 fails as in r1b: V1's arm B at both elements, and the four float64 #209 rows. V3 Strsm
   8-thread is again not predicted. gate-p5 is RED on f32-v1v2 and f64 through those rows alone.
   f32-v3 is GREEN unless Strsm 8-thread fails.
4. **After the README is re-derived** from r1b and r2, with the float32 and float64 arm64 rows and
   #37's Strsm rows, a gate-p5 replay of each r2 log passes criterion 9 on every host. That replay
   is the check that the regenerated rows are the ones the pair measured. #37 then closes.
