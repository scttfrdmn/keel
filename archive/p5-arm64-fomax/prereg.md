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

## r1b result (`ac8a91f`, 2026-12-21, judged sizes, go1.27.5): the margin held in all 54 races

**Run.** The three RUNs ran from 05:51 to 13:27 UTC, 2h36m + 1h22m + 3h36m, about $106.
- Every fleet was verified down, by its teardown and by a separate `spawn list` (0 `keel-` instances
  running).
- Files: `judged-r1b-<RUN>-ac8a91f.log` with its sub-gate logs, the per-host `bench-gate-p5-…`
  files, and every candidate TSV. The three RUN logs concatenate byte-exactly to the chain's log.

| RUN | gate-p2 | gate-p4 | gate-p3 | gate-p5 |
|---|---|---|---|---|
| f32-v1v2 | GREEN 27/0 | GREEN 65/0 | GREEN 28/0, 2 BASELINE | RED: 52 PASS / 1 FAIL / 0 UNMEASURED / 2 BASELINE / 2 REPORTED |
| f32-v3 | GREEN 24/0 | GREEN 62/0 | GREEN 25/0, 1 BASELINE | RED: 34 PASS / 1 FAIL / 1 UNMEASURED / 5 BASELINE / 1 REPORTED |
| f64 | GREEN 30/0 | GREEN 68/0 | GREEN 31/0, 3 BASELINE | RED: 59 PASS / 3 FAIL / 0 UNMEASURED / 7 BASELINE / 3 REPORTED |

**Against the predictions:**
1. **Race winners: held, 54 of 54.** These are the raw `keel-ceiling-race` lines of every bench file
   gate-p2 to p5 wrote, not only those the gates echoed. The hosts ran different numbers of bench
   processes.
   - V1 picked `fo2` in 22 of 22, by 3.78–4.12%.
   - V2 picked `fo` in 14 of 14. `fo2` led in every one, by 0.06–0.44%, and never cleared the margin.
   - V3 picked `fo` in 18 of 18. `fo2` read 96.4–98.2% of `fo` in 17 of them. In the 18th
     (gate-p3, float32) it read 103.12 against `fo`'s 103.16, its fast mode. That is a near-tie a
     strict max could have resolved either way.
   - **Correction to r1's item 1:** counted the same way, r1 also ran 54 races.
     - V1 picked `fo2` in 22 of 22, by 3.90–4.17%.
     - V2 picked `fo2` in 14 of 14, by 0.06–0.43%.
     - V3 picked `fo` in 17 of 18.

     The counts "12", "11 of 12" and "36 races" in that item, in `0da617b`'s commit message and in
     its first rulings and DESIGN.md text were wrong. The ranges and the one wrong pick stand.
2. **1-thread ceilings: held.** The gate-p2 readings, all inside ±0.3%:

   | | float32 | float64 |
   |---|---|---|
   | V1 | 81.25 | 40.61 |
   | V2 | 84.37 | 42.23 |
   | V3 | 103.2 | 51.61 |

   - The peak series (head/middle/tail) of every gate had V3 at 103.1–103.2 and 51.52–51.64, above
     the 102.8/51.4 floors. No slow mode was read.
   - V2 ranged 84.275–84.395 and 42.175–42.24.
3. **8-thread ceilings: failed on V1 float32 alone.**

   | | float32 | float64 |
   |---|---|---|
   | V1 | **584** | 282.9 |
   | V2 | 673.9 | 337.6 |
   | V3 | 824 | 411.9 |

   - V1 float32 read 584, outside 570 ±1.5% (561.5–578.6).
   - r1's samples on another c7g.16xlarge, with the same loop, were 565.9–574.9. r1b's were
     580.4–584.9: disjoint, 2.5% apart, while the 1-thread ceiling agreed within 0.01%.
   - So V1's 8-thread ceiling is a property of the instance, which one run could not show. I
     anchored ±1.5% on a single draw.
4. **Maximality: held, at both readings.** gate-p2 failed no member. The largest
   `family … at X%` line was 100.3% (V2's `fo2`, at both elements), under 101.0.
5. **Kernel-share candidates: held.**

   | | float32 | float64 |
   |---|---|---|
   | V1 | 82.9 | 82.9 |
   | V2 | 81.4 | 81.3 |
   | V3 | 81.2 | 81.4 |

   - V2 rose 0.2 points on r1, as its denominator moved from `fo2` to `fo`.
   - My sentence "every gate-p3 and gate-p5 per-host criterion is BASELINE" was too broad, here and in
     r1. V1's and V2's scaling lines render PASS, "measured and REPORTED, NO FRACTION IN FORCE"
     (#206). Every per-host *baseline* criterion is BASELINE.
6. **Criterion 9: held.**
   - V1's arm B FAILs at both elements: `published peak 78.15 is 3.82% from the Peak/neon this run
     measured (81.25)` and `39.06 is 3.84% from … (40.62)`.
   - Arm B PASSes on V2 and V3.
   - The four #209 rows FAIL. V2 Dgemm 229.1 and Dsymm 228.55, against 214.1 and 213.6. V3 Dgemm
     309.45 and Dsymm 309.15, against 288.4 and 287.8.
   - V3 Strsm 8-thread, not predicted, FAILed: 418.6, CI [415.3, 420.8], against the published 393.5.
     It has two draws now, r1 at 412.9 (a pass) and r1b at 418.6.
   - Every other rate row PASSes.
7. **Verdicts: held.** The sub-gates are GREEN on every RUN. gate-p5 is RED:
   - f32-v1v2 through V1's arm B alone;
   - f32-v3 through the one-host headline UNMEASURED, and Strsm 8-thread;
   - f64 through V1's arm B and the four #209 rows.

**VOID: "Between r1b and r2. A reviewed commit registers r1b's candidates," and r2 prediction 2.**
The same error is in this file's opening plan: "A reviewed commit then registers them… Confirmation
run r2: judged against r1's registrations." A single run cannot land a baseline. Every candidate
row says `SINGLE DRAW … NOT landable as-is (§5 rule 16): re-reduce as a median over N archived runs`.
gate-p5 prints the rule: "landing is BOTH-OR-NEITHER … A single run cannot supply the baseline
half". The f64init pair followed it (`archive/p5-f64/prereg.md`, "r2 is the second draw … so r2 is
not judged against a bar either"). r2 is therefore a second draw with nothing landed before it, and
the rows land over r1b + r2. r2's predictions, corrected before it runs, follow. They replace the
r2 predictions above.

## r2 predictions (corrected, written from r1b, before r2)

r2 is the second draw on the same three fleets, TAG `r2`, at the commit that adds this section and
re-freezes the driver. Nothing is registered before it.
1. **Race winners** as in r1b: V1 `fo2`, V2 and V3 `fo`, in every race.
2. **1-thread ceilings** within ±0.3% of r1b's item 2. No V3 process reads a `neon` ceiling under
   102.8 or 51.4.
3. **8-thread ceilings** within ±1.5% of r1b's item 3, except V1 float32. For V1 float32, r1 and r1b
   are disjoint, so I predict only that r2 lands within ±1.5% of one of them: 561.5–592.8.
4. **Maximality.** No member above `neon` by more than 1% net of CI, and every family line at most
   101.0%.
5. **Kernel shares** within ±0.5 points of r1b's item 5.
6. **Per-host baseline criteria all render BASELINE again.** f32-v3's headline is UNMEASURED again.
   V1's and V2's scaling lines PASS, reported with no fraction.
7. **Criterion 9 as in r1b.** V1's arm B FAILs at both elements, and the four #209 rows FAIL. V3
   Strsm 8-thread is not predicted.
8. **Verdicts.** gate-p2, gate-p4 and gate-p3 are GREEN. gate-p5 is RED on all three RUNs, through
   exactly the rows in item 7 and f32-v3's headline.

**After r2.** A reviewed commit lands the rows as medians over r1b and r2, by `host-baselines.tsv`'s
rules: host baselines at both elements, the judged-runs witness rows, the README archives, and both
eras' transition columns. The README's arm64 rows are re-derived at both elements, including #37's
Strsm rows. A gate-p5 replay of each r2 log must then pass criterion 9 on every host, and #37
closes. The first run judged against the landed rows comes after that.

## r2 result (`8fa6516`, 2026-12-21, judged sizes, go1.27.5): all eight predictions held

**Run.** The three RUNs ran from 13:39 to 21:17 UTC, 2h36m + 1h23m + 3h37m, about $106.
- Every fleet was verified down, by its teardown and by a separate `spawn list` (0 `keel-` instances
  running).
- Files: `judged-r2-<RUN>-8fa6516.log` with its sub-gate logs, the per-host `bench-gate-p5-…`
  files, and every candidate TSV. The RUN logs concatenate byte-exactly to the chain's log.
- Each RUN log names the gate-p4 log archived beside it, and each gate-p4 log names its gate-p3 log.

Every tally equals r1b's:

| RUN | gate-p2 | gate-p4 | gate-p3 | gate-p5 |
|---|---|---|---|---|
| f32-v1v2 | GREEN 27/0 | GREEN 65/0 | GREEN 28/0, 2 BASELINE | RED: 52 PASS / 1 FAIL / 0 UNMEASURED / 2 BASELINE / 2 REPORTED |
| f32-v3 | GREEN 24/0 | GREEN 62/0 | GREEN 25/0, 1 BASELINE | RED: 34 PASS / 1 FAIL / 1 UNMEASURED / 5 BASELINE / 1 REPORTED |
| f64 | GREEN 30/0 | GREEN 68/0 | GREEN 31/0, 3 BASELINE | RED: 59 PASS / 3 FAIL / 0 UNMEASURED / 7 BASELINE / 3 REPORTED |

1. **Race winners: held, 54 of 54.**
   - V1 picked `fo2` in 22 of 22, by 3.91–4.17%.
   - V2 picked `fo` in 14 of 14, with `fo2` ahead by 0.05–0.47%.
   - V3 picked `fo` in 18 of 18. Three of those were near-ties, with `fo2` at 99.92, 99.92 and
     99.98% of `fo` (its fast mode). The margin kept `fo` each time.
2. **1-thread ceilings: held.** From gate-p2: V1 81.26/40.61, V2 84.35/42.22, V3 103.2/51.59, each
   within 0.04% of r1b. V3's peak series stayed at or above 103.1 and 51.535.
3. **8-thread ceilings: held.**
   - V1 582.9/287, V2 674.1/337.3, V3 824/412.
   - V1 float32 sits in the 561.5–592.8 hull, beside r1b's 584 rather than r1's 570.
   - V1 float64's 287 is +1.45% on r1b, just inside the band. Across three c7g.16xlarge instances,
     V1 read 570/584/582.9 and 283.8/282.9/287, while its 1-thread ceiling agreed within 0.02%.
4. **Maximality: held.** No member failed, and the largest family line was 100.3%.
5. **Kernel shares: held.** V1 83.0/82.9, V2 81.4/81.3, V3 81.3/81.4, all within 0.1 of r1b.
6. **Baselines: held.** Every per-host baseline criterion is BASELINE again, and f32-v3's headline
   is UNMEASURED.
7. **Criterion 9: held.**
   - V1's arm B: 3.83% (81.26) and 3.82% (40.61).
   - The four #209 rows: V2 229.4/228.8 and V3 309.55/308.9.
   - V3 Strsm 8-thread, not predicted, FAILed again: 415.75, CI [413.8, 417.5]. It now has three
     draws: 412.9, 418.6 and 415.75.
8. **Verdicts: held.** Exactly the rows in item 7, plus f32-v3's headline.

**Next:** the landing commit over r1b + r2, as described under "After r2".

## Landing (2026-12-21): done as described, and criterion 9 passes on every host

- **Rows:** 65 baselines landed (32 `fomax`, 33 `fomax64`) as medians over r1b + r2. One row is
  refused, V3 `rate/Sdot/n=1048576` (8.64% spread), and V3's float32 witness row is held with it.
  Both eras are closed.
- **A gate defect found by the landing:** V1 and V2 resolved `fleet` with no fleet bar in both eras,
  so neither run founded their shares. That is fixed, and their 16 share rows land here.
  `docs/rulings.md` (2026-12-21) has the defect and the float64 question it raises.
- **README:** all 54 arm64 rows are re-derived, 9 per host per element. No other row moved.
- **Criterion 9:** each r2 bench file, replayed against the landed README, PASSes on every host.
  The V1 and V3 float32 corpora replayed against the pre-landing README FAIL, on arm B and on
  Strsm 8T. That is the pre-registered condition, so #37 closes.

## r3: the first run judged against the landed rows (predictions)

**Why.** r1b and r2 founded `fomax` and `fomax64`, so nothing in them was judged. r3 is the first
run judged against the 65 landed rows, the first in which V1/V2 shares are judged per host at
float64 (ruled 2026-12-21), and the first under #211's point-against-point maximality check
(`e38e424`).

**Run.** The same three RUNs and this driver, tag r3, at about $106. It sits between the amd64
float64 pair's r1 and r2 in one chain on one frozen tree (`archive/p5-f64-balanced/prereg.md`).

**Predictions:**
1. **Races:** 54 of 54 as before. V1 picks `fo2`; V2 and V3 pick `fo`.
2. **gate-p2:** GREEN with 0 FAIL on every RUN. The largest family line is at most 100.5% (r2's
   was 100.3%).
3. **Ceilings:** 1T within 0.2% of r2 (V1 81.26/40.61, V2 84.35/42.22, V3 103.2/51.59). V1's 8T
   stays in its hull: 561.5–592.8 at float32, 280–290 at float64.
4. **gate-p5 verdicts:**
   - **Shares:** every share PASSes against its registered row. V1 and V2 are judged at both
     elements (8 + 8), and V3 is judged for the first time (4 + 4).
   - **L1:** every host reads "6 held, 0 first-sight", except V3 float32, which reads "5 held, 1
     first-sight" (Sdot, refused at landing).
   - **Criterion 9:** PASS on every host at both elements.
   - **Headline:** f32-v3's headline criterion, UNMEASURED in r1b and r2, judges V3 and passes.
   - **Tally:** no FAIL and no UNMEASURED, so all three RUNs are GREEN. REPORTED is the sub-tier
     L1 lines only.
5. **At risk, by their landed spreads:** V3 Saxpy n=1048576 (4.85%), V1 Strsm share (3.09%) and
   V3 Dnrm2 n=1048576 (2.67%).
6. **V3 Sdot:** r3's draw is recorded. No value is predicted: the two earlier draws are 15.62 and
   14.27.

**REFUTED if** a FAIL or an UNMEASURED appears, or a sub-gate is RED.

**Nothing lands from r3.** It is a judged run: the README is not re-derived from it. One run
cannot found a baseline (§5 rule 16), so V3 Sdot stays `new`.


## r3 result (`43ad90c`, 2026-12-23, judged sizes, go1.27.5): all six predictions held

**Run.** The three RUNs ran 04:45–12:34 UTC (2h43m + 1h27m + 3h38m, about $108) inside
`p5chain-43ad90c`, between the amd64 float64 pair's r1 and r2
(`archive/p5-f64-balanced/prereg.md`).
- Every fleet was verified down, by its teardown and by a separate `spawn list`.
- Files: `judged-r3-<RUN>-43ad90c.log` with their sub-gate logs, the per-host `bench-gate-p5-…`
  files, and V3's candidate TSVs.

| RUN | gate-p2 | gate-p4 | gate-p3 | gate-p5 |
|---|---|---|---|---|
| f32-v1v2 | GREEN 27/0 | GREEN 65/0 | GREEN 30/0, 3 REPORTED | GREEN: 55 PASS / 0 FAIL / 0 UNMEASURED / 0 BASELINE / 2 REPORTED |
| f32-v3 | GREEN 24/0 | GREEN 62/0 | GREEN 26/0, 2 REPORTED | GREEN: 41 PASS / 0 FAIL / 0 UNMEASURED / 0 BASELINE / 1 REPORTED |
| f64 | GREEN 30/0 | GREEN 68/0 | GREEN 34/0, 4 REPORTED | GREEN: 69 PASS / 0 FAIL / 0 UNMEASURED / 0 BASELINE / 3 REPORTED |

1. **Races: held, 54 of 54.**
   - V1 picked `fo2` 22 of 22, by 3.83–4.04%.
   - V2 picked `fo` 14 of 14, with `fo2` between 0.19% behind and 0.50% ahead, inside the 1% margin.
   - V3 picked `fo` 18 of 18, with `fo2` at 96.27–99.92% of `fo`.
2. **gate-p2: held.** It is GREEN with 0 FAIL on every RUN. The largest family line is 100.3%
   (f32-v1v2 and f64), and 100.0% on V3.
3. **Ceilings: held.**
   - The 1T ceilings are V1 81.26/40.62, V2 84.4/42.21 and V3 103.2/51.59, each within 0.06% of r2.
   - V1's 8T ceilings are 574.2 (inside its 561.5–592.8 hull) and 288.5 (inside 280–290). V2's are
     674.1/337.4, and V3's are 823.9/412.2.
4. **gate-p5 verdicts: held.**
   - **Shares:** all 24 judged shares PASS: V1 and V2 at both elements (8 + 8), and V3 for the first
     time (4 + 4).
   - **L1:** every host reads "6 held, 0 first-sight", except V3 float32, which reads "5 held, 1
     first-sight" (Sdot). On V1 and V3 float64, Ddot and Daxpy at n=1048576 are "disjoint but
     inside the same-claim band", and are printed rather than absorbed.
   - **Criterion 9:** PASS on all six host-element pairs.
   - **Headline:** f32-v3's headline criterion judges V3 (1/1) and passes.
   - **Tally:** no FAIL and no UNMEASURED. REPORTED is the sub-tier L1 lines only.
5. **At-risk rows: all held.**
   - V3 Saxpy n=1048576 read a median of 11.69 (11.63 net of CI), against a registered 11.67.
   - V1 Strsm read 52.2%, against a registered 50.90.
   - V3 Dnrm2 n=1048576 read a median of 16.51 (16.46 net), against a registered 16.23.
6. **V3 Sdot:** r3 draws 14.80 net (14.90 median), between the earlier 15.62 and 14.27. It stays
   `new`: nothing lands from r3.

**Not REFUTED.** No FAIL, no UNMEASURED and no RED sub-gate. As planned, nothing lands from r3.
V3's float32 witness candidate is not landed.
