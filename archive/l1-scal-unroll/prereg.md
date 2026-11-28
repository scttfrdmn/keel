<!-- Copyright 2026 Scott Friedman -->
<!-- SPDX-License-Identifier: Apache-2.0 -->

# A placement-robust arm64 Sscal (#210): predictions

**Why.** Under go1.27.4, arm64 Sscal runs 20–43% slower than under go1.27.3, with byte-identical
code. Nine `-randlayout` seeds on pollux show a two-mode rate, 12.96 or 10.36 GFLOP/s, set by the
48-byte loop's start mod 32: it spans two or three 32-byte fetch blocks per iteration
(`archive/go1274-layout/`, T31 as corrected).
- Sscal is the only judged L1 routine that is layout-sensitive at L2 size. It does one FMUL per 4
  floats, the least work per iteration of any of them.
- Scott, 2026-11-28: "Make loops placement-robust".

**The change** (branch `exp-scal-unroll`). `neonScal` processes 4 vectors (16 floats) per
iteration, as `neonDot` does, with the same `>` loop guard (T19) and exact-fit epilogue, and the
existing one-vector loop and partial tail below that. Scal is elementwise, so results are
bit-identical whatever the unroll. The fetch cost per float drops by about 4×, whatever the
alignment.

**Run** (local, pollux, pueue measured slot, Cortex-X925 core 9). The same nine `-randlayout`
seeds (0–8) under go1.27.4, plus the default layout under go1.27.3, 2 rounds each.
BenchmarkL1{Sdot, Saxpy, Sscal, Sasum, Snrm, Isamax} at n=65536 and 1048576.

**Predictions:**
1. **Correctness:** internal/l1's differential tests and the root L1 suite pass on both toolchains.
   The arm64 spill audit stays bounds-check-clean.
2. **Robust:** across the 10 layouts, Sscal at n=65536 has a spread (max/min − 1) **≤ 2%**,
   against 25% today.
3. **Not slower:** every layout reads **≥ 12.9 GFLOP/s** at n=65536, today's fast mode.
4. **Controls:** the five untouched routines stay within the band their nine-seed sweep showed
   before the change.

**What follows.** If 2–4 hold, the same A/B runs on the judged Gravitons (V1/V2/V3). After that the
arm64 judged pairs re-derive the README's arm64 Strsm and L1 rows on current go1.27.4. If 2 fails,
unrolling does not make the loop placement-robust, and the cause is re-opened rather than patched
further.

## Result, pollux (`dd78e0a`; `pollux-l1-randlayout-{before,after}.txt`): placement-robust, and 33% faster than the old fast mode

There were 10 layouts × 2 rounds per arm: nine go1.27.4 `-randlayout` seeds plus go1.27.3 default.
Cortex-X925 core 9, pueue measured slot.

| routine | before: min–max, spread | after: min–max, spread |
|---|---|---|
| **Sscal n=65536** | 10.34–12.94, **25.1%** | **17.23–17.25, 0.1%** |
| **Sscal n=1048576** | 10.30–12.96, **25.8%** | **17.25–17.28, 0.2%** |
| Sdot n=65536 | 30.39–30.93 | 30.89–30.95 |
| Saxpy n=65536 | 15.46–15.55 | 15.51–15.54 |
| Sasum, Isamax (both n) | ±0.4% | ±0.2% |
| Sdot / Saxpy n=1M (memory) | 7.3% / 6.0% spread | 6.6% / 4.3% |

1. ✓ **Correctness.** internal/l1 and the root suite pass on both toolchains. The arm64 spill audit
   shows 0 stack refs and 0 bounds-check exits; the loop is 36 instructions for 4 FMULs, 20 of
   them shim anchor NOPs.
2. ✓ **Robust:** a 0.1% spread, against the predicted ≤ 2%.
3. ✓ **Not slower:** at least 17.23 everywhere, against the predicted ≥ 12.9. That is +33% over the
   old fast mode and +67% over the slow one.
4. ✓ **Controls**, for **four of the five**, stay inside their old bands. **Snrm2 was never measured.** The
   filter named `Snrm`, and the benchmark is `BenchmarkL1Snrm2`, so the anchored pattern matched nothing. The
   name came from a listing whose `[A-Za-z]+` stopped at the digit. That is the case `a corpus glob fails in
   both directions` names. The same holds for the "before" sweep: its "flat" reading for Snrm2 was never taken.

Not pre-registered: the unrolled loop is faster than the old loop at its *best* placement. So the
one-vector loop was front-end-bound even when it fit two fetch blocks, not only when it fit three.

## Stage B: the judged Gravitons (`driver-graviton.sh`), predictions

main `d49ae6b` (O) against the branch (N), stock go1.27.4, on V1 c7g.16xlarge, V2 c8g.48xlarge and
V3 c9g.48xlarge. The routines are BenchmarkL1{Sdot, Saxpy, Sscal, Sasum, Snrm, Isamax} at n=65536 and
1048576, 1T on core 2, 4 `-randlayout` seeds × 3 per arm.

1. **Robust:** N's Sscal spread across its 4 seeds is ≤ 2% on each host at both sizes.
2. **Not slower anywhere:** N's Sscal median is at least O's *best* seed on each host at both sizes,
   so the fix beats the old loop at its luckiest placement too.
3. **Controls:** the five untouched routines' N/O medians are within ±3%.

**Not predicted, stated:** V1's gate-p3 kernel share (83.6% against a bar of 83.7% at `736f05c`) is a
`KernelPB5x16` placement effect, plausibly, and this change does not address it. Whether the
re-derivation pairs that follow clear it is unknown. Those runs, not this one, are what read it.

**Stage B, first attempt (`e5e0496`, `run-graviton-e5e0496-aborted.log`): stopped by the fail-fast.** The same `Snrm`
filter produced 30 of 36 rows on seed 1 on all three hosts, and each host stopped within 4 minutes. That is the
guard doing its job, at the cost of one short launch. The filter now names `Snrm2`, and a local positive control
returns all 12 routine × size cells. The predictions above are unchanged.
