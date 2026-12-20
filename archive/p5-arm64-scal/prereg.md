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

## Result (2026-11-28/29, rev `2eed9f7`, go1.27.4): V1+V2 r1 complete, everything else unmeasured

- **V1+V2 r1** completed: gate-p5 54 PASS / 1 FAIL. The FAIL is gate-p3 RED (carried up), on
  prediction 1's stated unknown: V1 `5x16-pb/neon/kc=128` reached 83.6% net of CI, under 83.7%.
  **The cause is the denominator, not the kernel.** In this one run, on the one V1 host, the
  bench binaries cross-built by go1.27.4 read `BenchmarkPeak/neon` at 80.69 and 80.73
  (`bench-gate-p3-…-2.txt`, `-5.txt`), and the OpenBLAS binary, built on the host by its go1.27.0,
  read 78.18 (`-8.txt`). Each file's `keel-bench-toolchain` header says which. The kernel read 67.56 (`-2.txt`).
  The founding runs (go1.27.3 cross-built, go1.27.0 on-host) read the peak at 78.19 in every binary, and the kernel at 86.3% × 78.19 ≈ 67.5.
  86.25% × 78.19 / 80.7 = 83.6%, the reading. V2's peak read 84.4–84.5 in all three binaries.
  Strsm passed criterion 9 on both hosts (V1 47.1%, V2 50.5% of 8× peak, REPORTED).
- **V1+V2 r2** was killed by a signal at 01:56:36Z during provisioning (rc=143; the cause is not
  established). Its teardown `down` refused, correctly, on an unreadable inventory. The verification
  then printed "fleet is down": this driver carried #201's fail-open grep, which `driver-c9g.sh`
  beside it did not. Cost Explorer reads c7g.16xlarge 5.85 h and c8g.48xlarge 5.84 h on 11-29 UTC.
  That is r1's 1.8 h plus r2's full 4 h TTL, so r2's fleet billed until the TTL, about $41.
- **V3 r1 and r2** never launched. EC2 was unreachable from the dev host at 01:56:37Z (`dial`
  errors), and their fail-closed verification said UNKNOWN, as it should.
- **Landing:** nothing lands. By the rule above, V1's kernel share is #210's next step, and the
  V3 pair is relaunched from a re-frozen tree. `driver-arm64.sh` now carries the fail-closed check.
