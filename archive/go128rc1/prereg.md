<!-- Copyright 2026 Scott Friedman -->
<!-- SPDX-License-Identifier: Apache-2.0 -->

# go1.28rc1's compiler-placed VZEROUPPER against keel's ClearAVXUpperBits: predictions (#208, golang/go#80835)

**Why.** go1.28rc1 (tagged 2026-12-17) contains Austin Clements' CL 869767 (`9c9a26eb29`) and its
follow-up `56394b1b60`. The compiler now emits `VZEROUPPER` before the returns and calls of any
function that uses vectors wider than 128 bits, wherever the upper bits may be dirty.
`archsimd.ClearAVXUpperBits` moved to the experimental half of the API (`goexperiment.simd`),
outside the stable subset that go1.28 enables by default.

keel's position, from #188 on janus:
- one clear after each AVX-512 kernel removed a 2.2× (2x32) and 3.3× (4x32) pack penalty;
- a clear at every AVX Level-1 exit cost about 0.8 ns per call, making Sgemv 5–7% slower at
  64²–256² and Sdot 3% slower at n=256, so keel does not clear at Level-1 exits.

RC1's placement is the policy keel measured against. Clements asked (golang/go#78979, 2026-12-16)
for the experience report to be updated against RC1, and this A/B is that update.

**Apparatus.** Everything is unjudged, in janus's `measured` slot (i9-9960X Skylake-X, bare
metal), and run by `run-janus.sh`. The binaries are cross-built on the dev host with `-trimpath`,
each toolchain with its own `GOCACHE`.

That last point is not hygiene. A patched release toolchain keeps its `VERSION` string, which
is the build cache's tool ID for a release, so the first build of the "off" arm was served the
official compiler's cached objects: 49 `VZEROUPPER`s where there should have been 0. The shared
cache was purged, and every arm was rebuilt from empty caches.

| arm | toolchain | tree | VZEROUPPER in keel code (bench / block / root binaries) |
|---|---|---|---|
| A0 | official go1.28rc1, stock (no GOEXPERIMENT) | stable-subset port, no explicit clear | 49 / 21 / 40 |
| A1 | go1.28rc1 with compiler placement disabled, `GOEXPERIMENT=simd` | the port with keel's 8 explicit clears restored | 8 / 3 / 4 |
| A2 | go1.28rc1 with compiler placement disabled, stock | stable-subset port, no explicit clear | 0 / 0 / 0 |

- **"Placement disabled"** means one `return` at the top of each of `vzeroupperBeforeCall` and
  `vzeroupperBeforeRet` in `cmd/compile/internal/amd64/vzeroupper.go`, and nothing else.
- **Null control.** `./bench` cross-built for linux/arm64 by the official and the patched toolchain
  has an identical instruction stream (sha256 of the objdump text). The patch therefore touches
  only amd64 VZEROUPPER emission. Both toolchains report `go1.28rc1`, and this file is the
  disclosure.
- **The stable-subset port** is a scratch tree, not a commit. It changes:
  - build tags, to `goexperiment.simd || (go1.28 && goexperiment.simdstable)`;
  - `GetLo`/`GetHi` to `Lo`/`Hi`;
  - the `As*` bitcasts in the four `AbsWith` shims to `ToBits`/`BitsToFloat32|64`, which also exist
    in go1.27.4.
- **The port's correctness** on janus under stock RC1: every keel package passes, including the
  root package's 75 s suite, except two known failures. `internal/spill`'s Kernel8x12 pin reads 3
  spilled accumulators, not 5 (#208's first item, CL 866091). `tools/shapegen`'s emit test expects
  the clear line the port removed.

**Predictions.**
1. **Positive control.** In A2, the pack after a kernel call costs at least 2× the pack alone, for
   both 2x32 and 4x32. The cost is read as (kernel+pack − kernel) / pack. If this fails, the
   instrument cannot see the mechanism, and predictions 2–5 are void.
2. **A0 and A1 both remove it.** That ratio is ≤ 1.15 for both shapes in both arms.
3. **Level 1 at n=256: A0 is slower than A2.**
   - Sdot by 2–6%.
   - Sscal, Saxpy and Sasum by 1–6% each.
   - At n=4096 every routine is within ±1.5%. A1 matches A2 within ±1.5% at both sizes.
4. **Sgemv at 64², 128² and 256²: A0 is slower than A2 by 3–9%** in both N and T. This is #188's
   5–7% counter-result, now imposed by the compiler on every caller, because each row is a call to
   a wide-vector Level-1 function that now clears on return.
5. **Kernel benchmark: A0 and A1 agree within 1.5%** for 2x32 and 4x32, since both clear at the
   kernel's return. A2's magnitude has no prediction (#188 bisected it on SPR, GNR and Zen 5, not
   on janus).

Each comparison is a ratio of medians over 9 samples (3 passes × count 3), with the min–max of the
per-pass medians reported beside it.

## Result (2026-12-20, janus `measured` task 394, 702 rows, 0 co-tenant tasks, governor `performance`)

`tables.txt` has every cell. Medians are of 9 samples, with the per-pass range in brackets.

1. **Holds.** With no clear at all (A2), the pack after a kernel call costs **2.11×** the pack alone
   (2x32) and **3.15×** (4x32), each per-pass range within 0.02. That reproduces #188's 2.2×/3.3×.
2. **Fails as written, and the threshold was wrong.** A0 (compiler-placed) reads 1.19×/1.20× and A1
   (keel's explicit clears) 1.19×/1.19×, against a predicted ≤ 1.15. In every arm, the
   kernel+memmove+pack arm (memmove's AVX path ends in `VZEROUPPER`) reads 1.19–1.20× as well. So
   1.19 is this benchmark's clean-state floor. Both remedies reach it, and they match each other to
   0.01. The ≤ 1.15 came from #188's "1.0×", which this benchmark does not reproduce.
3. **Holds, except Sdot misses by 0.04 points.** At n=256, A0 is slower than A2 by:
   - Sdot +1.96% (predicted 2–6%);
   - Sasum +1.73%;
   - Sscal +1.31%;
   - Saxpy +1.25%.

   That is 0.22–0.33 ns per call. At n=4096 every routine is within +0.78%, and A1 matches A2
   within 0.41% at both sizes.
4. **Fails.** On Sgemv at 64²–256², A0 is slower than A2 by **+0.25% to +2.71%** (N: +0.88, +1.42,
   +0.25; T: +2.71, +1.95, +1.28), not the predicted 3–9%. Per row-call that is 0.1–0.3 ns.
   - #188's 5–7% was keel's own clear at every Level-1 exit, at about 0.8 ns per call. RC1's
     placement costs roughly a third of that.
   - **The October report's warning that every-return placement would cost 5–7% on Sgemv does not
     hold for the compiler's placement.** It must be corrected wherever it was cited.
5. **Holds.** The kernel benchmark agrees between A0 and A1 within 0.31% for both shapes. On janus,
   A2's kernel benchmark is within 0.34% of A0 too. SPR/GNR's large penalty (#188) does not appear
   on Skylake-X in this benchmark.

**What it means for keel on go1.28.** Dropping `ClearAVXUpperBits` and relying on the compiler
gives the same transition fix with no kernel cost, on Skylake-X. The price is ≤ 2% on n=256
Level-1 calls and ≤ 2.7% on small Sgemv. This is lab tier: one host, unjudged.
