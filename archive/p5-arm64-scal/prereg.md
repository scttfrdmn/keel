<!-- Copyright 2026 Scott Friedman -->
<!-- SPDX-License-Identifier: Apache-2.0 -->

# arm64 judged pairs after Strsm MB=128 and the placement-robust Sscal: predictions (#37, #210)

**Why.** `archive/p5-trsm-mb/`'s arm64 pairs were refuted by go1.27.4's Sscal placement regression.
`3e72c23` + `3db4f23` ship the unrolled Sscal (`archive/l1-scal-unroll/`). Scott chose "Make loops
placement-robust", then "re-run the arm64 pairs on current go1.27.4". These two pairs, V1+V2 and V3,
re-derive the README's arm64 Strsm rows. The drivers are `p5-trsm-mb`'s, byte-identical in code
apart from header and SELF.

**Predictions for r1** (r2 is predicted to reproduce r1):
1. **Gates:** gate-p4 GREEN on the V3 fleet. On the V1+V2 fleet, gate-p3 has one stated unknown:
   V1's 5x16-pb kernel share read 83.6% against a bar of 83.7% at `736f05c`. That is plausibly a
   `KernelPB5x16` placement effect, which this tree does not address. Pre-registered as either
   outcome, and reported, not explained after the fact.
2. **Strsm** reads within ±3% of `736f05c`'s go1.27.4 readings: V1 45.0 / 303, V2 50.7 / 342 and
   V3 61.8 / 415 at 1T / 8T. MB is unchanged since that run.
3. **Sscal clears its baseline** on all three hosts. The baselines are V1 9.172, V2 9.389 and V3
   10.44, and stage B read 11.7, 10.8 and 12.1 at n=1M.
4. **The other L1 rows pass.** V3's Sdot, Saxpy and Sasum are layout-sensitive (#210's second
   scope), but stage B's slowest seed sits at most 3.9% below each V3 baseline, under the 5%
   threshold.
5. **Criterion 9** fails on V3 Strsm 8T (+5.4% against the README in `736f05c`) and on nothing
   else. V1 and V2's Strsm moved ≤ 5%.
6. **Reproduction:** r2 reproduces every r1 share within 5%.

**Landing** happens only from runs whose sub-gates are GREEN and whose FAILs are criterion 9 on
Strsm rows. If V1's kernel share fails again, the V1+V2 pair does not land, and that becomes #210's
next step. The V3 pair can land independently.
