![keel — pure-Go float32 BLAS, SIMD-accelerated linear algebra for Go](doc-site/assets/keel-hero.webp)

# keel

A pure-Go float32 BLAS subset built on Go's experimental SIMD support
(`GOEXPERIMENT=simd`, Go 1.27+; scalar path Go 1.26+). Kernels that inline, respect safepoints,
and parallelize on the caller's `GOMAXPROCS` — no cgo, no background
threads, deploys as a normal Go module.

**Status: v0.4.0.** keel implements every routine in Gonum's `blas.Float32` and `blas.Float64`
interfaces, with float64 performance gated and published ([release notes](../../releases/tag/v0.4.0)). The gated core (Levels 1 and 3, all six
phase gates P0–P5 green) was certified on amd64 and arm64 by judged `gate-p5` runs on
AWS at v0.2.0, with the certified rev named in its
[release notes](../../releases/tag/v0.2.0). v0.2.3, v0.2.4, v0.3.0 and v0.4.0 are not re-certifications. The published rows rest on judged pairs taken after v0.4.0's balanced partition: amd64 float32 at `e37aa43` (`archive/p5-balanced/`), amd64 float64 at `43ad90c` (`archive/p5-f64-balanced/`, #209), and arm64 at both elements at `ac8a91f` and `8fa6516` (`archive/p5-arm64-fomax/`, #210). Major is
still 0, so a minor bump may break the API. What keel does not do — and which parts of that are scheduled,
open or parked — is stated once, in
[Capabilities & limits](https://scttfrdmn.github.io/keel/limits/).

## Measured rates

Every number keel publishes carries its denominator (DESIGN.md §7 rule 7):
the CPU model, the peak measured on that same host in that same run, and the
OpenBLAS reference where one was available. The table below is re-measured by
`scripts/gate-p5.sh` on each benchmark host and the gate fails on a 5%
disagreement, so a stale row turns the gate red rather than passing unnoticed —
it cannot hide, which is not the same as it cannot exist. The table and the
caption under it are both written by `scripts/readme-numbers.sh` from a gate log,
so neither is typed and neither can drift from the other. Rows are keyed by CPU
model, never by hostname.

<!-- keel-numbers: begin -->
| CPU | benchmark | threads | GFLOP/s | denominator |
| --- | --- | --- | --- | --- |
| AMD EPYC 9R45 | Sgemm | 1 | 183.3 | 63.8% of 287.5 GFLOP/s, the 1-thread avx512 microkernel peak; pooled benchstat over N=2 archives, CI [183.1, 183.5] |
| AMD EPYC 9R45 | Sgemm | 8 | 1341 | 58.3% of 2300.0 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [1340, 1345] |
| AMD EPYC 9R45 | Ssyrk | 1 | 172.8 | 60.1% of 287.5 GFLOP/s, the 1-thread avx512 microkernel peak; pooled benchstat over N=2 archives, CI [172.7, 173.1] |
| AMD EPYC 9R45 | Ssyrk | 8 | 1256 | 54.6% of 2300.0 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [1256, 1262] |
| AMD EPYC 9R45 | Ssymm | 1 | 172.8 | 60.1% of 287.5 GFLOP/s, the 1-thread avx512 microkernel peak; pooled benchstat over N=2 archives, CI [172.7, 172.9] |
| AMD EPYC 9R45 | Ssymm | 8 | 1272 | 55.3% of 2300.0 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [1272, 1273] |
| AMD EPYC 9R45 | Strsm | 1 | 136.4 | 47.4% of 287.5 GFLOP/s, the 1-thread avx512 microkernel peak; pooled benchstat over N=2 archives, CI [135.9, 136.6] |
| AMD EPYC 9R45 | Strsm | 8 | 893.5 | 38.8% of 2300.0 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [862.4, 919.5] |
| AMD EPYC 9R45 | Ceiling/compute | 8 | 2290 | 99.6% of 2300.0 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [2290, 2292] |
| AMD EPYC 9R14 | Sgemm | 1 | 110.9 | 94.7% of 117 GFLOP/s, the 1-thread avx512 microkernel peak; pooled benchstat over N=2 archives, CI [110.7, 111] |
| AMD EPYC 9R14 | Sgemm | 8 | 816 | 87.1% of 936.4 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [809.7, 817.5] |
| AMD EPYC 9R14 | Ssyrk | 1 | 107.5 | 91.8% of 117 GFLOP/s, the 1-thread avx512 microkernel peak; pooled benchstat over N=2 archives, CI [107.1, 107.6] |
| AMD EPYC 9R14 | Ssyrk | 8 | 778.9 | 83.2% of 936.4 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [776.6, 781.2] |
| AMD EPYC 9R14 | Ssymm | 1 | 107 | 91.5% of 117 GFLOP/s, the 1-thread avx512 microkernel peak; pooled benchstat over N=2 archives, CI [107, 107.4] |
| AMD EPYC 9R14 | Ssymm | 8 | 800.2 | 85.4% of 936.4 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [797.8, 804.9] |
| AMD EPYC 9R14 | Strsm | 1 | 84.47 | 72.2% of 117 GFLOP/s, the 1-thread avx512 microkernel peak; pooled benchstat over N=2 archives, CI [84.35, 84.55] |
| AMD EPYC 9R14 | Strsm | 8 | 536.8 | 57.3% of 936.4 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [512.7, 567.6] |
| AMD EPYC 9R14 | Ceiling/compute | 8 | 934.5 | 99.8% of 936.4 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [934.3, 935.2] |
| Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz | Sgemm | 1 | 74.81 | 35.8% of 208.7 GFLOP/s, the 1-thread avx512 microkernel peak; pooled benchstat over N=2 archives, CI [74.72, 76.66] |
| Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz | Sgemm | 8 | 552.1 | 33.1% of 1669.6 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [551.7, 552.7] |
| Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz | Ssyrk | 1 | 74.26 | 35.6% of 208.7 GFLOP/s, the 1-thread avx512 microkernel peak; pooled benchstat over N=2 archives, CI [72.71, 75.3] |
| Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz | Ssyrk | 8 | 524.7 | 31.4% of 1669.6 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [523.4, 525.9] |
| Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz | Ssymm | 1 | 73.49 | 35.2% of 208.7 GFLOP/s, the 1-thread avx512 microkernel peak; pooled benchstat over N=2 archives, CI [72.61, 75.11] |
| Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz | Ssymm | 8 | 540.2 | 32.4% of 1669.6 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [539.7, 540.6] |
| Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz | Strsm | 1 | 47.55 | 22.8% of 208.7 GFLOP/s, the 1-thread avx512 microkernel peak; pooled benchstat over N=2 archives, CI [47.04, 48.14] |
| Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz | Strsm | 8 | 332.9 | 19.9% of 1669.6 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [332.4, 340.2] |
| Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz | Ceiling/compute | 8 | 1565 | 93.7% of 1669.6 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [1565, 1566] |
| Neoverse-V2 | Sgemm | 1 | 65.68 | 77.9% of 84.35 GFLOP/s, the 1-thread neon microkernel peak; pooled benchstat over N=2 archives, CI [65.61, 65.7] |
| Neoverse-V2 | Sgemm | 8 | 469.7 | 69.6% of 674.8 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [469.4, 469.8] |
| Neoverse-V2 | Ssyrk | 1 | 63.36 | 75.1% of 84.35 GFLOP/s, the 1-thread neon microkernel peak; pooled benchstat over N=2 archives, CI [63.34, 63.39] |
| Neoverse-V2 | Ssyrk | 8 | 458.5 | 67.9% of 674.8 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [458.3, 458.7] |
| Neoverse-V2 | Ssymm | 1 | 65.19 | 77.3% of 84.35 GFLOP/s, the 1-thread neon microkernel peak; pooled benchstat over N=2 archives, CI [65.09, 65.27] |
| Neoverse-V2 | Ssymm | 8 | 467.3 | 69.3% of 674.8 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [467.2, 467.5] |
| Neoverse-V2 | Strsm | 1 | 49.92 | 59.2% of 84.35 GFLOP/s, the 1-thread neon microkernel peak; pooled benchstat over N=2 archives, CI [49.71, 50.04] |
| Neoverse-V2 | Strsm | 8 | 341.1 | 50.6% of 674.8 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [340.2, 342.7] |
| Neoverse-V2 | Ceiling/compute | 8 | 674 | 99.9% of 674.8 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [673.8, 674.1] |
| Neoverse-V1 | Sgemm | 1 | 58.28 | 71.7% of 81.25 GFLOP/s, the 1-thread neon microkernel peak; pooled benchstat over N=2 archives, CI [58.16, 58.35] |
| Neoverse-V1 | Sgemm | 8 | 419.9 | 64.6% of 650.0 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [418.9, 420.9] |
| Neoverse-V1 | Ssyrk | 1 | 56.56 | 69.6% of 81.25 GFLOP/s, the 1-thread neon microkernel peak; pooled benchstat over N=2 archives, CI [56.52, 56.68] |
| Neoverse-V1 | Ssyrk | 8 | 413.8 | 63.7% of 650.0 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [413.7, 413.9] |
| Neoverse-V1 | Ssymm | 1 | 57.77 | 71.1% of 81.25 GFLOP/s, the 1-thread neon microkernel peak; pooled benchstat over N=2 archives, CI [57.71, 57.84] |
| Neoverse-V1 | Ssymm | 8 | 417.6 | 64.2% of 650.0 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [417.1, 418] |
| Neoverse-V1 | Strsm | 1 | 44.48 | 54.7% of 81.25 GFLOP/s, the 1-thread neon microkernel peak; pooled benchstat over N=2 archives, CI [44.27, 44.53] |
| Neoverse-V1 | Strsm | 8 | 301.9 | 46.4% of 650.0 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [298.6, 302.6] |
| Neoverse-V1 | Ceiling/compute | 8 | 583.5 | 89.8% of 650.0 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [582.5, 584] |
| Neoverse-V3 | Sgemm | 1 | 79.78 | 77.3% of 103.2 GFLOP/s, the 1-thread neon microkernel peak; pooled benchstat over N=2 archives, CI [79.61, 79.99] |
| Neoverse-V3 | Sgemm | 8 | 618 | 74.9% of 825.6 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [617.6, 618.3] |
| Neoverse-V3 | Ssyrk | 1 | 76.76 | 74.4% of 103.2 GFLOP/s, the 1-thread neon microkernel peak; pooled benchstat over N=2 archives, CI [76.61, 76.83] |
| Neoverse-V3 | Ssyrk | 8 | 602.5 | 73.0% of 825.6 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [601.9, 602.6] |
| Neoverse-V3 | Ssymm | 1 | 79.36 | 76.9% of 103.2 GFLOP/s, the 1-thread neon microkernel peak; pooled benchstat over N=2 archives, CI [79.27, 79.45] |
| Neoverse-V3 | Ssymm | 8 | 614.7 | 74.5% of 825.6 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [614.5, 614.8] |
| Neoverse-V3 | Strsm | 1 | 61.81 | 59.9% of 103.2 GFLOP/s, the 1-thread neon microkernel peak; pooled benchstat over N=2 archives, CI [60.81, 62.05] |
| Neoverse-V3 | Strsm | 8 | 416.6 | 50.5% of 825.6 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [415.6, 418.7] |
| Neoverse-V3 | Ceiling/compute | 8 | 824 | 99.8% of 825.6 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [823.7, 824.1] |
<!-- keel-numbers: end -->

<!-- keel-caption: begin -->
All 54 rows are one pooled `benchstat` estimator per cell, not a median of per-run medians: every sample a host contributed across its own era's archived runs (6 runs in all here) is pooled into a single population, and the median and 95% CI printed beside it are both read off that one population — `scripts/gate-p5.sh` at rev `736f05c` (the judged run, which dates this page) and `736f05c`, `ac8a91f`, `8fa6516`, `ac8a91f`, `8fa6516`, logs in `archive/p5-trsm-mb/judged-amd64-r1-736f05c.log`, `archive/p5-trsm-mb/judged-amd64-r2-736f05c.log`, `archive/p5-arm64-fomax/judged-r1b-f32-v1v2-ac8a91f.log`, `archive/p5-arm64-fomax/judged-r2-f32-v1v2-8fa6516.log`, `archive/p5-arm64-fomax/judged-r1b-f32-v3-ac8a91f.log`, `archive/p5-arm64-fomax/judged-r2-f32-v3-8fa6516.log` — at n=4096 square, `GOMAXPROCS` pinned to the threads column, `absent` governor on every host. Each cell names its own N, counting archives. Because the point and the interval come from the same estimator, every published value lies inside its own CI; the percent-of-peak denominator is pooled the same way, so the 1-thread and 8-thread rows for a routine are a ratio of like estimators. Rows from different CPUs are not comparable, because the peaks differ. A gate-p5 run measures one GOARCH, so no single run can judge this table: the rates pool every archive named above, while each host takes its verdicts from the first of the 2 judged runs named for that host. Two judged runs that grade one row differently are refused rather than averaged, because a verdict belongs to the gate that rendered it.

The 8-thread rows divide by 8x the 1-thread peak, which no host can reach: the clock drops with core count, so that share is a floor on how well the nest did and not a score. The bar below divides by a ceiling measured at 8 threads on the host itself, where the droop is inside the reading.

As the run that supplies each host its verdicts printed them, net of CI -- the reading a bar compares, not a ratio of the medians above -- as a share of each host's own 8-thread ceiling: AMD EPYC 9R45 36.9-58.3%; AMD EPYC 9R14 53.8-86.0%; Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz 21.1-35.2%; Neoverse-V2 50.4-69.6%; Neoverse-V1 50.1-71.8%; Neoverse-V3 50.3-74.9%. Those ceilings are 99.6%, 99.8%, 93.7%, 99.9%, 89.8% and 99.8% of 8x each host's own 1-thread peak -- a different factor per host, which is why the retired 6.0x cross-host ratio could rank a host that kept more of its own silicon below one that kept less. The ceilings' own rates are the `Ceiling/compute` rows of the table above, one per host, so criterion 9 re-measures each on the host whose CPU the row names -- until #113 they were caption-only, outside the region that gate re-measures, which made the one rate every judged share divides by the one rate nothing re-checked (§7 rule 7, and criterion 9 is what noticed).

9 of the 24 routine-host pairs those 48 routine rows form clear the bars scripts/gate-p5.sh enforces, net of confidence intervals: the judged routines are reported against each host's own measured 8-thread ceiling with no fraction in force (#6), or, on the 3 hosts with a landed registry row, their own registered baseline less the same margin (scripts/host-baselines.tsv), and Strsm's own >= x T8/T1 floor is RETIRED (#177, 2026-10-05): it was the same quantity the 6.0x cross-host floor was retired for, and it reddened a microkernel that improved both of its arms. A further 6 of those pairs are RECORDED as a candidate baseline in era famaxx86 (2) and fomax (4) and judged by nothing, so those rows are published as measurements and not as passes (#6). A further 8 pairs were measured under no bar at all -- that run predates the bars it would be judged by, which were derived from it -- so they are REPORTED and carry no verdict. A further 1 pair was NOISE-LIMITED: its own intervals cost more than the margin every bar is set by, so no bar could decide it and it carries no verdict (§5 rule 19). A second judged log of the same tree could not decide a row its owning log judged: keel-zen5 Strsm reads BASELINE in judged-amd64-r1-736f05c.log, which owns its verdict, and NOISE-LIMITED in judged-amd64-r2-736f05c.log. The 6.0x cross-host scaling floor these numbers were once judged against is retired -- it was rank-ordered against per-core efficiency, refusing the host that kept the most of its core peak.
<!-- keel-caption: end -->

**The denominator here is keel's own microkernel, not OpenBLAS.** No OpenBLAS
reference was taken at these thread counts, so the comparison DESIGN.md §7
rule 7 asks for is absent rather than unflattering, and the only bar these
rows are measured against is what keel's own AVX-512 microkernel achieved on
the same host in the same run. Read the percentages as "how much of its own
kernel does the blocked nest keep", not as a competitive result.

**Both denominators are measured with one core loaded, which cuts against the
8-thread column.** The 1-thread peak is taken with one core loaded, so it
includes a single-core boost clock the 8-thread arm does not get to keep;
multiplying it by 8 therefore asks the parallel nest to beat a clock it never
runs at. That is why the 8-thread percentages sit below the 1-thread ones on
every host, and it is one of the candidate reasons some of these ratios miss
the gate's own scaling floor — which ones is a fact about this run, so it is
stated in the generated caption above rather than described here, where the
earlier hand-written version of this clause named two hosts against a table
holding five shortfalls on three. Ruled 2026-08-17 (#66): the clock is
now measured rather than set, because the AWS fleet that replaced these three
desktops exposes no boost knob at all — so this handicap is disclosed rather than
removed, and these percentages stay a floor on the parallel nest's efficiency and
not an estimate of it.

### Float64 rates

`Dgemm`, `Dsyrk`, `Dsymm` and `Dtrsm` are measured by the same gate under `KEEL_ELEM=f64`
(#193), which re-measures this second table on each host by the same rule. Its denominator is
the 1-thread `FMARoof64` peak — `BenchmarkPeak`'s float64 twin — measured on the same host, so
its percentages are a float64 kernel against a float64 ceiling and are not comparable with the
float32 table's. Table and caption are written by `KEEL_ELEM=f64 scripts/readme-numbers.sh`.

<!-- keel-numbers-f64: begin -->
| CPU | benchmark | threads | GFLOP/s | denominator |
| --- | --- | --- | --- | --- |
| AMD EPYC 9R45 | Dgemm | 1 | 86.6 | 60.3% of 143.6 GFLOP/s, the 1-thread FMARoof64/avx512 peak; pooled benchstat over N=2 archives, CI [86.21, 86.95] |
| AMD EPYC 9R45 | Dgemm | 8 | 618.2 | 53.8% of 1149.2 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [613.3, 624.8] |
| AMD EPYC 9R45 | Dsyrk | 1 | 82.69 | 57.6% of 143.6 GFLOP/s, the 1-thread FMARoof64/avx512 peak; pooled benchstat over N=2 archives, CI [82.2, 82.92] |
| AMD EPYC 9R45 | Dsyrk | 8 | 596 | 51.9% of 1149.2 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [579.8, 607.4] |
| AMD EPYC 9R45 | Dsymm | 1 | 85.84 | 59.8% of 143.6 GFLOP/s, the 1-thread FMARoof64/avx512 peak; pooled benchstat over N=2 archives, CI [85.52, 86.05] |
| AMD EPYC 9R45 | Dsymm | 8 | 617 | 53.7% of 1149.2 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [609.7, 623.9] |
| AMD EPYC 9R45 | Dtrsm | 1 | 50.53 | 35.2% of 143.6 GFLOP/s, the 1-thread FMARoof64/avx512 peak; pooled benchstat over N=2 archives, CI [50.24, 50.77] |
| AMD EPYC 9R45 | Dtrsm | 8 | 477.1 | 41.5% of 1149.2 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [466.9, 482] |
| AMD EPYC 9R45 | Ceiling/compute | 8 | 1145 | 99.6% of 1149.2 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [1144, 1146] |
| AMD EPYC 9R14 | Dgemm | 1 | 53.55 | 91.5% of 58.52 GFLOP/s, the 1-thread FMARoof64/avx512 peak; pooled benchstat over N=2 archives, CI [53.4, 53.69] |
| AMD EPYC 9R14 | Dgemm | 8 | 372.8 | 79.6% of 468.2 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [366.2, 374.9] |
| AMD EPYC 9R14 | Dsyrk | 1 | 52.61 | 89.9% of 58.52 GFLOP/s, the 1-thread FMARoof64/avx512 peak; pooled benchstat over N=2 archives, CI [52.51, 52.74] |
| AMD EPYC 9R14 | Dsyrk | 8 | 370.1 | 79.1% of 468.2 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [360.7, 374.7] |
| AMD EPYC 9R14 | Dsymm | 1 | 51.8 | 88.5% of 58.52 GFLOP/s, the 1-thread FMARoof64/avx512 peak; pooled benchstat over N=2 archives, CI [51.47, 52.09] |
| AMD EPYC 9R14 | Dsymm | 8 | 367.9 | 78.6% of 468.2 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [364.8, 374.4] |
| AMD EPYC 9R14 | Dtrsm | 1 | 33.64 | 57.5% of 58.52 GFLOP/s, the 1-thread FMARoof64/avx512 peak; pooled benchstat over N=2 archives, CI [33.6, 33.67] |
| AMD EPYC 9R14 | Dtrsm | 8 | 259.7 | 55.5% of 468.2 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [255.2, 263.8] |
| AMD EPYC 9R14 | Ceiling/compute | 8 | 467.1 | 99.8% of 468.2 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [466.7, 467.5] |
| Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz | Dgemm | 1 | 33.87 | 32.4% of 104.4 GFLOP/s, the 1-thread FMARoof64/avx512 peak; pooled benchstat over N=2 archives, CI [33.76, 34.91] |
| Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz | Dgemm | 8 | 252.3 | 30.2% of 835.2 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [248.9, 254.7] |
| Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz | Dsyrk | 1 | 34.52 | 33.1% of 104.4 GFLOP/s, the 1-thread FMARoof64/avx512 peak; pooled benchstat over N=2 archives, CI [33.5, 34.66] |
| Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz | Dsyrk | 8 | 244.7 | 29.3% of 835.2 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [243.1, 245.6] |
| Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz | Dsymm | 1 | 34.62 | 33.2% of 104.4 GFLOP/s, the 1-thread FMARoof64/avx512 peak; pooled benchstat over N=2 archives, CI [33.43, 34.83] |
| Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz | Dsymm | 8 | 249.5 | 29.9% of 835.2 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [249.3, 249.7] |
| Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz | Dtrsm | 1 | 18.11 | 17.3% of 104.4 GFLOP/s, the 1-thread FMARoof64/avx512 peak; pooled benchstat over N=2 archives, CI [18.01, 18.19] |
| Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz | Dtrsm | 8 | 131.6 | 15.8% of 835.2 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [131.4, 132.4] |
| Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz | Ceiling/compute | 8 | 782.8 | 93.7% of 835.2 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [782.4, 783] |
| Neoverse-V3 | Dgemm | 1 | 39.97 | 77.5% of 51.6 GFLOP/s, the 1-thread FMARoof64/neon peak; pooled benchstat over N=2 archives, CI [39.93, 40] |
| Neoverse-V3 | Dgemm | 8 | 309.5 | 75.0% of 412.8 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [309.4, 309.6] |
| Neoverse-V3 | Dsyrk | 1 | 39.45 | 76.5% of 51.6 GFLOP/s, the 1-thread FMARoof64/neon peak; pooled benchstat over N=2 archives, CI [39.39, 39.5] |
| Neoverse-V3 | Dsyrk | 8 | 308.4 | 74.7% of 412.8 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [308.3, 308.5] |
| Neoverse-V3 | Dsymm | 1 | 39.8 | 77.1% of 51.6 GFLOP/s, the 1-thread FMARoof64/neon peak; pooled benchstat over N=2 archives, CI [39.77, 39.86] |
| Neoverse-V3 | Dsymm | 8 | 309.1 | 74.9% of 412.8 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [308.8, 309.1] |
| Neoverse-V3 | Dtrsm | 1 | 30.12 | 58.4% of 51.6 GFLOP/s, the 1-thread FMARoof64/neon peak; pooled benchstat over N=2 archives, CI [30, 30.22] |
| Neoverse-V3 | Dtrsm | 8 | 225.4 | 54.6% of 412.8 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [224.8, 225.9] |
| Neoverse-V3 | Ceiling/compute | 8 | 412 | 99.8% of 412.8 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [411.8, 412.1] |
| Neoverse-V2 | Dgemm | 1 | 31.84 | 75.4% of 42.22 GFLOP/s, the 1-thread FMARoof64/neon peak; pooled benchstat over N=2 archives, CI [31.81, 31.86] |
| Neoverse-V2 | Dgemm | 8 | 229.2 | 67.9% of 337.8 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [229.1, 229.4] |
| Neoverse-V2 | Dsyrk | 1 | 31.37 | 74.3% of 42.22 GFLOP/s, the 1-thread FMARoof64/neon peak; pooled benchstat over N=2 archives, CI [31.34, 31.4] |
| Neoverse-V2 | Dsyrk | 8 | 227.5 | 67.4% of 337.8 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [227.4, 227.6] |
| Neoverse-V2 | Dsymm | 1 | 31.71 | 75.1% of 42.22 GFLOP/s, the 1-thread FMARoof64/neon peak; pooled benchstat over N=2 archives, CI [31.66, 31.73] |
| Neoverse-V2 | Dsymm | 8 | 228.6 | 67.7% of 337.8 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [228.5, 228.8] |
| Neoverse-V2 | Dtrsm | 1 | 23.99 | 56.8% of 42.22 GFLOP/s, the 1-thread FMARoof64/neon peak; pooled benchstat over N=2 archives, CI [23.92, 24.03] |
| Neoverse-V2 | Dtrsm | 8 | 182.9 | 54.2% of 337.8 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [182.8, 183] |
| Neoverse-V2 | Ceiling/compute | 8 | 337.4 | 99.9% of 337.8 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [337.3, 337.5] |
| Neoverse-V1 | Dgemm | 1 | 30.24 | 74.5% of 40.61 GFLOP/s, the 1-thread FMARoof64/neon peak; pooled benchstat over N=2 archives, CI [30.21, 30.26] |
| Neoverse-V1 | Dgemm | 8 | 202.6 | 62.4% of 324.9 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [202.4, 202.8] |
| Neoverse-V1 | Dsyrk | 1 | 29.46 | 72.6% of 40.61 GFLOP/s, the 1-thread FMARoof64/neon peak; pooled benchstat over N=2 archives, CI [29.42, 29.49] |
| Neoverse-V1 | Dsyrk | 8 | 212.4 | 65.4% of 324.9 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [212.1, 212.5] |
| Neoverse-V1 | Dsymm | 1 | 30.02 | 73.9% of 40.61 GFLOP/s, the 1-thread FMARoof64/neon peak; pooled benchstat over N=2 archives, CI [29.98, 30.04] |
| Neoverse-V1 | Dsymm | 8 | 202.3 | 62.3% of 324.9 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [201.6, 202.5] |
| Neoverse-V1 | Dtrsm | 1 | 20.34 | 50.1% of 40.61 GFLOP/s, the 1-thread FMARoof64/neon peak; pooled benchstat over N=2 archives, CI [20.29, 20.57] |
| Neoverse-V1 | Dtrsm | 8 | 155.6 | 47.9% of 324.9 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [155.2, 156] |
| Neoverse-V1 | Ceiling/compute | 8 | 284.8 | 87.6% of 324.9 GFLOP/s, that same peak x 8 cores; pooled benchstat over N=2 archives, CI [283, 287] |
<!-- keel-numbers-f64: end -->

<!-- keel-caption-f64: begin -->
All 54 rows are one pooled `benchstat` estimator per cell, not a median of per-run medians: every sample a host contributed across its own era's archived runs (4 runs in all here) is pooled into a single population, and the median and 95% CI printed beside it are both read off that one population — `scripts/gate-p5.sh` at rev `43ad90c` (the judged run, which dates this page) and `43ad90c`, `ac8a91f`, `8fa6516`, logs in `archive/p5-f64-balanced/judged-r1-43ad90c.log`, `archive/p5-f64-balanced/judged-r2-43ad90c.log`, `archive/p5-arm64-fomax/judged-r1b-f64-ac8a91f.log`, `archive/p5-arm64-fomax/judged-r2-f64-8fa6516.log` — at n=4096 square, `GOMAXPROCS` pinned to the threads column, `absent` governor on every host. Each cell names its own N, counting archives. Because the point and the interval come from the same estimator, every published value lies inside its own CI; the percent-of-peak denominator is pooled the same way, so the 1-thread and 8-thread rows for a routine are a ratio of like estimators. Rows from different CPUs are not comparable, because the peaks differ. A gate-p5 run measures one GOARCH, so no single run can judge this table: the rates pool every archive named above, while each host takes its verdicts from the first of the 2 judged runs named for that host. Two judged runs that grade one row differently are refused rather than averaged, because a verdict belongs to the gate that rendered it.

The 8-thread rows divide by 8x the 1-thread peak, which no host can reach: the clock drops with core count, so that share is a floor on how well the nest did and not a score. The bar below divides by a ceiling measured at 8 threads on the host itself, where the droop is inside the reading.

As the run that supplies each host its verdicts printed them, net of CI -- the reading a bar compares, not a ratio of the medians above -- as a share of each host's own 8-thread ceiling: AMD EPYC 9R45 39.0-53.5%; AMD EPYC 9R14 52.9-77.7%; Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz 16.8-32.4%; Neoverse-V3 54.4-75.0%; Neoverse-V2 53.9-67.6%; Neoverse-V1 54.5-74.7%. Those ceilings are 99.6%, 99.8%, 93.7%, 99.8%, 99.9% and 87.6% of 8x each host's own 1-thread peak -- a different factor per host. The ceilings' own rates are the `Ceiling/compute` rows of the table above, one per host, so criterion 9 re-measures each on the host whose CPU the row names.

9 of the 24 routine-host pairs those 48 routine rows form clear the bars scripts/gate-p5.sh enforces, net of confidence intervals: the judged routines are reported against each host's own measured 8-thread ceiling with no fraction in force (#6), or, on the 3 hosts with a landed registry row, their own registered baseline less the same margin (scripts/host-baselines-f64.tsv), and Dtrsm is in that class with the other three and has never had a T8/T1 floor. A further 7 of those pairs are RECORDED as a candidate baseline in era f64init (3) and fomax64 (4) and judged by nothing, so those rows are published as measurements and not as passes (#6). A further 8 pairs were measured under no bar at all -- their gate lines read PASS only because NO FRACTION IN FORCE left nothing to fail -- so they are REPORTED and carry no verdict. A second judged log of the same tree could not decide a row its owning log judged: keel-zen5 Dsymm reads PASS in judged-r1-43ad90c.log, which owns its verdict, and NOISE-LIMITED in judged-r2-43ad90c.log. keel-zen5 Dsyrk reads PASS in judged-r1-43ad90c.log, which owns its verdict, and NOISE-LIMITED in judged-r2-43ad90c.log. keel-zen4 Dsyrk reads BASELINE in judged-r1-43ad90c.log, which owns its verdict, and NOISE-LIMITED in judged-r2-43ad90c.log.

As of this caption, `scripts/host-baselines-f64.tsv` registers a share baseline in era f64init (11) and fomax64 (12) for 23 of those 24 pairs (AMD EPYC 9R45 4 of 4; AMD EPYC 9R14 3 of 4; Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz 4 of 4; Neoverse-V3 4 of 4; Neoverse-V2 4 of 4; Neoverse-V1 4 of 4) and none for the other 1.
<!-- keel-caption-f64: end -->

## Why
Go has excellent float64 numerics (Gonum) and no maintained fast float32
story. The experimental `simd`/`archsimd` packages make preemption-safe
vector kernels possible for the first time; keel is a Goto/BLIS-style
SGEMM-centered BLAS subset built on them — and a field report on the
experiment (`docs/toolchain-notes.md`).

## Scope (v0)
Level 1 (`Sdot Sdsdot Saxpy Sscal Snrm2 Sasum Isamax Scopy Sswap Srot Srotg Srotm Srotmg`),
Level 2 (`Sgemv Sger Strmv Strsv Ssymv Ssyr Ssyr2`, banded `Sgbmv Stbmv Stbsv Ssbmv`,
packed `Stpmv Stpsv Sspmv Sspr Sspr2`),
Level 3 (`Sgemm` plus derived `Ssyrk Ssyr2k Ssymm Strsm Strmm`). Row-major, float32,
amd64 fast paths (AVX-512/AVX2) and arm64 fast paths (NEON, Level 1 and
Level 3), with a scalar fallback that builds on a stock toolchain. Target:
≥70% of single-threaded OpenBLAS SGEMM on AVX-512 hardware. What is out of
scope, split into commitments, scheduled work, upstream-gated items, one open
question and parked ideas:
[Capabilities & limits](https://scttfrdmn.github.io/keel/limits/) — the canonical
statement. `DESIGN.md` §1–2 carries the design rationale behind it.

## Using keel from Gonum

keel is a drop-in BLAS for [Gonum](https://www.gonum.org/), at float32 and, since #192,
at float64. One line at start-up routes every `blas32` (or `blas64`) call through it:

```go
import (
	"gonum.org/v1/gonum/blas/blas32"
	"gonum.org/v1/gonum/blas/blas64"
	"github.com/scttfrdmn/keel/gonumblas"
)

func init() {
	blas32.Use(gonumblas.Implementation{})
	blas64.Use(gonumblas.Implementation{})
}
```

All 35 `blas.Float32` routines run in keel, and 34 of the 35 `blas.Float64` routines do. The 35th is
`Dsdot`, which takes float32 vectors and has no keel twin, so it stays Gonum's. The float64 routines
are tested to the same three-check standard as float32, and their performance is gated and
published, in [Float64 rates](#float64-rates) (#193, #203). Where keel and Gonum differ on an edge
case of the interface's contract (a negative stride on `Sscal`, an empty `Sgemv`), the
adapter hands that call to Gonum, so code written against Gonum keeps its behaviour.
Where Gonum is wrong, the adapter keeps keel's answer: `Ssyrk` at `beta = 0`
([gonum#2129](https://github.com/gonum/gonum/issues/2129)), `Sger` and `Dger` with a negative
stride on amd64 ([gonum#2105](https://github.com/gonum/gonum/issues/2105)), and `Sdsdot`, which Gonum
rounds twice and which returns 0 rather than `alpha` when `n = 0`
([gonum#2130](https://github.com/gonum/gonum/issues/2130)). Results agree with Gonum within keel's
tolerance model rather than bit-for-bit, because keel's kernels sum in a different
order and fuse multiply-adds. `keel/gonumblas` is its own module
(`github.com/scttfrdmn/keel/gonumblas`), so the core `keel` module does not depend on
Gonum at all; only the adapter does.

## Building
```
GOEXPERIMENT=simd go build ./...   # fast paths (Go 1.27+, see doc-site/troubleshooting.md)
go build ./...                     # scalar-only, stock toolchain (Go 1.26+)
make test                          # or: gate-p0 … gate-p5
```

## Project management
GitHub milestones = phases P0–P5 (DESIGN.md §4); each has an umbrella issue
with the task checklist and gate criteria. `scripts/bootstrap-github.sh`
creates the repo, labels, milestones, issues, and project board.

## License
Apache-2.0 — Copyright 2026 Scott Friedman. See `LICENSE` and `NOTICE`.
