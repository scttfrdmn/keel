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
