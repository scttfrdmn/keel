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
