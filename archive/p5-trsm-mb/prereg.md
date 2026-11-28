<!-- Copyright 2026 Scott Friedman -->
<!-- SPDX-License-Identifier: Apache-2.0 -->

# Judged pairs after Strsm's MB=128 (#37): predictions

**Why.** `8de1523` shipped MB=128 for Trsm (`archive/trsm-mb-b/`), which moves the README's Strsm
rows on all six hosts. Scott, 2026-11-26: "float32 now, f64 later". The float64 rows are #209's,
in a separate pass.

**Runs.** Three fleets, each run r1 then r2 on one frozen tree: amd64, V1+V2 and V3. Each driver is
`archive/p5-balanced/`'s, byte-identical in code apart from its header and SELF.

**Predictions for r1** (r2 is predicted to reproduce r1). Each band is the README value × stage B's
Strsm delta, ±3%:

| host | row | README | stage B | band |
|---|---|---|---|---|
| Skylake-SP | Strsm 1T / 8T | 38.16 / 267.9 | +24.0 / +22.1% | 45.9–48.7 / 317–337 |
| Zen 5 | Strsm 1T / 8T | 125.2 / 829.0 | +12.1 / +9.3% | 136–145 / 879–933 |
| Zen 4 | Strsm 1T / 8T | 75.08 / 488.6 | +11.6 / +7.9% | 81.3–86.3 / 511–543 |
| V1 | Strsm 1T / 8T | 43.11 / 290.0 | +5.0 / +4.9% | 43.9–46.6 / 295–313 |
| V2 | Strsm 1T / 8T | 49.55 / 335.8 | +1.9 / +1.6% | 49.0–52.0 / 331–351 |
| V3 | Strsm 1T / 8T | 60.63 / 393.5 | +2.3 / +3.2% | 60.2–63.9 / 394–418 |

1. **Gates:** each fleet's era is the one its driver checks. gate-p4 and gate-p3 are GREEN, and
   `-race` is clean.
2. **Rates:** every Strsm rate is in its band. Every Sgemm, Ssyrk, Ssymm and Ceiling row passes
   criterion 9, since MB cannot reach them.
3. **Criterion 9 FAILs** fall only on Strsm rows, and must include Skylake-SP 1T and 8T and Zen 5
   and Zen 4 1T. Those are past README_TOL with tight intervals.
   - Zen 5 and Zen 4 8T may pass despite moving 8–9%, because Zen Strsm 8T is noise-limited and
     criterion 9 also requires disjoint intervals.
   - V1, V2 and V3 pass, since they move ≤ 5%.
4. **Shares:** every judged share passes its registered baseline.
5. **Reproduction:** r2 reproduces every r1 share within 5%.

**REFUTED if** any of these happens:
- a sub-gate is RED;
- a FAIL appears outside the Strsm rows;
- a Strsm rate falls below its README value.

**Landing:**
- superseded and canonical rows in `readme-archives.tsv`;
- `readme-numbers.sh` over the new logs;
- the moved Strsm share baselines re-landed.

## Result (`736f05c`, `judged-{amd64,arm64,c9g}-r{1,2}-736f05c.log`): REFUTED, by the toolchain, not by MB

Six runs on three fleets, each verified down by a readable inventory. Built with **go1.27.4**, where
every earlier judged run used go1.27.3. That difference turned out to be the story.

**Strsm, the subject: 23 of 24 readings in band.**

| host | 1T r1 / r2 | band | 8T r1 / r2 | band |
|---|---|---|---|---|
| Skylake-SP | 47.3 / 47.6 | 45.9–48.7 ✓ | 332.4 / **340.3** | 317–337 (r2 ✗, +3.3) |
| Zen 5 | 136.1 / 136.6 | 136–145 ✓ | 880 / 897 | 879–933 ✓ |
| Zen 4 | 84.4 / 84.5 | 81.3–86.3 ✓ | 536.5 / 536.8 | 511–543 ✓ |
| V1 | 45.0 / 45.0 | 43.9–46.6 ✓ | 302.9 / 303.2 | 295–313 ✓ |
| V2 | 50.6 / 50.8 | 49.0–52.0 ✓ | 342.0 / 342.0 | 331–351 ✓ |
| V3 | 61.6 / 62.0 | 60.2–63.9 ✓ | 414.6 / 414.9 | 394–418 ✓ |

**Criterion 9** failed on Skylake-SP 1T and 8T, Zen 5 1T and Zen 4 1T, the four required rows, in
both runs. The Zen 8T rows passed through their noise, as allowed. **V3 8T also failed:** +5.4%,
just past README_TOL, against a predicted pass.

**The two refuting clauses fired on arm64 only, and both trace to go1.27.4's code placement** (#210,
T31, `archive/go1274-layout/`):
- **`rate/Sscal/n=1048576` regressed on V1, V2 and V3,** about 43%, in both runs: V2 5.37 against a
  baseline of 9.39. `neonScal`'s instructions are byte-identical under both toolchains. Its loop
  moved from inside one 64-byte block to across two. A same-host A/B on pollux reproduces it: 12.93
  against 10.35 GFLOP/s.
- **V1's gate-p3 is RED:** its 5x16-pb kernel share is 83.6% against a bar of 83.7% (baseline
  86.25%). `KernelPB5x16` moved too, identical instructions at entry offset 0 → 16 mod 64. That is a
  plausible cause, not separately attributed.

**Landing.** The **amd64 pair is clean:** gate-p4 and gate-p3 GREEN in both runs, with the only FAILs
the predicted Strsm criterion-9 rows. Its Strsm rows land now. **The arm64 pairs do not:** a sub-gate
RED and an out-of-subject FAIL make them unfit as README sources. They wait on #210's decision about
which toolchain the arm64 rows describe.
