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
