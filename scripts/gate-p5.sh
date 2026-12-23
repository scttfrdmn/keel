#!/usr/bin/env bash
# Gate P5 — DESIGN.md §4/P5. Exits 0 only when every criterion for the phase
# holds, and there is no override flag. P5 is the last phase, so here "blocks
# the next phase" means blocks the release.
#
# The 240 lines of front matter that used to sit here — what each criterion
# measures, what this gate refuses to decide, and the judgement call behind
# every threshold below — moved verbatim to docs/gates.md, section "P5", on
# 2026-08-16. Nothing was summarised and no criterion renumbered; the move was
# for size, scripts/ having reached 1.61x the shipping library with these four
# headers its largest single lever. The thresholds themselves still
# live only here, in code.
set -euo pipefail

cd "$(dirname "$0")/.."
# shellcheck source=scripts/remote.sh
source scripts/remote.sh
# shellcheck source=scripts/bench.sh
source scripts/bench.sh
# shellcheck source=scripts/roofline.sh
#
# NEW HERE (p2 and p3 always had it), because the scaling aggregate now calls
# `fleet_coverage`. An undefined function is the one defect shellcheck cannot see, so the
# consequence was MEASURED rather than reasoned: without this line, `$(fleet_coverage ...)`
# under this gate's own `set -euo pipefail` expands to the empty string and does NOT abort
# — the failing command is inside the substitution — so a fleet that cleared every bar
# renders `UNMEASURED 0 of 3 ... could not be judged; the other 3 cleared`, a verdict
# contradicted by its own counts. `command not found` does reach stderr: not silent,
# unattributable, which in a 900-line gate log is one line's difference.
source scripts/roofline.sh
# shellcheck source=scripts/gate-lib.sh
source scripts/gate-lib.sh
# The null-change witness (#155, docs/gate-arm64-port.md unit 1). Inert unless KEEL_REPLAY is
# set — with it empty this source defines nothing and returns, so a normal run is byte-unchanged.
# shellcheck source=scripts/gate-replay.sh
source scripts/gate-replay.sh

# pass/fail/unmeasured/info come from scripts/remote.sh, which every gate sources
# above: they were copied into all six gates and only one copy applied
# VERDICT_STAMP. FAIL is this gate's own counter; those helpers only raise it.
FAIL=0

# ------------------------------------------------------------ P5's own bars
# The shape and the thread count DESIGN.md §4/P5 names, and the floor it sets.
P5_SIZE=4096
P5_THREADS=8

# THE 6.0x FLOOR IS RETIRED and the judged class is compared to a ceiling this gate
# measures on the host under test (ruling on #6, 2026-08-20). DESIGN.md §4/P5 carries
# the whole of it and is the authority: the rank inversion that falsified the floor,
# why the compute arm is measured AT 8 threads, why the memory term is not yet inside
# the min() and why that omission is in the strict direction, and how CEIL_FRACTION was
# derived. Not restated here — a criterion whose reasoning lives in two places has one
# witness and two things to keep in step (§5 rule 10).
#
# Retained only as the value the disclosure names as retired, never as a comparison:
SCALE_FLOOR_RETIRED=6.0
# SUSPENDED TO EMPTY 2026-10-05 at era ceil8's boundary, retiring the 44.2 typed 2026-08-22,
# and TYPED AGAIN 2026-10-06 from that boundary run's own rows (ruled on #177; DESIGN.md §4/P5
# carries the whole of it and is the authority). The suspension was required because two changes
# landed together and an era boundary is the only place they may: Strsm JOINED this class from
# the retired ratio criterion, and every judged baseline gained the DISPATCHED SHAPE in its key.
# Either one alone makes the 44.2 era's references unusable -- not wrong, measured by another
# instrument on another kernel -- so the transition run REPORTED and this is the reviewed commit
# that types the value. That cost six passing verdicts and three reds; §5 rule 16(c)'s price for
# an amendment that also retires reds, paid rather than argued around.
# readme-numbers.sh reads this line back verbatim, so both files change together.
#
# THE ARGMIN IS keel-gvt4's Strsm AND IT IS THE NOISIEST OF THE EIGHT ROWS -- stated at the
# constant because it is the one thing a reader should distrust about it. Strsm had never had a
# share before this amendment, so it arrived as the fleet's lowest row with N=1. It was NOT
# typed from that draw: the share was RECOMPUTED from the two earlier 3x24 draws rather than
# re-measured, since both runs took the 8-thread rate and the ceiling and only the division is
# new (archive/arm64-ceil8-transition/README.md carries the table and the positive control --
# reading the transition run's own archive back through the same path reproduces its printed
# 45.4 and 61.2 exactly). Three draws: 45.8 / 45.0 / 45.4, median 45.4, which is also this run's
# row -- so the bar does not depend on which estimator types it, and that coincidence is the
# reason this value is landable at all.
CEIL_FRACTION=42.8
# The CPU models whose judged rows DERIVED CEIL_FRACTION. Named because the
# BASELINE-REGISTERED class below turns on whether a criterion's reference artifact
# predates the host's admission, and for these it does not — they ARE the artifact.
# So they stay on the fleet bar, and only hosts outside this set are registry-governed.
# Per-host convergence for them is a post-tag option, not part of #6 (ruled 2026-08-21).
# NARROWED to two models with 51.0: Xeon 6975P-C derived 57.8 and derived nothing here,
# gnr having dropped to characterization, which DESIGN.md §4/P5 rules is "never mixed into
# the citable set". Leaving it would put a future Intel host on a bar two Zen models set.
#
# REPLACED WHOLE 2026-10-06, and this is NOT a narrowing like the one above -- it is the set
# changing ISA, because the bar did. 42.8 is derived from eight NEON rows on two Graviton parts,
# and #155 ruling 2 (which gate-p3 already enforces for peak/*) holds that a bar travels with
# its derivation set and never across ISAs. Leaving the two Zen models here would hand AVX-512
# silicon a threshold no AVX-512 row set -- the same category error in the other direction.
#
# WHAT IT COSTS, since the amd64 fleet is the one that loses a fleet bar: keel-skx and both Zen
# models become REGISTRY-governed with no ceil8 row, so each renders BASELINE once on its next
# judged run and registers from its own rows. They would do that anyway -- era ceil8 opened and
# no amd64 run has happened in it -- so this changes which SENTENCE they get, not whether they
# are judged. The direction is per-host convergence, which this comment has called a post-tag
# option since 2026-08-21; it arrives for amd64 by consequence rather than by decision.
#
# AND IT IS WHY THE TRANSITION RUN'S EIGHT CANDIDATE ROWS ARE DELIBERATELY NOT LANDED. A host
# inside this set WITH a registry row for the same criterion and era resolves `conflict` -> FAIL
# (two artifacts claiming one host, reported rather than resolved by precedence). Landing those
# rows would therefore convict both Neoverse hosts on every share row. They stay in
# archive/arm64-ceil8-transition/ as the proposal they are.
CEIL_DERIVED_FROM="Neoverse-V1|Neoverse-V2"
# The era CEIL_FRACTION was typed in. The derivation line names it, not $P5_ERA: printed
# from the current era it claimed 42.8 came from famax's founding run, which it did not.
CEIL_FRACTION_ERA=ceil8
# The margin between a registered baseline and the bar it sets; the registry it is
# subtracted from is named below, once the exercise seam has decided which one that is.
#
# THE MARGIN IS CEIL_FRACTION'S OWN, not a second constant with a second justification:
# 53.6 - 2.6 = 51.0 was the derivation this gate printed while that bar stood, so a per-host
# bar is the fleet bar's construction applied to a different baseline rather than a new kind
# of threshold. One number, stated once, reused — which also means a future re-argument of
# the margin moves both bars together instead of leaving them to drift apart.
#
# NOT SUSPENDED with the two bars above, and the asymmetry is the point: 2.6 points is an
# INPUT to their formula, a declared slack, not an output of the run they are derived from —
# so the circularity clause has nothing to say about it and re-deriving it from the rows it
# governs is the one thing it must not do. What suspends it this era is the artifact: both
# registries are header-only for `pinned8` (`scripts/host-baselines.tsv`,
# `scripts/judged-runs.tsv`), so the branch that subtracts it cannot execute until a
# baseline lands, and the bar-typing commit restates all three together with one derivation
# block so the margin is never printed beside an argmin it did not come from.
BASELINE_MARGIN=2.6
# ---- the instrument exercise for this class (#6, ruled 2026-08-21)
#
# KEEL_INSTRUMENT_BASELINE_DIR=<dir> reads the class's three tracked artifacts from <dir>
# instead of scripts/. It is a knob in judging code and gate-p2's exercise banner is
# right that a knob usually proves only the knob — so here is why the induction cannot
# come from outside, which is the test gate-p3's KEEL_INSTRUMENT_WIDEN_CI had to pass to
# be authorized (#86) and the reason that one exists at all.
#
# The class's three states are selected by the CONTENTS OF TWO TRACKED FILES, and every
# route to varying tracked content from outside this gate is closed BY OTHER CHECKS THIS
# GATE ENFORCES, all of them correctly:
#
#   - editing scripts/*.tsv in place makes the tree dirty, and the dirty-tree criterion
#     below refuses to run the delegated chain at all (`git archive HEAD` would ship
#     something nobody committed);
#   - a second checkout with different rows is a registered worktree, and
#     assert_no_strays fails on one with no allowlist and no exemption (ruled
#     2026-08-14, #63);
#   - the shim route that drives the dead-host branch cannot reach this one: an `ssh`
#     that refuses a host makes the host unmeasurable, and what this class needs is a
#     host that measures FINE and has no reference to be judged against.
#
# So the choice is a seam or a branch that never executes until the era-founding
# campaign, and an unexecuted branch in the instrument that issues the certificates is
# what this whole apparatus exists to distrust. What the seam CANNOT do is decide
# anything: it substitutes inputs and touches no comparison, no margin and no tally, so
# a state it renders is still the shipped code's reading of the rows it was handed.
#
# It fails closed on the forgery axis rather than trusting the caller to stamp: without
# KEEL_INSTRUMENT_EXERCISE this run would judge hosts against a substituted registry and
# still be able to sign `gate-p5: GREEN`, so the substitution is refused outright before
# any host is contacted. Nothing beyond scripts/exercise-baseline.sh is expected to set
# either variable, and that script is the only caller.
INSTRUMENT_EXERCISE="${KEEL_INSTRUMENT_EXERCISE:-}"
BASELINE_DIR=scripts
if [[ -n "${KEEL_INSTRUMENT_BASELINE_DIR:-}" ]]; then
  if [[ -z "$INSTRUMENT_EXERCISE" ]]; then
    echo "gate-p5: KEEL_INSTRUMENT_BASELINE_DIR is set and KEEL_INSTRUMENT_EXERCISE is not," >&2
    echo "gate-p5: so this run would judge every host against a substituted baseline registry" >&2
    echo "gate-p5: and still be able to sign a verdict. Refusing before contacting a host." >&2
    exit 2
  fi
  if [[ ! -d "$KEEL_INSTRUMENT_BASELINE_DIR" ]]; then
    echo "gate-p5: KEEL_INSTRUMENT_BASELINE_DIR='$KEEL_INSTRUMENT_BASELINE_DIR' is not a directory." >&2
    echo "gate-p5: An unreadable substitution reads as an empty registry, which is one of the" >&2
    echo "gate-p5: states an exercise means to drive, so it may not be reached by accident." >&2
    exit 2
  fi
  BASELINE_DIR="$KEEL_INSTRUMENT_BASELINE_DIR"
fi
# The registry a registry-governed host is judged from; scripts/host-baselines.tsv
# carries the design. BASELINE_WITNESS is what spends a host's one BASELINE — tracked,
# keyed (cpu_model, era), so it reads the same on a fresh clone as on the operator's
# machine, which the build/ glob it replaces did not (#114). BASELINE_ERAS scopes every
# baseline to the instrument that produced it, so a changed instrument renders BASELINE
# fleet-wide once instead of booking the methodology delta against each host as drift
# (ruled 2026-08-21, #6).
BASELINE_REGISTRY="$BASELINE_DIR/$(reg_file host-baselines)"
BASELINE_WITNESS="$BASELINE_DIR/$(reg_file judged-runs)"
BASELINE_ERAS="$BASELINE_DIR/$(reg_file measurement-eras)"
# The README's sample provenance (#165). NOT under $BASELINE_DIR: the instrument-exercise seam
# substitutes the three baseline artifacts to drive the BASELINE-REGISTERED class, and this file
# feeds criterion 9's reference interval instead -- a different criterion, not part of that
# exercise, so putting it behind the same knob would widen the seam for no gain.
README_ARCHIVES="scripts/$(reg_file readme-archives)"
P5_REV="$(git rev-parse --short HEAD 2>/dev/null || echo unknown)"
# RUN-STAMPED, not merely rev-stamped, because baseline_candidate APPENDS. Two runs at one
# rev piled into one file with nothing in it to tell a clean run's rows from a contaminated
# run's, and column 6 is the archive a witness is recomputable from -- so landing it pins a
# permanent registry row to whichever run got there first (2026-08-29).
BASELINE_CANDIDATES="build/baseline-candidates-$P5_REV-$RUN_STAMP.tsv"
WITNESS_CANDIDATES="build/witness-candidates-$P5_REV-$RUN_STAMP.tsv"
# Resolved once, and empty is a legitimate answer meaning "this tree's era ledger does not
# resolve" — checked as its own criterion below rather than defaulted, because defaulting
# would judge under whichever era happened to parse.
P5_ERA="$(era_current "$BASELINE_ERAS" "${KEEL_GOARCH:-amd64}")" # eras are per-arch (§5 rule 17, #200)
# A DERIVED BAR DOES NOT CROSS AN ERA (§5 rule 17(d)). CEIL_FRACTION was typed from eight NEON
# rows in ceil8, under the old ceiling instrument; arm64 now judges in famax, whose ceiling is the
# family-max loop (#198). So in famax the fraction is suspended to EMPTY, the branch every era
# boundary has used: the founding run REPORTS, a reviewed commit types famax's bar from that run's
# rows, and the next run is the first judged one. amd64 stays in ceil8, where 42.8 was derived and
# where its derivation set has no amd64 host anyway.
#
# famax's bar, TYPED 2026-10-28 from its founding run (judged r1, 085f23e,
# archive/p5-arm64-famax/) by the precedent construction: the lowest of the eight admissible
# judged rows net of both intervals (keel-gvt4 Strsm, 49.6) less BASELINE_MARGIN, so 47.0.
case "$P5_ERA" in
  "$CEIL_FRACTION_ERA") ;;
  # RETIRED 2026-11-05 for per-host baselines (Scott's ruling on #206): one fraction across every
  # routine is set by Strsm, which the balanced partition does not move, so a regression of V2
  # Sgemm back to the unbalanced 64.8% would clear 47.0 by 17.8 points. Both Graviton models leave
  # the derivation set and are judged by their own registered rows, as V3 and every amd64 host are.
  famax) CEIL_FRACTION="" CEIL_DERIVED_FROM="" CEIL_NONE_WHY="judged per host: era famax's fleet bar (47.0%, typed 2026-10-28) is RETIRED for per-host baselines (ruled 2026-11-05, #206), because a fleet fraction is set by Strsm and cannot see a GEMM-shaped regression. Every host here is judged by its own registered row in scripts/host-baselines.tsv, less BASELINE_MARGIN" ;;
  # A suspended bar takes its derivation set with it (§5 rule 17(d)). Left set, it kept V1/V2
  # `fleet` in fomax and fomax64, where no bar is in force, so their shares were never founded (#210).
  *) CEIL_FRACTION="" CEIL_DERIVED_FROM="" ;;
esac

# ONE JUDGED CLASS as of 2026-10-05 (ruled on #177; DESIGN.md §4/P5). There were two
# (criterion 1, ruled 2026-08-12): GEMM-shaped nests over independent tiles here, and Strsm --
# whose diagonal solves carry a dependency chain the others do not -- on a T8/T1 ratio of its
# own. THE SPLIT WAS AN ARGUMENT AGAINST A FIXED CROSS-HOST RATIO AND WAS IMPORTED TO THE WRONG
# SUCCESSOR: a share asks what fraction of what this host demonstrably offers eight threads a
# routine got, which is well defined for any routine and makes no claim about its parallelism
# model at all. So P5_MEASURED is GONE rather than empty -- a retired class left as an empty
# string is a fossil with a sed-reader -- and Strsm is judged by CEIL_FRACTION and
# BASELINE_MARGIN with the other three. One formula, one unit, one margin.
P5_JUDGED="Sgemm Ssyrk Ssymm Strsm"
# The L1 routines, measured in THIS gate from 2026-10-01 (#56, ruled by Scott the same day).
#
# WHY THEY ARE HERE AND NOT CARRIED FROM gate-p1. gate-p1 owns the only L1 rate bar there has
# ever been -- GateSdot >= 4x scalar -- and gate-p1 is in NO carry chain, so that bar is never
# re-checked after P1 closed. #47 then lost up to 40.65% on Saxpy across three hosts while Sdot
# GAINED 10.4%, so the one L1 routine with a bar is the one the change improved and a green gate
# would have reported the improvement while shipping the regression. The alternative considered
# and rejected was having a carrying gate assert a TRACKED green gate-p1 result: that proves a
# p1 run passed somewhere, not that these kernels are green in this judged run, which is #168's
# "validate the artifact, not the source" defect exactly. So they are measured in the gate that
# certifies them.
#
# SIX ROUTINES, not the four #56 counts. The shipped L1 surface is Sdot, Saxpy, Sscal, Sasum,
# Snrm2 and Isamax (go doc ./); the issue says "four of five" and omits Isamax, which would have
# reproduced the same gap one routine over.
#
# COST, MEASURED not estimated (Scott's condition): 24 sub-benchmarks (6 routines x 4 sizes) at
# 35s per -test.count, so ~5.8 min/host at the default count=10 and ~17.5 min/host at the
# count=30 the judged runs use -- materially more than the single-digit minutes estimated when
# this was ruled, and flagged as such. Wall-time here is a function of sub-benchmark count and
# -benchtime, NOT of host speed, which is why one local timing bounds every host.
P5_L1="Sdot Saxpy Sscal Sasum Snrm2 Isamax"
# Must match bench/bench_test.go's `sizes`. Stated rather than derived, and a mismatch announces
# itself: a size this gate asks for that the binary does not emit is printed as absent.
P5_L1_SIZES="256 4096 65536 1048576"
# KEEL_ELEM=f64 (#193, Scott's rulings 2026-10-29): the same gate over the D routines. The rows are
# float64's instruments (Level3F64, FMARoof64, WideRoof64, Level1F64), the markers float64's
# (keel-dgemm-active, keel-l164-active, keel-bench-kern64, keel-p5-dispatch64; determinism and
# no-state keep their keys, read per routine=), and the registries the -f64.tsv files (reg_file),
# whose era f64init carries no CEIL_FRACTION, so every float64 share is founded, not judged, until
# typed. Exported, so the gate-p4 and gate-p3 this runs judge the same element.
KEEL_ELEM="${KEEL_ELEM:-f32}"
export KEEL_ELEM
P5_SCALE_PFX="Scale" P5_PEAK_PFX="Peak" P5_COMPUTE_PFX="Ceiling/compute" P5_L1_PFX="L1"
P5_SWEEP_KEY=sgemm P5_L1_KEY=l1-active P5_DISPATCH_KEY=p5-dispatch
if [[ "$KEEL_ELEM" == f64 ]]; then
  P5_JUDGED="Dgemm Dsyrk Dsymm Dtrsm"
  P5_L1="Ddot Daxpy Dscal Dasum Dnrm2 Idamax"
  P5_SCALE_PFX="Level3F64" P5_PEAK_PFX="FMARoof64" P5_COMPUTE_PFX="WideRoof64" P5_L1_PFX="Level1F64/"
  P5_SWEEP_KEY=dgemm P5_L1_KEY=l164-active P5_DISPATCH_KEY=p5-dispatch64
fi
# This criterion's birthday, passed to baseline_state so a host registered BEFORE the criterion
# existed renders first-sight instead of owing a row it could not have registered (#169). A date
# and not a boolean: it must stay true for hosts that register later, and those DO owe a row.
L1_CRIT_SINCE="2026-10-01"
# The judged rows as an array, because the all-rows-noise-limited test below needs the length.
# Counted once: a second derivation of "how many rows a host has" is a second thing to keep in
# step with this line. It read `$P5_JUDGED $P5_MEASURED` while there were two classes.
read -ra P5_ROWS <<<"$P5_JUDGED"
# STRSM_FLOOR / STRSM_MARGIN / SCALE_DERIVED_FROM ARE RETIRED (2026-10-05, ruled on #177;
# DESIGN.md §4/P5 carries the argument and docs/rulings.md rule 19's table marks its row VOID).
# Three lines where there were forty, and the forty are in the history rather than here.
#
# WHY, in one sentence each. The ≥6x cross-host floor was retired 2026-08-20 because "a fixed
# T8/T1 ratio does not reward good parallel code: it rewards a bad single-thread baseline", and
# STRSM_FLOOR was the same quantity kept in service for one routine on the parallelism-class
# argument above. FALSIFIED IN THE DIRECTION THAT MATTERS on 2026-10-05: #136's microkernel
# promotion improved Strsm on BOTH arms on BOTH judged hosts (1T 26.02->27.65 and 28.51->30.29,
# 8T 200.10->205.65 and 221.35->230.00) and the ratio FELL, 7.690->7.438 and 7.764->7.593,
# because the 1-thread arm improved more -- the bar reddened an optimisation for improving its
# own denominator, and a second draw reproduced it to within 0.018x. So it is retired and not
# re-typed: there is no longer a second unit, which dissolves rather than answers the units
# question the 2026-08-22 typing left open.
# The falsified ceiling, recomputed from each run's own declared work split rather
# than carried as a constant, and reported beside the reading that clears it. Judged
# by nothing: a future reading landing BELOW it would refute nothing (the nine
# readings above it are what killed the model), so this is evidence kept live, not a
# criterion. Empty disables the line.
#
# IT SURVIVES THE RATIO CRITERION'S RETIREMENT, which is the whole reason it is a separate
# constant: #177 retires a BAR, and the work split and its falsified ceiling are EVIDENCE that
# a bar was never what they were. Printed now from inside the share criterion's loop for any
# row whose benchmark declares a p5-model line -- which is a fact about the benchmark, not a
# class, so no list names the row. What did NOT survive is the gate's `fail` on a row that
# declares no model: the floor that was deferred "to this measurement PLUS a model" is gone,
# so a missing model now costs an info line and nothing else.
STRSM_AMDAHL_NOTE=1

# witness_once — propose THIS HOST's witness row for THIS era, at most once per host.
#
# THE RULING THAT PUT IT HERE (#178, 2026-10-07). The question asked was "may a criterion that
# renders BASELINE spend a host's BASELINE for criteria it does not own?" -- and it is malformed,
# which is the answer. scripts/judged-runs.tsv states what a witness row is in its first line:
# "which CPU models have been judged in which era", keyed (cpu_model, era), with NO criterion
# column, and "each host therefore gets exactly ONE BASELINE PER ERA". The BASELINE is the HOST's.
# No criterion can spend another's, because there are not several to spend. So nothing here grants
# a criterion a power it lacked; the defect was that a HOST-level fact was proposed from inside
# ONE criterion's state machine, which made it contingent on that criterion's state.
#
# WHAT THAT COST, measured (#178). The witness was proposed at exactly one site: the share
# criterion's `new` arm. The README arm set HOST_BASE and proposed nothing; the L1 arm proposed
# baseline rows and no witness. That was harmless only while the share arm always fired for a
# new host -- and 5e769f7 ended that by moving both Graviton hosts INTO CEIL_DERIVED_FROM, where
# the share criterion resolves `fleet` and never reaches `new`. The 2026-10-07 confirmation run
# emitted 48 baseline candidates and ZERO witness candidates; peak/* and the 48 L1 rows would
# have rendered BASELINE on every run of this era forever, green-compatible and silent, which is
# the permanent exemption this whole class exists to kill.
#
# HOST_BASE is the once-per-host guard and is shared with the aggregate's bucket, so whichever
# arm reaches this first proposes the one row and the rest are no-ops. gate-p3 proposes no
# witness of its own and does not need to: it runs inside this gate's chain, reads the same
# (cpu_model, era) key, and the self-check below guarantees gate-p5 proposed one. What that does
# NOT cover is gate-p3 run STANDALONE, which is not a judged-certificate path -- stated, not
# implied (§5 rule 12).
witness_once() {
  [[ "$HOST_BASE" -eq 0 ]] || return 0
  baseline_candidate "$WITNESS_CANDIDATES" \
    "$hcpu" "$P5_ERA" "$P5_REV" "$(date -u +%Y-%m-%d)" "$host" "$BENCH_ARCHIVE"
  HOST_BASE=1
}

# Benchmark row names. The thread count is IN THE NAME (criterion 2).
scale_name() { printf '%s/%s/n=%d/threads=%d' "$P5_SCALE_PFX" "$1" "$P5_SIZE" "$2"; }
# GATE_PEAK is refined per host from the sweep's active-kernel marker (#155 unit 2) in the throughput
# loop (:929). But the PREAMBLE peak-substitute clock (clock_head, governor-LESS hosts) reads it BEFORE
# that loop runs — the old comment here claimed "no host uses it before the loop", which was false for
# a governor-less guest and is exactly #160 (the head peak window came back empty on Graviton because
# the filter was ""). So seed an arch-conditional static default up front; :929 then refines it to the
# SAME value (amd64 avx512, arm64 neon), so that line is byte-unchanged. Null on the governor-PRESENT
# amd64 fleet by the #160 reader audit: the only GATE_PEAK reads before :929 are clock_head (which
# early-returns on `performance`, never touching it) and compute_name (not executed until the loop).
case "${KEEL_GOARCH:-amd64}" in
  amd64) GATE_PEAK="$P5_PEAK_PFX/avx512" ;;
  arm64) GATE_PEAK="$P5_PEAK_PFX/neon" ;;
  *)     GATE_PEAK="" ;;
esac
# The ceiling's own rows (ruling on #6). compute_name's width tracks GATE_PEAK's so the
# two peaks can never be read from different kernels; stream_name's patterns are the
# read-only and read-modify-write halves of the bandwidth bracket.
compute_name() { printf '%s/%s/threads=%d' "$P5_COMPUTE_PFX" "${GATE_PEAK#"$P5_PEAK_PFX"/}" "$1"; }
stream_name()  { printf 'Ceiling/stream/%s/threads=%d' "$1" "$2"; }
# A PUBLISHED ROW NAMES ITS OWN BENCHMARK, and criterion 9 resolves that name here (#113).
# It called scale_name directly, so a ceiling row resolved to `Scale/Ceiling/compute/n=...`,
# matched nothing, and was reported as "this gate measured no such row" — a true refusal about
# the wrong thing. A path-like name no family resolves yields EMPTY instead of a Scale guess:
# unaddressable and unmeasured need different sentences, and the second blames the run.
row_name() {
  case "$1" in
    Ceiling/compute) compute_name "$2" ;;
    */*)             ;;
    *)               scale_name "$1" "$2" ;;
  esac
}
# Two top-level alternatives, each with fewer elements than the names it selects,
# so each is depth-unconstrained and runs everything beneath it. That is the one
# reading of `go test -bench`'s two-level split which means what it looks like
# (issue #32, docs/toolchain-notes.md T15): the split on '|' happens FIRST, and
# only then does each alternative split on '/'. require_bench declares the exact
# rows this gate reads, so anything extra beneath these two costs time and nothing
# else.
# `L1` added 2026-10-01 (#56). It is depth-unconstrained like its three siblings, so it runs
# every BenchmarkL1*/n=* beneath it -- which is what the rows below read. The split-on-'|'-first
# rule above is why this is one alternative and not `L1/n=...`.
P5_BENCH_FILTER='Scale|Peak|Ceiling|L1'
[[ "$KEEL_ELEM" == f64 ]] && P5_BENCH_FILTER='Level3F64|FMARoof64|WideRoof64|Level1F64'

# The thread counts the determinism test must cover; 3 is there because a
# row-partition off-by-one hides at every power of two (criterion 5).
P5_DET_THREADS="1 3 8"
# The properties the no-state marker must name (criterion 6).
P5_NOSTATE_REQ="goroutines-return-to-baseline repeat-call-bit-identical"
# The dispatch chains, in order, and the backends this gate itself forces
# (criterion 7).
#
# TWO CHAINS, NOT ONE, by ruling (2026-08-12, #40 — DESIGN.md §4/P5). Level 1
# dispatches all three rungs; Level 3 dispatches two, because internal/kern has no
# AVX2 microkernel and no host here is AVX2-only silicon, so a three-rung Level-3
# claim would advertise a link no gate can back. This gate is where that ruling is
# enforced, and it is enforced in the direction that costs something: the check
# below does not merely stop failing on avx2 at Level 3, it *requires* that
# forcing avx2 lands on a scalar microkernel and that KERN_CHAIN never names avx2.
# The narrowing is a criterion change, so it is written where the criteria are, with
# the ruling's date and number beside it; the day an AVX2 microkernel is measured on
# AVX2-native silicon, KERN_CHAIN grows a rung and this comment is what says why.
# These are the gate's INDEPENDENT ASSERTION of the #40 dispatch ruling per arch — arch-
# conditional CONSTANTS, never derived from KernChain()/L1Chain() (#155 spec, unit 2): a check
# whose expectation comes from the same source it reads is tautological and catches no drift.
# amd64 keeps its values verbatim (byte-unchanged). arm64 (#136/#153): Level 3 dispatches NEON then
# scalar, and Level 1 ALSO dispatches neon then scalar — a NEON L1 backend now ships
# (internal/l1/l1_arm64.go registers Name: NEON; L1Chain()=[neon,scalar]), which SUPERSEDES the
# #154-era "Level 1 is scalar-only, no NEON L1 backend" this branch used to assert (#163, 2026-09-16;
# that comment predated the backend and is now false). arm64 still forces ONLY scalar (P5_FORCED):
# the neon L1 rung is confirmed from the DEFAULT (unforced) run's l1=neon dispatch marker — #136's
# documented approach — rather than by KEEL_FORCE=neon, so the criterion-7 pass line below is
# arch-aware about how neon is verified. There is no Level-1-only vector backend on arm64, so
# P5_L1_ONLY is empty.
case "${KEEL_GOARCH:-amd64}" in
  arm64)
    P5_L1_CHAIN="neon,scalar"
    P5_KERN_CHAIN="neon,scalar"
    P5_FORCED="scalar"
    P5_L1_ONLY=""
    # #202, ruled 2026-10-31: as amd64 (#179); the founding-pair spreads are in docs/rulings.md.
    P5_L1_JUDGED="1048576"
    P5_L1_WHY="on arm64 the founding pairs spread them up to 14.21% (float32) and 15.14% (float64) between runs on Neoverse-V3, where n=1048576 stayed under 1.1% at float32 and refused one float64 row at 5.86% (#202)" ;;
  *)
    P5_L1_CHAIN="avx512,avx2,scalar"
    P5_KERN_CHAIN="avx512,scalar"
    P5_FORCED="scalar avx2 avx512"
    # Backends that are Level 1 only: forcing one must produce that L1 backend and a
    # *scalar* microkernel, with the library saying so.
    P5_L1_ONLY="avx2"
    # #179, ruled 2026-10-21: JUDGE only n=1048576, REPORT the smaller tiers (null pairs: 62.6%,
    # 70.7%, 7.1%, 4.2% by size; a per-row list was tested and refused). docs/rulings.md has both.
    P5_L1_JUDGED="1048576"
    P5_L1_WHY="on this ISA two same-code null pairs spread them up to 70.7% between runs, where n=1048576 stayed under 4.2% (#179)$(if [[ "$KEEL_ELEM" == f64 ]]; then echo " -- float32 null pairs; float64 follows the same tier"; fi)" ;;
esac

# The FALLBACK band for criterion 9, applied only when a published rate's REFERENCE interval is
# DISJOINT from this run's measured interval (see the CI-overlap comparison below, #163 2026-09-15).
# Both are benchstat estimators — a point and its interval — and consistency is interval OVERLAP;
# overlapping intervals never reach this band. 5% was once claimed wider than any CI this project
# records at 4096 — Strsm/8 on EPYC 9R45 falsified that (run interval span 11.7%) and motivated
# comparing intervals instead of points. Still narrower than any optimistic rounding, so once the
# intervals miss it stays a "same claim" test.
README_TOL=0.05
# Arm B's own band (ruled 2026-12-20, #210): the published 1-thread peak against this run's.
# A ceiling reproduces within 0.19% across 40 judged runs on 6 hosts; 5% hid V1's 3.81% error.
README_PEAK_TOL=0.01
# At KEEL_ELEM=f64 criterion 9 re-measures README's float64 block, which has markers of its own (#203).
README_SFX=""; [[ "$KEEL_ELEM" == f64 ]] && README_SFX=-f64
README_BEGIN="<!-- keel-numbers$README_SFX: begin -->"
README_END="<!-- keel-numbers$README_SFX: end -->"

# The canonical era-pinned8 SAMPLE archives criterion 9 reads to build a published rate's REFERENCE
# CI at gate time (#163; provenance documented in #165). A gate-side READ ONLY — the README's
# numbers are untouched; the reference interval is benchstat over the SAME two judged runs the
# published medians come from (take-four 6ba6566 + confirm 969c360), so it is like-for-like with
# the run's own benchstat CI. Pinned, not globbed: the trailing -N differs per host, and the
# non-c30 6ba6566 take reads 427.1 not 388.9 (a superseded run, #165). arm64 rows get their pair
# when that cert leg lands; absent archives leave the reference empty and the row falls to the band.
readme_ref_archives() {  # $1 = CPU model; echoes this host's canonical sample archives, or nothing
  # READ FROM THE MANIFEST since 2026-10-11 (#165). This was a hardcoded `case` with three amd64
  # arms naming era pinned8's archives, and it was wrong in two ways that both failed QUIETLY:
  #
  #   1. NO arm64 ARM AT ALL. Neoverse-V1/V2 matched nothing, so REFCSV stayed empty and every
  #      arm64 row fell back to the README_TOL centre band. That is visible in the judged logs as
  #      `ref CI [, ]` -- an empty reference interval printed beside a real run interval. The
  #      fallback is fail-closed and the verdicts were not wrong, but criterion 9 was comparing a
  #      point to an interval on arm64 while claiming to overlap two estimators.
  #   2. IT NAMED THE WRONG ERA once the README was regenerated from ceil8, so even the amd64
  #      arms would have pooled pinned8 samples against a ceil8-published reference.
  #
  # The manifest closes both: it is keyed (cpu_model, era) and carries a `status` column, so a
  # SUPERSEDED take can never be pooled -- era pinned8 archived two sample sets per host at
  # 6ba6566 differing only in a timestamp, and the wrong one was reached for by hand on
  # 2026-10-09. A hardcoded list cannot express that distinction; a status column can.
  #
  # KEYED ON $P5_ERA, deliberately fail-closed. If a run happens in an era the README does not
  # publish, this returns nothing and the row falls back to the band -- which is the honest
  # behaviour, because a reference from another era must not be pooled against this run.
  local cpu="$1"
  [[ -n "$cpu" && -r "$README_ARCHIVES" && -n "$P5_ERA" ]] || return 0
  awk -F'\t' -v c="$cpu" -v e="$P5_ERA" '
    /^#/ || $1 == "cpu_model" { next }
    NF >= 6 && $1 == c && $2 == e && $6 == "canonical" { printf "%s ", $5 }' "$README_ARCHIVES"
}

# The delegated gate's full output. build/ is gitignored; the path is printed
# because CLAUDE.md wants gate output verbatim in the umbrella issue.
#
# REVISION-STAMPED, like every top-level gate log and for the same reason (#78).
# A fixed path meant each delegated run destroyed the previous one, and the
# delegated log is the only copy of that evidence: a delegate's log is never
# separately archived, its BENCHCSV lives in a mktemp -d that is gone after the
# run, and build/ is gitignored. That bit during #73's verification — the run
# being verified overwrote the reference it was to be compared against, and the
# diff survived only because an unrelated standalone p4 log happened to exist.
# The tree is frozen for a run's whole life, so HEAD is the run's revision by
# construction; #68 is what will make a dirty tree at that revision say so, and
# until it lands the stamp distinguishes revisions but not tree states.
# And the run stamp, because the revision stamp alone still let two runs at one rev
# overwrite each other (RUN_STAMP, remote.sh): three passes of an instrument exercise
# are three runs at one rev, which is how that survivor of #78's fix was found.
P4LOG="build/gate-p4-under-p5-$(git rev-parse --short HEAD 2>/dev/null || echo unknown)-$RUN_STAMP.log"

# Where a native, race-instrumented build lands on a remote host. Deliberately not
# gate-p3's OpenBLAS tree, so a P5 run cannot overwrite a P3 run's working copy.
P5_REMOTE_SRC="${P5_REMOTE_SRC:-/tmp/keel-p5-src}"

# p5_line NAME FILE ROUTINE — the keel-NAME line belonging to one routine. The P5
# markers are emitted once per routine, so `marker`'s last-wins reading would
# audit Strsm's parallel behaviour and call it Sgemm's.
p5_line() { marker_row "$1" "$2" routine "$3"; }

echo "== gate-p5: parallelism, dispatch, polish =="
gate_provenance   # what was measured (#68)
echo

# Armed here rather than at the seam above so the banner sits under the title, and read
# from the same variable the seam gated on so the two cannot come to disagree about
# whether this run is synthetic. scripts/remote.sh carries what it does and why it
# exports (the delegated chain must withhold too).
instrument_exercise "$INSTRUMENT_EXERCISE" || true
if [[ "$BASELINE_DIR" != scripts ]]; then
  info "BASELINE-REGISTERED artifacts substituted: reading host-baselines.tsv, judged-runs.tsv and measurement-eras.tsv from $BASELINE_DIR, NOT from scripts/. Every verdict of that class below is the shipped code's reading of substituted rows"
fi

# ------------------------------------------------------------- tree state (#63)
assert_no_strays

# ------------------------------------------------------------------- builds
echo "-- builds, vet and lint --"
# The builds/vet/lint are skipped under replay (#155 witness): they are deterministic — the
# determinism check proved their rendering identical run to run — and outside the port's scope
# (they build the Go tree, which the gate scripts do not touch), so replaying them only costs a
# minute. A fixed line in both replays cancels in the diff. Live runs are unaffected.
if [[ -n "${KEEL_REPLAY:-}" ]]; then
  info "[replay] builds/vet skipped: deterministic and outside the witness scope (DESIGN.md rule 12)"
else
  if GOEXPERIMENT=simd go build ./... 2>&1; then pass "build (GOEXPERIMENT=simd)"; else fail "build (GOEXPERIMENT=simd)"; fi
  if go build ./... 2>&1; then pass "build (stock toolchain, scalar path, no experiment)"; else fail "build (stock toolchain, scalar path, no experiment)"; fi
  if GOEXPERIMENT=simd go vet ./... 2>&1; then pass "go vet (GOEXPERIMENT=simd)"; else fail "go vet (GOEXPERIMENT=simd)"; fi
  if GOEXPERIMENT=simd GOOS=linux GOARCH=amd64 go vet ./... 2>&1; then pass "go vet (GOEXPERIMENT=simd, linux/amd64)"; else fail "go vet (GOEXPERIMENT=simd, linux/amd64)"; fi
fi

gate_tmpdir
SWEEPLOG="$BINDIR/sweep-avx512.log"
: >"$SWEEPLOG"

# golangci-lint is named by the criterion, so its ABSENCE is unmeasured rather
# than clean — the same rule a missing OpenBLAS gets in gate-p3. A check that did
# not run has no colour, and the operator gets the exact install command instead of
# a green with a hole in it.
if [[ -n "${KEEL_REPLAY:-}" ]]; then
  info "[replay] golangci-lint skipped: deterministic and outside the witness scope"
elif ! command -v golangci-lint >/dev/null 2>&1; then
  unmeasured "golangci-lint is not installed, so the criterion that names it is unmeasured rather than clean"
  info "  brew install golangci-lint"
elif GOEXPERIMENT=simd golangci-lint run ./... >"$LOG" 2>&1; then
  pass "golangci-lint clean ($(golangci-lint version 2>&1 | head -1))"
else
  fail "golangci-lint reports findings"
  sed 's/^/        /' "$LOG" | tail -40
fi

# The delegated chain measures `git archive HEAD`, and so does the native
# race-instrumented build below. Checked here, before anything expensive, because
# reaching a knowable failure after an hour of benchmarks is a waste rather than a
# finding.
TREE_CLEAN=1
# Replay-skipped (#158): the dirty-tree refusal guards `git archive HEAD`, which REPLAY never does
# (the remote calls are stubbed from the corpus), so under KEEL_REPLAY the carry chain must run
# regardless of an uncommitted edit — otherwise the null-change witness could never render the
# `after` arm (the port edit is itself uncommitted). Byte-unchanged on real runs: KEEL_REPLAY unset
# makes `-z` vacuously true, so the condition reduces to the original dirty check. Same #155 pattern
# gate-p3.sh already carries.
if [[ -z "${KEEL_REPLAY:-}" && -n "$(git status --porcelain)" ]]; then
  TREE_CLEAN=0
  fail "the working tree is dirty, so neither the native race build nor the delegated P4 gate can run: both build \`git archive HEAD\`, which would measure something other than what is here"
  info "  commit first; this gate's own criteria still run below"
fi

# ------------------------------------------------ the scalar path, unassisted
echo
echo "-- the scalar path on a stock toolchain (a P5 criterion in its own right) --"
info "the fast paths are additive build tags, so the package must be usable the day"
info "somebody runs \`go get\` on a toolchain with no experiment enabled at all"
STOCK_OK=0
LOCAL_OK=0
if [[ -n "${KEEL_REPLAY:-}" ]]; then
  # Skipped under replay (#155 witness): these are local go-test runs whose per-package timings
  # vary run to run (non-determinism that is not the gate's code) and which the port does not
  # touch — they exercise the scalar path, not the arch selection. Outside the witness scope
  # (rule 12); a fixed line in both replays cancels in the diff. Live runs are unaffected.
  info "[replay] local scalar/simd test runs skipped: timing-variable and outside the witness scope"
else
  go test -count=1 ./... >"$LOG" 2>&1 || STOCK_OK=$?
  test_verdict "local, stock toolchain" "$LOG" "$STOCK_OK" "every test passes without GOEXPERIMENT=simd"
  GOEXPERIMENT=simd go test -count=1 ./... >"$LOG" 2>&1 || LOCAL_OK=$?
  test_verdict "local $(go env GOHOSTOS)/$(go env GOHOSTARCH)" "$LOG" "$LOCAL_OK" "every test passes"
fi

resolve_fleet
NHOSTS="$(sed '/^[[:space:]]*$/d' <<<"$HOSTS" | grep -c . || true)"

# The measurement precondition, asserted rather than assumed (§5 rule 5), and the
# core count the criterion names (criterion 4).
if [[ -n "$HOSTS" ]]; then
  echo
  echo "-- hosts, governors and topology --"
  while read -r host; do
    # This gate's copy of the governor check was the divergent one, and the divergence
    # was the *correct* version: it established that a reading exists before parsing
    # for one, so an unreachable host was never reported as an unreadable sysfs file.
    # That is the shape assert_governor was lifted from (#83). The probe output is
    # captured here rather than inside the helper so the topology read below shares
    # it: one ssh instead of two.
    prov="$(remote_probe "$host" || true)"
    [[ -z "$prov" ]] || info "[$host] $prov"
    assert_governor "$host" preamble "$prov"
    if [[ "$GOV_STATE" == unreachable ]]; then
      continue
    fi
    # The class is a property of the host, knowable before any benchmark runs — and
    # stated for every host that ANSWERED, which is why it is here and not only at the
    # floor check below (#90's shape: "1 of 3 not admitted" must not describe a fleet in
    # which all three were unclassified). docs/hosts.md said this gate's judged criteria
    # were "not yet" wired to admission; this is the gate the twelve-row re-measure runs
    # under, so an unwired judged criterion here is a campaign that grades rows without
    # consulting the class that decides whether they may be graded.
    #
    # AFTER the unreachable branch, not before it, and that ordering is a verdict
    # decision rather than tidiness: a host that never answered has an empty provenance
    # line, so host_admission would classify it `unknown` and print "no instance
    # identity was read from this host" — true, and a second verdict about one cause,
    # phrased as a fact about the host's identity rather than about its silence. §5 rule
    # 6, and the first line to print is the one that gets believed.
    admission_readback "$host" "$prov"
    # Topology is provenance, and it is the first thing to look at if a host misses
    # the floor: eight goroutines across four cores and their siblings is a ceiling
    # that is not keel's (criterion 4, issue #15). Read out of the provenance line
    # printed above, not from a second ssh running lscpu — same facts, one round
    # trip fewer, and no dependency on a package that is not installed everywhere
    # (#82). It is also now in every gate's archived record, not just this one's.
    ncpu="$(sed -n 's/.*| \([0-9]*\) cpus |.*/\1/p' <<<"$prov")"
    smt="$(sed -n 's/.*| smt=\([0-9?]*\) |.*/\1/p' <<<"$prov")"
    info "[$host] smt=${smt:-?} threads/core, so UNMASKED the criterion's $P5_THREADS goroutines could span as few as $P5_THREADS/${smt:-?} physical cores — which is the hazard the mask removes: every benchmark below runs on $KEEL_PIN_WIDTH distinct physical cores, one per cache domain, inside one NUMA node — refused rather than run free, and read back per row for both width and shape (§5 rule 5; the pinning decision #15 asked for)"
    # The two branches are the three-way taxonomy's pair, and #73 rules them
    # apart deliberately: an unreadable count is a reading nobody got, a count
    # that reads short is a reading the gate has and the environment fails. Both
    # block; only the attribution differs.
    if [[ -z "$ncpu" ]]; then
      unmeasured "[$host] CPU count unreadable, so \"at $P5_THREADS cores\" cannot be verified here"
    elif [[ "$ncpu" -lt "$P5_THREADS" ]]; then
      fail "[$host] $ncpu CPUs were read and the criterion names $P5_THREADS: this host is too small to produce a reading of it"
    else
      pass "[$host] $ncpu CPUs, enough for the $P5_THREADS the criterion names"
    fi
  done < <(hosts_lines)
fi

# --------------------------------------- parallel correctness, before throughput
echo
echo "-- parallelism as a correctness property (criteria 5, 6, 7) --"
info "bitwise identity against the serial nest, no goroutine left running, no state"
info "carried between calls. The local run is scalar-only, so all of this is audited"
# amd64 verbatim (byte-unchanged); arm64 names its own vector backend. This is pre-loop, so the
# per-host marker is not yet read — the specific backend is confirmed in the verdict below.
if [[ "${KEEL_GOARCH:-amd64}" == arm64 ]]; then
  info "from a host that ran it with the neon microkernel live."
else
  info "from a host that ran it with the avx512 microkernel live (toolchain-notes T1)."
fi

# VECTOR_GREEN is the host that ran the suite green with a VECTOR microkernel live, and
# VECTOR_BACKEND the backend it dispatched — read from the run's own marker (#155 unit 2),
# not hardcoded avx512, so the audit is "a vector backend ran green" on any ISA. Byte-unchanged
# on amd64: the marker there is avx512, so the verdict text is identical.
VECTOR_GREEN=""
VECTOR_BACKEND=""
if [[ -z "$HOSTS" ]]; then
  unmeasured "P5 needs an execution host with $P5_THREADS cores to exercise the vector paths and none is configured, so they are unmeasured on real silicon"
else
  remote_build_test_or_fail . "$BIN" "$LOG" \
    "cross-compiled linux/${KEEL_GOARCH:-amd64} test binary (root package: parallel correctness)" \
    "cross-compile of the linux/${KEEL_GOARCH:-amd64} test binary"
  while read -r host; do
    OK=0
    remote_exec "$host" "$BIN" -test.v >"$LOG" 2>&1 || OK=$?
    if [[ "$OK" -eq 0 ]]; then
      pass "[$host] the full test suite passes with the vector backend live"
    elif remote_vanished; then
      unmeasured "[$host] the test suite did not finish (#62), so this host says nothing about the vector backend either way"
    else
      fail "[$host] the full test suite passes with the vector backend live"
      sed 's/^/        /' "$LOG" | tail -60
    fi
    active="$(marker "$P5_SWEEP_KEY-active" "$LOG")"
    # A VECTOR backend ran green = the dispatched microkernel is not scalar (#155 unit 2). On
    # amd64 that is */avx512 exactly as before; on arm64 it is */neon. The backend word is kept
    # for the audit line so it names what actually ran.
    if [[ "$OK" -eq 0 && -n "$active" && "$active" != */scalar ]]; then
      VECTOR_GREEN="$host"
      VECTOR_BACKEND="${active##*/}"
      cp "$LOG" "$SWEEPLOG"
    fi

    # ---- the dispatch chain, pulled on rather than reported (criterion 7)
    for want in $P5_FORCED; do
      FOK=0
      KEEL_REMOTE_ENV="KEEL_FORCE=$want" remote_exec "$host" "$BIN" \
        -test.v -test.run 'TestKeelForce|TestBackend|TestDispatch' >"$LOG" 2>&1 || FOK=$?
      got="$(marker "$P5_L1_KEY" "$LOG")"
      gotk="$(marker "$P5_SWEEP_KEY-active" "$LOG")"
      # Failure states told apart because they have different causes, and a red
      # that names the wrong one is as untrustworthy as a green that does (issue
      # #32's lesson, applied to a correctness check).
      #
      # The Level-1-only rungs are the interesting case. Under the #40 ruling a
      # scalar microkernel there is the *specified* outcome, not a miss — so this
      # check asserts the ceiling rather than excusing it: forcing avx2 must give
      # an avx2 Level 1 AND a scalar microkernel, and the library must say so. A
      # run that quietly produced an avx2 microkernel would now fail here, which
      # is the point: the ruling narrowed what is claimed, and a claim that grows
      # back silently is exactly what this gate exists to catch.
      # A failed forced run splits two ways under #73's taxonomy, and the marker
      # is the discriminator: no dispatch line at all means the binary never got
      # far enough to say what it selected, so the override is unmeasured here;
      # a dispatch line plus a nonzero exit means the binary ran and something it
      # asserts about its own dispatch is untrue, which is a FAIL about keel.
      if [[ "$FOK" -ne 0 && -z "$got$gotk" ]]; then
        unmeasured "[$host] KEEL_FORCE=$want: the forced run failed before reporting any dispatch, so what the override selects is unmeasured here rather than wrong"
        sed 's/^/        /' "$LOG" | tail -20
      elif [[ "$FOK" -ne 0 ]]; then
        fail "[$host] KEEL_FORCE=$want: the forced run failed with dispatch reporting l1='${got:-none}' kern='${gotk:-none}', so the binary ran and something it asserts is untrue"
        sed 's/^/        /' "$LOG" | tail -20
      elif [[ "$got" != "$want" ]]; then
        fail "[$host] KEEL_FORCE=$want was asked for and the L1 dispatcher selected '${got:-none}': the override is not wired to what dispatch actually selects"
      elif set_has "$want" "$P5_L1_ONLY"; then
        if [[ "$gotk" == *"/$want" ]]; then
          fail "[$host] KEEL_FORCE=$want produced an $want microkernel ('$gotk'), but the Level-3 chain does not claim one (#40): an unmeasured rung has appeared at Level 3 without the ruling that would justify advertising it"
        elif [[ "$gotk" != *"/scalar" ]]; then
          fail "[$host] KEEL_FORCE=$want gave l1=$got and a microkernel of '${gotk:-none}': the documented ceiling is scalar at Level 3, so this is neither the $want kernel nor the fallback"
        else
          pass "[$host] KEEL_FORCE=$want takes effect as a Level-1-only rung (l1=$got, kern=$gotk — the #40 ceiling, reported honestly)"
        fi
      elif [[ "$gotk" != *"/$want" ]]; then
        fail "[$host] KEEL_FORCE=$want reached the L1 dispatcher (l1=$got) and the microkernel came back as '${gotk:-none}': this rung is in the Level-3 chain, so a backend it does not reach is a wiring bug or a missing kernel"
      else
        pass "[$host] KEEL_FORCE=$want takes (l1=$got, kern=$gotk)"
      fi
    done
    IOK=0
    KEEL_REMOTE_ENV="KEEL_FORCE=nonsense" remote_exec "$host" "$BIN" -test.run TestNothingMatchesThis >"$LOG" 2>&1 || IOK=$?
    # VANISHED IS CHECKED FIRST, and this is the one site in the tree where that
    # ordering is the difference between a check and a forgery: nonzero means PASS
    # here, so any status that is not the program's own certifies a refusal that was
    # never observed. It predates #62 — ssh returned 255 for a dead host and this
    # printed PASS for it — and #62 only made the class nameable.
    if remote_vanished; then
      unmeasured "[$host] the KEEL_FORCE=nonsense run did not finish (#62), so whether an unrecognized value is refused was never observed: a run that never happened is not a refusal, and a nonzero status is what this check reads as success"
      sed 's/^/        /' "$LOG" | tail -20
    elif [[ "$IOK" -ne 0 ]]; then
      pass "[$host] KEEL_FORCE=nonsense refuses to run rather than falling back silently"
    else
      fail "[$host] KEEL_FORCE=nonsense was accepted: an unrecognized force value must fail loudly, or a typo in somebody's harness measures the wrong backend for a year"
    fi
  done < <(hosts_lines)
  if [[ -n "$VECTOR_GREEN" ]]; then
    pass "the suite ran green with the $VECTOR_BACKEND microkernel live (audited from $VECTOR_GREEN)"
  else
    unmeasured "no vector-green suite run to audit, so the parallel markers below are unmeasured (a fleet that ran green without a vector backend is a separate verdict, and the per-host lines above carry it)"
  fi
fi

# ---- what the parallel tests declared they proved
if [[ ! -s "$SWEEPLOG" ]]; then
  unmeasured "no avx512 test log to audit, so determinism, no-state and the declared dispatch chain are all unmeasured"
else
  for r in $P5_JUDGED; do
    det="$(p5_line p5-determinism "$SWEEPLOG" "$r")"
    if [[ -z "$det" ]]; then
      fail "$r: no keel-p5-determinism marker, so nothing says the parallel result equals the serial one"
    else
      mode="$(field mode "$det")"
      thr="$(field threads "$det")"
      TMISS=""
      for t in $P5_DET_THREADS; do set_has "$thr" "$t" || TMISS="$TMISS $t"; done
      if [[ "$mode" != bitwise-vs-serial ]]; then
        fail "$r: determinism declared as mode=${mode:-none}, not bitwise-vs-serial: splitting the MC loop does not reassociate any element's reduction, so equality here is exact and a tolerance would be hiding something"
      elif [[ -n "$TMISS" ]]; then
        fail "$r: determinism thread counts missing:$TMISS (declared: ${thr:-none}) — a row-partition off-by-one hides at every power of two"
      else
        pass "$r: bit-identical to the serial nest at threads=$thr"
      fi
    fi
    ns="$(p5_line p5-nostate "$SWEEPLOG" "$r")"
    if [[ -z "$ns" ]]; then
      fail "$r: no keel-p5-nostate marker (DESIGN.md §4/P5: no background threads, no state between calls)"
    else
      checks="$(field checks "$ns")"
      NMISS=""
      for c in $P5_NOSTATE_REQ; do set_has "$checks" "$c" || NMISS="$NMISS $c"; done
      if [[ -z "$NMISS" ]]; then
        pass "$r: no background threads and no state between calls ($checks)"
      else
        fail "$r: no-state checks missing:$NMISS (declared: ${checks:-none})"
      fi
    fi
  done
  # Both chains are checked, because the #40 ruling is precisely that there are
  # two of them. A single `chain=` field would make the Level-3 narrowing
  # unstateable, and an unstateable ruling is one the next session re-litigates.
  dc="$(marker "$P5_DISPATCH_KEY" "$SWEEPLOG")"
  if [[ -z "$dc" ]]; then
    fail "no keel-$P5_DISPATCH_KEY marker, so the library never stated the chains it selects from"
  else
    gl1="$(field l1 "$dc")"
    gk="$(field kern "$dc")"
    if [[ "$gl1" != "$P5_L1_CHAIN" ]]; then
      fail "the declared Level-1 chain is '${gl1:-none}', not '$P5_L1_CHAIN' (DESIGN.md §4/P5)"
    elif [[ "${KEEL_GOARCH:-amd64}" == arm64 ]]; then
      # arm64 forces scalar (P5_FORCED) and confirms the neon L1 rung from THIS run's l1=neon
      # dispatch marker rather than by KEEL_FORCE=neon (#136's documented approach; #163 2026-09-16).
      # amd64 BYTE-UNCHANGED: this arm cannot fire when KEEL_GOARCH is unset, so the else renders
      # the original "forced every element" line verbatim (amd64 P5_FORCED covers every L1 rung).
      pass "Level-1 chain declared as $P5_L1_CHAIN — scalar forced above, and the neon rung confirmed from this run's l1=neon dispatch marker (arm64 verifies neon via the marker, not by KEEL_FORCE)"
    else
      pass "Level-1 chain declared as $P5_L1_CHAIN, and this gate forced every element of it above"
    fi
    if [[ "$gk" != "$P5_KERN_CHAIN" ]]; then
      fail "the declared Level-3 chain is '${gk:-none}', not '$P5_KERN_CHAIN' (DESIGN.md §4/P5, narrowed by the #40 ruling: no AVX2 microkernel exists and no host here is AVX2-only silicon, so a third rung would be advertised without evidence)"
    else
      pass "Level-3 chain declared as $P5_KERN_CHAIN — two rungs by ruling (#40), and the avx2 ceiling asserted per host above"
    fi
  fi
fi

# ------------------------------------------------------ the race detector
echo
echo "-- race detector (a named P5 criterion) --"
info "-race needs cgo and remote_build_test is CGO_ENABLED=0 by design, so the"
info "instrumented binary is built NATIVELY on each host from git archive HEAD — the"
info "same mechanism gate-p3 uses for its OpenBLAS harness. The dev host's own run is"
info "kept as well: it is arm64 and scalar-only, but the worker pool, the shared"
info "packed-B panel and the sync.Pool are backend-independent Go, so having two"
info "architectures' schedulers look at the same concurrency is worth the minute."
# race_verdict LABEL RC LOG — "clean", "a data race", "the tree did not compile"
# and "a test failure under -race" are four states, and only the second is about
# concurrency. A gate that calls the last one "the race detector reports a
# finding" sends whoever reads it looking for a race that is not there; the
# detector prints WARNING: DATA RACE when it finds one, so that is what gets
# looked for.
#
# THE COMPILE-FAIL ARM IS NEW (2026-08-28) and it is a relabel, not a new check.
# This arm is built natively on each host from `git archive HEAD` — it has to be,
# because -race needs cgo and remote_build_test is CGO_ENABLED=0 — so it is the
# one place in the whole harness where the HOST's toolchain compiles keel. #69's
# port made the tree require go1.27's archsimd names, and the fleet's
# /usr/local/go is still go1.26.5, so from fed1e70 onward every host takes this
# path. Without the arm it fell to the `else`, which says "a test failed under
# instrumentation" — a sentence about a test that in fact never ran, about
# instrumentation that was never applied. Same UNMEASURED verdict either way, so
# nothing was ever going to be judged wrongly; what was wrong was the cause a
# reader would carry away, and the reader is the next session (#70).
#
# `[build failed]` is go test's own marker, and `^go: -race requires cgo` is the
# toolchain's refusal to build the arm at all. Deliberately NOT a bare `^go: ` —
# that also matches `go: downloading`, which can appear in a log whose actual
# failure is a test, and this arm must not capture the else-arm's cases.
race_verdict() {
  local label="$1" rc="$2" log="$3"
  if [[ "$rc" -eq 0 ]]; then
    pass "$label race detector clean"
  elif grep -q 'WARNING: DATA RACE' "$log"; then
    fail "$label the race detector reports a data race"
    sed -n '/WARNING: DATA RACE/,/^==================$/p' "$log" | sed 's/^/        /' | head -60
  elif grep -qE '\[build failed\]|^go: -race requires cgo' "$log"; then
    local also=""
    if grep -q 'checkptr: converted pointer straddles multiple allocations' "$log"; then
      also=" — and a checkptr fatal from a package that DID build, so this log has two independent causes and neither is a race (T17, #42)"
    fi
    unmeasured "$label the tree did not compile here, so nothing was instrumented and no test ran: unmeasured for a reason that is not about concurrency at all$also. This arm is built natively because -race needs cgo, so it is the one arm that wants a host-local toolchain, and it wants go1.27.x — the tree stopped building on go1.26 at fed1e70 (#70's open fleet row)"
    grep -E '^#|\.go:[0-9]+:[0-9]+:|\[build failed\]|^go: ' "$log" | sed 's/^/        /' | head -12
  elif grep -q 'checkptr: converted pointer straddles multiple allocations' "$log"; then
    # A known upstream defect, and still a FAIL: naming a cause is not the same
    # as meeting the criterion. `-race` implies -d=checkptr, and archsimd's
    # partial slice ops convert &s[0] to a full-width *[N]T, which checkptr
    # rejects fatally. See docs/toolchain-notes.md T17 and issue #42.
    #
    # Ruled 2026-08-12: this criterion is not amendable to exclude checkptr. So
    # the message names the fix's address rather than saying "awaiting a
    # disposition" — the disposition exists.
    #
    # That address was #22's edge campaign until 2026-08-15, and it was wrong:
    # #22 ranks edge-handling candidates and cannot clear a checkptr fatal in
    # archsimd's own helpers. The fix is upstream CL 761120 (30 //go:nocheckptr
    # on simd's unsafe_helpers.go), which ships in go1.27. #69's port landed
    # 2026-08-28 and the dev host is on go1.27.0, so a reader who sees this
    # message is not waiting on the port. Two things still stand between it and
    # a measurement, and they are different in kind:
    #
    #   - This arm cannot be cross-compiled at all. `go test -c -race` under
    #     CGO_ENABLED=0 is refused by the toolchain itself ("-race requires
    #     cgo", measured 2026-08-28), so remote.sh's whole premise — the fleet
    #     needs nothing but sshd — does not extend here. It is the ONLY arm that
    #     wants a host-local toolchain, and it wants go1.27.x because the tree
    #     no longer compiles on 1.26. That is #70's remaining fleet row, open.
    #   - Whether the annotation reaches THIS consumer even then:
    #     golang/go#42880, open, says -race does not obey go:nocheckptr.
    #
    # So predict this still fires under -race and not under -d=checkptr, and
    # treat the split as the finding.
    #
    # ADJUDICATED 2026-10-03 on go1.27.1, and the prediction is REFUTED: it fires
    # under NEITHER. Measured three ways on darwin/arm64, which exercises the same
    # partial-slice path through LoadPart128/StorePart128 --
    #   GOEXPERIMENT=simd go test -race ./internal/vec/           ok
    #   GOEXPERIMENT=simd go test -race -run 'TestSgemv|TestSgemm' .   ok
    #   GOEXPERIMENT=simd go test -gcflags=all=-d=checkptr ./internal/vec/   ok
    # -- and the second is the very path T17 demonstrated the fatal on, a 1x1 Sgemv
    # through the public API.
    #
    # The prediction failed on its PREMISE, not its logic. It reasoned from
    # golang/go#42880 ("-race does not obey go:nocheckptr") on the assumption that
    # CL 761120 was 30 go:nocheckptr annotations. It was not: the fix replaced the
    # *[N]T conversion with an internal load/store taking *T, so there is no
    # annotation for -race to ignore and #42880 never applied. Reading the upstream
    # thread rather than the CL number is what settles that.
    #
    # Nothing here changes. This branch is a DETECTOR, not a skip, so when the
    # fatal stops happening it simply stops firing and the criterion measures
    # normally -- which is why no gate edit was needed to collect the repair. What
    # still stands is the first bullet above: -race cannot be cross-compiled, so an
    # amd64 verdict waits on a host-local go1.27 toolchain. That is a fleet row,
    # not keel work.
    unmeasured "$label the -race run died on archsimd's checkptr violation before it could measure anything, so the criterion is unmeasured (toolchain-notes T17, #42, upstream golang/go#80856, fixed by CL 761120 in go1.27 — #69's port landed, but this arm needs a host-local go1.27 toolchain because -race cannot be cross-compiled, and then golang/go#42880 says -race ignores go:nocheckptr anyway; the criterion is not amendable)"
    sed -n '/checkptr: converted pointer straddles/,/^testing\.tRunner/p' "$log" | sed 's/^/        /' | head -20
  else
    unmeasured "$label the -race run failed without the detector reporting a race, so the criterion is unmeasured: a test that fails under instrumentation says nothing either way about whether keel has a race"
    # head, not tail: on a multi-package failure the `--- FAIL:` lines that name
    # the cause come before the per-package summaries, and a tail dropped them.
    # `|| true` because these are DIAGNOSTICS, not verdicts (#101 item 4). They are the last
    # commands in race_verdict's final else branch, and race_verdict is called as a bare
    # command, so a non-matching grep became the function's return status and `set -e` killed
    # the gate right here -- after the unmeasured line above was recorded but before the
    # remaining hosts and the final verdict block. The trigger was a -race run that failed in
    # a way whose log contains neither pattern, which is precisely the unanticipated-failure
    # case this branch exists to describe. A diagnostic that finds nothing to print is not a
    # failure of the gate.
    grep -E '^(---|[[:space:]]+---)|\.go:[0-9]+:' "$log" | sed 's/^/        /' | head -20 || true
    grep -E '^(FAIL|ok|\?)[[:space:]]' "$log" | sed 's/^/        /' | head -6 || true
  fi
}
RACE_LOCAL=0
# The local dev-host -race run is skipped under replay: it is a slow native compile the port
# does not touch (DESIGN.md rule 12), so replaying it only costs minutes. Live runs are unaffected.
if [[ -z "${KEEL_REPLAY:-}" ]]; then
  # -timeout 30m, not go test's 10m default (#200): pre-broadcast dispatch made the root package
  # 27% slower under -race (dev host, 392 s against 308 s at e2e4273), and on c7g.4xlarge it
  # crossed 600 s and read UNMEASURED with no race in it. The criterion is race-cleanliness;
  # the default timeout was never part of it.
  GOEXPERIMENT=simd go test -race -count=1 -timeout 30m ./... >"$LOG" 2>&1 || RACE_LOCAL=$?
  race_verdict "[local $(go env GOHOSTOS)/$(go env GOHOSTARCH), scalar path]" "$RACE_LOCAL" "$LOG"
fi

RACE_HOSTS=0
if [[ -n "${KEEL_REPLAY:-}" ]]; then
  # The -race host leg builds natively over its own ssh (not remote_exec), so the witness
  # cannot replay it and it is out of the port's scope anyway (a native compile, not selection
  # — DESIGN.md rule 12). Skipped under replay with a fixed line, so both replays carry it
  # identically and it cancels in the before/after diff. Live runs are unaffected.
  info "[replay] race detector skipped: a native compile over its own ssh, outside the witness scope"
elif [[ -z "$HOSTS" ]]; then
  unmeasured "no execution hosts, so the race detector never saw the vector path: unmeasured, not clean and not raced"
elif [[ "$TREE_CLEAN" -eq 0 ]]; then
  unmeasured "the native race build did not run: this gate refused a dirty tree above, and a check that could not run is unmeasured rather than clean"
else
  while read -r host; do
    hgo="$(ssh "${KEEL_SSH_OPTS[@]}" "$host" 'command -v go >/dev/null 2>&1 && go version || echo none' 2>/dev/null || echo none)"
    if [[ "$hgo" == none || -z "$hgo" ]]; then
      unmeasured "[$host] no Go toolchain, so -race cannot be built natively here and this host's vector path is unmeasured for races"
      continue
    fi
    # KEEL_SCP_OPTS, not KEEL_SSH_OPTS: the latter carries -n, which would close
    # stdin and hand tar an empty archive.
    # shellcheck disable=SC2029  # client-side expansion of a client-side path is intended
    if ! git archive --format=tar HEAD | ssh "${KEEL_SCP_OPTS[@]}" "$host" \
         "rm -rf '$P5_REMOTE_SRC' && mkdir -p '$P5_REMOTE_SRC' && tar -x -C '$P5_REMOTE_SRC'" >"$LOG" 2>&1; then
      fail "[$host] could not ship the source tree for a native race build"
      sed 's/^/        /' "$LOG" | tail -20
      continue
    fi
    # GOMAXPROCS is left at the host's default: the race detector wants as many
    # schedulers as the machine has, and since the pool sizes itself from
    # GOMAXPROCS(0) that is also the widest pool this host can produce.
    # shellcheck disable=SC2029  # client-side expansion of a client-side path is intended
    NRC=0
    # Through the host's build queue (remote_run): unmeasured, but a whole-suite -race run is
    # heavy, and on a shared lab host it ran over bare ssh, outside pueue, until 2026-10-29.
    remote_run "$host" build \
      "cd '$P5_REMOTE_SRC' && GOEXPERIMENT=simd CGO_ENABLED=1 go test -race -count=1 -timeout 30m ./... 2>&1" >"$LOG" 2>&1 || NRC=$?
    race_verdict "[$host, vector path live, $hgo, GOMAXPROCS at the host default]" "$NRC" "$LOG"
    # An `[[ ... ]] && x` here would be the loop body's last command, and a false
    # test under `set -e` would end the gate mid-host-list.
    if [[ "$NRC" -eq 0 ]]; then
      RACE_HOSTS=$((RACE_HOSTS + 1))
    fi
  done < <(hosts_lines)
  if [[ "$RACE_HOSTS" -eq 0 ]]; then
    unmeasured "no host produced a race-detector reading on the vector path, so that criterion is unmeasured rather than clean"
  fi
fi

# -------------------------------------------- scaling at 8 cores on 4096 cubed
echo
echo "-- scaling at $P5_THREADS cores on ${P5_SIZE}^3 (the headline criterion) --"
info "-test.count=$KEEL_BENCH_COUNT -test.benchtime=$KEEL_BENCH_TIME; one invocation per host with both thread"
info "counts inside it, and the floor counts as cleared only net of both intervals"
if [[ -n "$CEIL_FRACTION" ]]; then
  info "judged at >= ${CEIL_FRACTION}% of each host's own measured ${P5_THREADS}-thread ceiling: $P5_JUDGED — one parallelism class since 2026-10-05, Strsm having joined it (ruled 2026-08-12 for the other three; denominator ruled 2026-08-20; this fraction typed 2026-10-06 on #177)"
  if [[ "$CEIL_FRACTION_ERA" == famax ]]; then
  info "  DERIVATION of ${CEIL_FRACTION}%: typed 2026-10-28 from era famax's founding run (judged r1 at 085f23e, archive/p5-arm64-famax/), the lowest of EIGHT admissible judged rows net of BOTH intervals (keel-gvt4 Strsm, 49.6%) less ${BASELINE_MARGIN} points of margin, the PRECEDENT construction that typed 57.8, 51.0, 44.2 and 42.8. ceil8's 42.8 does not cross into famax (§5 rule 17(d)): famax's 8-thread ceiling is the family-max fo loop and its dispatched kernel 5x16-pb/neon (#198), so 42.8 was derived from a different instrument. 47.0 is the STRICTER bar"
  info "  WHAT THE SET CANNOT SEE, stated inside it (§5 rule 12): two hosts (Neoverse-V1, Neoverse-V2), one ISA, one microkernel (5x16-pb/neon), and ONE run, the founding draw. No Neoverse-V3 row (#196) and no amd64 row. The eight rows span 49.6-74.1%, Strsm lowest on both hosts (49.6, 51.6) and the other three routines at 64.5-74.1"
  info "  PRE-REGISTERED FOR THE CONFIRMATION RUN, so it can fail. keel-gvt4 Strsm is tightest at EXACTLY the margin (49.6 against 47.0): a >5.24% fall in its 8-thread rate flips it, as would a >5.53% rise in that host's measured 8-thread ceiling. Next tightest is keel-gvt3 Strsm at 51.6, needing an 8.9% fall"
  else
  info "  DERIVATION of ${CEIL_FRACTION}%: a regression bar set below every healthy observation, from the lowest of EIGHT admissible judged rows in era ${CEIL_FRACTION_ERA}'s founding run (keel-gvt4 Strsm, 45.4% net of BOTH intervals) less ${BASELINE_MARGIN} points of margin. Derived from that run and enforced here, so this reading can fail it. Construction is the PRECEDENT one -- the lowest row of the typing run less the margin, which is how 44.2, 51.0 and 57.8 were each set. The stricter alternative was computed and refused: 45.0 (the lowest of the argmin's three draws) less ${BASELINE_MARGIN} types 42.4, and choosing it would have changed what \"the lowest row\" ranges over AFTER seeing that one of the eight rows is noisier than the other seven, which is a threshold shaped by the data it judges (Scott deferred the choice 2026-10-06; §5 rule 15's direction rule is satisfied by stating that the refused option was the stricter one)"
  info "  THE ARGMIN IS THE NOISIEST ROW OF THE EIGHT, and that is the disclosure this bar most needs. Strsm had no share at all before #177, so it arrived as the fleet's lowest row with ONE draw. It was not typed from that draw: its share was RECOMPUTED from the two earlier 3x24 draws, which both took the 8-thread rate and the ceiling, so only the division is new -- 45.8 / 45.0 / 45.4, median 45.4, which is ALSO this run's row. The recomputation is positive-controlled by running the transition run's own archive back through the same path and reproducing its printed 45.4 and 61.2 exactly (archive/arm64-ceil8-transition/). Rule 19 admitted all eight: widest share interval 1.40 points against the ${BASELINE_MARGIN}-point cap, and that widest one is the argmin's -- the three GEMM-shaped rows reproduce to <= 0.2 points across the same three draws"
  info "  WHAT THE SET CANNOT SEE, stated inside it (§5 rule 12): NO amd64 silicon derived this bar and no Intel or AMD row is in it, so it is a two-host, one-ISA, one-microkernel (3x24/neon) derivation. The eight rows span 45.4-79.3%, so one fleet bar is set by the weakest host AND its weakest routine, and keel-gvt3 clears it by 18.4 to 36.5 points — per-host convergence is the option named at CEIL_DERIVED_FROM. The bar therefore binds the two Graviton models ONLY; every amd64 host is registry-governed and renders BASELINE once in this era, which is what #155 ruling 2 requires of a bar that would otherwise travel across ISAs"
  info "  PRE-REGISTERED FOR THE CONFIRMATION RUN, so it can fail. keel-gvt4 Strsm is tightest at EXACTLY the margin (45.4 against 42.8), so a >5.73% fall in its 8-thread rate flips it with no change to the nest, as would a >6.07% rise in that host's measured ceiling. The two sensitivities differ because a share is a RATIO and quoting one for the other is #110's units error in miniature. Nothing else is close: the second-tightest row is keel-gvt4 Ssymm at 53.0, needing a 19.2% fall, and keel-gvt3 Strsm at 61.2 needs 30.1%"
  fi
elif [[ -n "${CEIL_NONE_WHY:-}" ]]; then
  info "$CEIL_NONE_WHY"
else
  info "measured and reported against each host's own ${P5_THREADS}-thread ceiling, fraction deferred to this measurement: $P5_JUDGED — the ${SCALE_FLOOR_RETIRED}x cross-host floor is RETIRED (#6, 2026-08-20) and this class has NO FRACTION IN FORCE. A bar cannot be pre-typed from the run whose own rows are its formula's inputs, so this run REPORTS, a reviewed commit types the value from these rows with its derivation, and the next run is the first judged (ruled 2026-08-21, #6; §5 rule 17(d)). $(if [[ "$KEEL_ELEM" == f64 ]]; then echo "No fraction has ever been typed at float64: era $P5_ERA is its first, so there is no float64 history to retire (#193)"; else echo "This branch has now fired FOUR times, every one of them for the same reason in a different dress -- a bar whose reference artifact was produced by an instrument the judging run does not use: at the retirement of the ${SCALE_FLOOR_RETIRED}x floor; at the pinned8 boundary, where 57.8 could not be inherited; at the 2026-08-22 spread amendment, which retired 51.0 because its rows' eight cores were confined to one cache domain; and now at era $P5_ERA's boundary (2026-10-05, #177), which retires 44.2 because Strsm JOINED this class and every judged baseline gained the dispatched microkernel in its key -- all eight arm64 references were measured on 8x8/neon, two promotions behind what this run dispatches"; fi)"
fi
info "judged by NO SECOND CRITERION: $(if [[ "$KEEL_ELEM" == f64 ]]; then echo "float64 never had a Dtrsm T8/T1 ratio (#193), and Dtrsm is in the class above."; else echo "the Strsm T8/T1 ratio is retired as of 2026-10-05 (#177) and Strsm is in the class above."; fi) The work split and its falsified Amdahl ceiling are still printed per host, as evidence and never as a bar (#37/#89)"

# The class's own controls, in the log that publishes the class's verdicts (#6). The
# registry ships with no data rows, so this run can reach `owing` and `new` and cannot
# reach `registered` at all — a green below is the only thing standing behind the branch
# that will decide a per-host bar the day a row lands. Run in `make lint` too, and that
# duplication is deliberate rather than a slip: lint runs on every push, including on the
# one machine here without AVX-512, and catches a broken reader before a $24/hr fleet
# renders a bar from it; this copy is what makes the published log self-certifying.
#
# CORRECTED 2026-08-28. The sentence above was false when written and stayed false for a
# week: `make lint` ran on no push. CI's stock job listed three of the target's four steps
# by hand and never gained the fourth, so the only machine that ran baseline-test.sh was a
# gate — which is to say, the fleet. f0e9e0b broke a reader's boundary control, nothing
# caught it, and the bill was a $3.888/hr run that rendered no bar at all. The claim is now
# true (`ci.yml` runs `make lint`), and it is worth naming what made it durable rather than
# merely wrong: a comment asserting that another file does something, where nothing checks
# that it does. Grep the mechanism before crediting it.
if BTLOG="$(bash scripts/baseline-test.sh 2>&1)"; then
  pass "BASELINE-REGISTERED readers pass their controls ($(grep -c '^  ok ' <<<"$BTLOG") fixtures; 21 mutants driven 2026-08-21, all killed, and a 22nd found unkillable — an unnamed-era guard whose deletion changed nothing observable, so it was deleted rather than explained. §5 rule 12: the number is what it covers, and mutation is a session act with no standing harness. gate-p3's peak/* reader (#167) IS covered as of 2026-10-02: its decision was extracted to peak_bucket on scale_bucket's precedent, so this suite drives it and this gate therefore runs it. What the number still does NOT cover is the RENDERING around that decision — which sentence each bucket prints, and the per-host loop that reaches it — exercised under KEEL_REPLAY against tracked arm64 archives and recorded on #167, with no standing harness)"
else
  fail "BASELINE-REGISTERED readers fail their own controls, so no bar this criterion applies is trustworthy (#6)"
  # shellcheck disable=SC2001  # prefixing every line; not a scalar substitution
  sed 's/^/        /' <<<"$BTLOG"
fi

# Which era this run's readings belong to, before any of them is judged against anything.
# A malformed or amendment-less ledger is a FAIL and not an `unmeasured`: nothing failed to
# measure here, the tree is wrong, and per §5 rule 6 those are different causes and may not
# share a verdict. Failing closed matters more here than anywhere else in the class — the
# permissive default is to judge every host against whatever era last parsed, i.e. to book
# an instrument change as fleet-wide drift, which is the one outcome eras exist to prevent.
if [[ -z "$P5_ERA" ]]; then
  fail "no measurement era resolves from $BASELINE_ERAS, so no reading below has a scope and no baseline may be applied to it (#6). An era needs a name and a dated §5/§7 amendment in its row; operator convenience cannot mint one"
elif era_provisional "$BASELINE_ERAS" "$P5_ERA"; then
  info "measurement era: $P5_ERA — PROVISIONAL, its both-arms transition archive not yet landed in $BASELINE_ERAS. Provisional is a disclosure and not a permission: what bounds BASELINE is $BASELINE_WITNESS, one row per (cpu_model, era), so each host still gets exactly one (#6)"
else
  info "measurement era: $P5_ERA — closed, transition archive landed. Baselines from other eras do not govern these readings and are not consulted (#6)"
fi

BFLAGS=()
while read -r f; do BFLAGS+=("$f"); done < <(bench_flags)
SCALE_HOSTS_OK=0
SCALE_HOSTS_MEASURED=0
# The two counts the aggregate needs and used to derive. SCALE_HOSTS_MISSED is hosts
# that measured BELOW a bar, counted where the miss is graded rather than subtracted
# afterwards: #90 found the derived form printing "2 measured below it" for a fleet with
# one slow host and one that produced no ratio, and fleet_coverage's contract asks for
# the miss count precisely so that derivation cannot come back. SCALE_HOSTS_NOTADM is
# hosts whose numbers no bar governs (#104); it is neither a clear nor a miss, and the
# sentence must not let it read as either.
# SCALE_HOSTS_BASE is the third of those: hosts with no bar because every candidate bar's
# reference artifact predates their admission (#6). BASE IS PER (HOST, CRITERION) AND THE
# SUBTRACTION IS PER HOST, hence the fourth counter: BASEONLY is the hosts BASELINE was the
# WHOLE of the verdict for, and only they leave the denominator. Counted, not derived —
# be5bb91 printed "-1 produced no ratio" when one host landed in two buckets, #90's item 2
# recurring at the last derived term. CHANGELOG `[Unreleased]` carries the whole finding.
SCALE_HOSTS_MISSED=0
SCALE_HOSTS_NOTADM=0
SCALE_HOSTS_BASE=0
SCALE_HOSTS_BASEONLY=0
# The fifth and sixth (docs/rulings.md rule 19). TWO counters for one class, it being the first
# that is per ROW: NOISY is hosts every row of which was out-resolved and is a bucket like
# NOTADM. ROWS is the disclosure, and it is the number that matters on the common path — one row
# of four scattering, host still voting — which the aggregate would otherwise be silent about.
SCALE_HOSTS_NOISY=0
SCALE_NOISY_ROWS=0
BASELINE_OWING=""
if [[ -z "$HOSTS" ]]; then
  unmeasured "no execution hosts, so the scaling criterion cannot be evaluated: unmeasured, not missed"
else
  remote_build_test_or_fail ./bench "$BENCHBIN" "$LOG" \
    "cross-compiled linux/${KEEL_GOARCH:-amd64} bench binary (Scale + Peak)" \
    "cross-compile of the linux/${KEEL_GOARCH:-amd64} bench binary"
  while read -r host; do
    # Re-read at the moment of measurement, not only in the preamble: a governor
    # that changed in between belongs to a machine somebody started using.
    # Split the way its two twins were (#73): this site was outside that sweep
    # because the collapsed branch printed '${gov:-unknown}' and so never *said* it
    # could not look. #76's guard makes the empty case reachable rather than fatal,
    # and a reachable branch that attributes an unanswered host to a governor that
    # changed is the exact defect #73 named — now one function's problem (#83), which
    # also retires this copy's lone "preamble read it" wording for "checked it".
    assert_governor "$host" measured
    clock_gate "$host" || continue
    # No boost knob is set: the fleet is virtualized and a guest owns none (ruled
    # 2026-08-17). §5 rule 5's instrument below establishes the clock instead.
    clock_head "$host" "$BENCHBIN" || continue

    # GOMAXPROCS is NOT set here. The thread count belongs to the benchmark row
    # (criterion 2) and the harness sets it per row; pinning it in the environment
    # would cap the eight-thread row at whatever this line happened to say.
    if ! remote_exec "$host" "$BENCHBIN" "${BFLAGS[@]}" -test.bench="$P5_BENCH_FILTER" >"$BENCHLOG" 2>&1; then
      # Two causes, two verdicts (§5 rule 6). A declined mask and a broken sweep are both
      # unmeasured, but they are unmeasured for opposite reasons -- the first is the harness
      # keeping a promise, the second is the harness failing -- and a reader who cannot tell
      # them apart will go looking for a bug in the benchmark.
      if grep -q '^keel-pin: REFUSED' "$BENCHLOG"; then
        unmeasured "[$host] no measurement was taken because it could not be pinned, which is the intended refusal and not a failure: $(sed -n 's/^keel-pin: REFUSED, //p' "$BENCHLOG" | head -1)"
      else
        unmeasured "[$host] the scaling benchmark run failed, so this host's judged ratio is unmeasured rather than short of the floor"
        sed 's/^/        /' "$BENCHLOG" | tail -20
      fi
      continue
    fi
    bench_csv "$BENCHLOG" "$host" >"$BENCHCSV" 2>"$LOG" || true
    [[ -s "$LOG" ]] && sed 's/^/        benchci: /' "$LOG"
    # GATE_PEAK's backend is DERIVED from this sweep's own active-kernel marker (#155 unit 2),
    # not hardcoded avx512: keel-bench-kern names the dispatched tile/backend, so the peak and
    # ceiling rows this host is judged against are the ones for the backend it actually ran.
    # amd64 reports avx512 (byte-unchanged); arm64 reports neon. An absent marker leaves GATE_PEAK
    # empty and the WANT_ROWS existence check below skips the host as unmeasured.
    # HOST_KERN is the SAME marker read WITHOUT the strip: `<tile>/<backend>`, e.g. 3x24/neon.
    # GATE_PEAK wants only the backend, because a Peak row is named for the backend; a judged
    # baseline wants the whole thing, because a baseline is a claim about a kernel (#167/#177).
    # Both come from one read, so they cannot name different kernels.
    HOST_KERN="$(marker "$(kern_key)" "$BENCHLOG" | awk '{print $1}')"
    _pk="${HOST_KERN##*/}"
    [[ -n "$_pk" ]] && GATE_PEAK="$P5_PEAK_PFX/$_pk"
    # The raw samples, kept (#110). Printed because a verdict that cannot be
    # recomputed from the numbers it was derived from is a verdict standing on a
    # log line — which is the state every judged run before this one is in, and
    # the reason their intervals can now only be re-read by band-top.
    info "[$host] samples archived: $BENCH_ARCHIVE"
    # ---- placement, read back off the measurement (§5 rule 5, adopted 2026-08-21)
    #
    # TWO INDEPENDENT READINGS OF ONE QUANTITY, which is the whole point: the mask the
    # harness asked the kernel for, and the width the Go runtime saw when it read its own
    # affinity. remote_exec refuses to run a benchmark it cannot pin, so an unpinned sweep
    # should be unreachable from here — this is the control on that claim, and it is a
    # control precisely because a requested mask that did not take is invisible to the
    # side that requested it. A criterion, not an info line: every ratio below divides one
    # placement-sensitive reading by another, and the era they are scoped to is named for
    # this mask.
    PINM="$(bench_pin "$BENCHLOG")"; PINW="${PINM##* }"; PINM="${PINM%% *}"
    PING="$(bench_gomaxprocs "$BENCHLOG")"
    if [[ -z "$PINW" ]]; then
      unmeasured "[$host] $(grep -q '^keel-pin: explicit=1' "$BENCHLOG" && echo "this sweep was pinned to an EXPLICITLY NAMED cpu list (KEEL_PIN_CPUS), which is an experimental arm and never an era reading: its placement is recorded on its own keel-pin line and is deliberately unparseable to bench_pin, so the arm is unmeasured HERE by construction rather than by a check — read it from the archive directory that declared it" || echo "this sweep recorded no affinity mask, so its placement is unknown rather than free: remote_exec writes a keel-pin line before every benchmark it pins and refuses the ones it cannot, so a log with neither is an instrument that did not report, and nothing here may be scoped to the $P5_ERA era on trust")"
      continue
    elif [[ "$PING" != "$PINW" ]]; then
      fail "[$host] the affinity mask was requested and did not take: the harness pinned $PINW cores ($PINM) and Go read GOMAXPROCS as [$PING] off its own affinity. A mask that only the requesting side can see is free placement with a label, which is the one artifact the era ledger exists to make impossible (§5 rule 5, #6)"
      continue
    fi
    # The width took; now the SHAPE, which the width cannot show. §5 rule 5 takes one core
    # per cache domain since 2026-08-22, and a mask confined to one CCD reads back as
    # GOMAXPROCS=8 exactly as a spread one does — so the criterion asserts the invariant the
    # pin line carries: as many distinct domains as min(width, domains the node had), and no
    # domain holding more than one core than another. Both are read off the archive, never
    # off this shell, for bench_pin's reason.
    PIND="$(bench_pin_doms "$BENCHLOG")"; PINND="${PIND##* }"; PIND="${PIND%% *}"
    if [[ -z "$PIND" || -z "$PINND" ]]; then
      unmeasured "[$host] the sweep recorded a mask but not its shape: no doms=/nodedoms= on the keel-pin line, so whether those $PINW cores span $PINW cache domains or one is unknown rather than assumed. Every archive taken under the confined form that preceded the 2026-08-22 amendment reads exactly like this, which is how the provisional arm identifies itself — and it is not a reading this era may claim (§5 rule 5)"
      continue
    fi
    if ! PINS="$(bench_pin_spread "$PIND" "$PINW" "$PINND")"; then
      fail "[$host] the mask took but is not the shape §5 rule 5 specifies: $PINW cores (mask $PINM) land on ${PINS%% *} distinct cache domains where min(width $PINW, node's $PINND) is $(cut -d' ' -f2 <<<"$PINS"), most-loaded minus least-loaded ${PINS##* }. One core per domain up to the width is what recovered 5.96× the stream bandwidth of the confined form, so a mask drifting back toward confinement measures a fraction of this machine and publishes it as the machine (§5 rule 5, rule 16, #6)"
      continue
    fi
    pass "[$host] placement pinned to $PINW cores over ${PINS%% *} of the node's $PINND cache domains (mask $PINM), confirmed three ways: the harness applied it, Go reports GOMAXPROCS=$PING off its own affinity, and the recorded domain list satisfies rule 5's spread invariant — so every row below carries -$PING and the numerator and denominator of each share came from the identical mask (§5 rule 5)"
    # The new instrument is checked against the one it replaced, on this run's own
    # samples. "benchci is benchstat plus resolution" is a claim until rounding its
    # CI back to %.0f%% reproduces benchstat's column cell for cell — and this gate
    # exists because the last instrument's defensible-looking behaviour was
    # published as safe without being run against the thing it described (#110).
    if go run ./tools/benchci -verify "$BENCHLOG" >/dev/null 2>"$LOG"; then
      pass "[$host] benchci reproduces the pinned benchstat: $(sed -n 's/.*-verify ok: //p' "$LOG")"
    else
      fail "[$host] benchci does not reproduce the pinned benchstat, so this host's intervals are not benchstat's statistics at higher resolution — they are a second opinion:"
      sed 's/^/        /' "$LOG"
    fi
    # Closes the series bracketing the judged sweep (§5 rule 5 as amended 2026-08-16).
    clock_post "$host" "$BENCHBIN" "$BENCHCSV" || continue

    WANT_ROWS=()
    for r in $P5_JUDGED; do
      WANT_ROWS+=("$(scale_name "$r" 1)" "$(scale_name "$r" "$P5_THREADS")")
    done
    # The ceiling's compute rows are required, not optional: they are the denominator
    # of this gate's headline criterion, and a missing denominator is a failure to
    # measure rather than a criterion to skip.
    WANT_ROWS+=("$(compute_name 1)" "$(compute_name "$P5_THREADS")")
    require_bench "[$host] the scaling ratios' inputs" \
      "$BENCHLOG" "$BENCHCSV" GFLOP/s "${WANT_ROWS[@]}" "$GATE_PEAK" || continue

    # ---- the per-host attainable ceiling, derived and printed before anything divides
    # by it (ruling on #6, 2026-08-20). Printed once per host, not once per row: it is
    # a property of the machine, and three copies of one derivation would read as three
    # witnesses (§5 rule 10).
    CEIL8="$(bench_gflops "$(compute_name "$P5_THREADS")" "$BENCHCSV")"
    CEIL1="$(bench_gflops "$(compute_name 1)" "$BENCHCSV")"
    # The 1-thread avx512 peak belongs here by that same argument, and was not here: it was
    # re-read once per routine INSIDE the loop below, past both of that loop's `continue`s, so
    # a host whose every routine bailed carried the PREVIOUS host's peak. Latent while its only
    # reader sat in the iteration that assigned it — a false-PASS mechanism the moment anything
    # after the loop reads it, which #100's Arm B is. Non-empty by construction: require_bench
    # above demands "$GATE_PEAK" under GFLOP/s, which is the same bench_stat call bench_gflops
    # makes, so it is not re-tested below (the idiom CEIL8P's note states).
    PEAK1="$(bench_gflops "$GATE_PEAK" "$BENCHCSV")"
    if [[ -z "$CEIL8" || -z "$CEIL1" ]]; then
      unmeasured "[$host] no measured ${P5_THREADS}-thread compute ceiling, so nothing here may be divided by one"
      continue
    fi
    # The shortfall 8x-the-1-thread-peak assumed away, now a number. Under 100% the old
    # denominator was unreachable; at or over it this host would have made it merely
    # unnecessary. NAMED AS A SHORTFALL AND NOT AS CLOCK DROOP: this line said "clock
    # droop" until the instrument was run on the dev host, which read 53.5% -- far past
    # anything a licence-level clock change explains, because 8 threads there land on a
    # mix of performance and efficiency cores. Core heterogeneity, SMT siblings sharing
    # one core's execution resources and shared-cache pressure all land in this same
    # number, and this gate distinguishes none of them (§5 rule 6: one cause, one
    # verdict, so a line that cannot separate three causes may not name one). The
    # criterion does not care which it is -- the point is that the shortfall is real and
    # measured rather than assumed to be zero.
    # Published because a summary that drops its CI makes its own correction unsizable (#6).
    # ONE RENDERER FOR THE DENOMINATOR (ruled 2026-08-28, #6). This line hand-built its own
    # `+/- %.2f%%` and never called bench_describe, so the ceiling — the denominator of every
    # share below — was the one reading in the log carrying no range and no disparity: rule
    # 20's concealment class, uncovered on the number where it matters most, having printed
    # +/- 0.00% over a 1.04% span on keel-skx's confirmation run. CEIL8P is that same phrase's
    # value token, so the nine verdict lines below cite the denominator in the rendering the
    # disclosure printed instead of a second one — benchstat's CSV field carries 5 significant
    # figures on some rates, so `%.4g` and the raw field are not identical by luck. Reached
    # only with a measured ceiling, the empty check above having already continued, which is
    # also why the "not measured" phrase cannot reach CEIL8P.
    CEIL8D="$(bench_describe "$(compute_name "$P5_THREADS")" "$BENCHCSV" GFLOP/s)"
    CEIL8P="${CEIL8D%% *}"
    info "[$host] ceiling: compute $CEIL8D measured at $P5_THREADS threads, against $CEIL1 at 1 thread — $(awk -v a="$CEIL8" -v b="$CEIL1" -v t="$P5_THREADS" 'BEGIN{printf "%.1f", 100*a/(b*t)}')% of ${P5_THREADS}x the 1-thread reading. That shortfall is what the retired ${SCALE_FLOOR_RETIRED}x floor's denominator assumed away; this gate measures it and does not attribute it, since clock droop, core heterogeneity and shared-cache pressure are indistinguishable here"
    for p in dot axpy; do
      bw="$(bench_stat "$(stream_name "$p" "$P5_THREADS")" "$BENCHCSV" GB/s)"
      bw1="$(bench_stat "$(stream_name "$p" 1)" "$BENCHCSV" GB/s)"
      if [[ -z "$bw" ]]; then
        info "[$host] ceiling: stream/$p not measured this run, so the memory term contributes nothing to the min() — see the note on CEIL_FRACTION: omitting it is the strict direction"
      else
        bw1v="${bw1%% *}"
        info "[$host] ceiling: stream/$p ${bw%% *} GB/s at $P5_THREADS threads, ${bw1v:-none} at 1 — reported. NOT yet in the min(): converting GB/s to a FLOP/s bound needs a declared DRAM traffic count and no benchmark declares one, so the ceiling in force is the compute term alone, which can only UNDERSTATE how close this host is to its true ceiling"
      fi
    done

    # ---- who this host is, and therefore which bar its class puts in force (#6)
    #
    # HOISTED ABOVE BOTH CONSUMERS on purpose. The share criterion and the README
    # criterion are two criteria of one class, and each probing for itself would let
    # them come to disagree about the host's identity between one line and the next —
    # the same argument that keys the registry on this exact string rather than on a
    # short name. scripts/host-baselines.tsv carries the design; this resolves only
    # the host-level half of it, since the registry is keyed on host × criterion and
    # the criterion half belongs inside the row loop.
    hcpu="$(remote_probe "$host" | cut -d'|' -f1 | sed 's/ *$//' || true)"
    # Which bar governs is now decided per criterion by baseline_state (#119), because the
    # two criteria of this class have different derivation sets; the host-level half that
    # remains is the witness, read once below and consumed by the README criterion too.
    # The witness that separates newness from an unmet obligation: has this SILICON been
    # judged in THIS ERA before. Read once per host because it is a fact about the tracked
    # index, not about a routine. Keyed on the CPU model rather than the hostname, matching
    # the registry next door — one key shared with the criterion that consumes it, and a
    # hostname key would hand a renamed host a second BASELINE. judged-runs.tsv records the
    # deviation from the ruling's wording and why it was taken.
    HOST_SPENT=0; baseline_spent "$BASELINE_WITNESS" "$hcpu" "$P5_ERA" && HOST_SPENT=1

    # ---- is this host's ceiling physically capable of being a ceiling (ruled 2026-08-22)
    #
    # Scanned ONCE PER HOST and over the judged rows only, then consumed by the share
    # criterion below. A ceiling point below a rate point it denominates says the
    # denominator was mismeasured, and a mismeasured denominator is a property of the
    # HOST's ceiling reading, not of the routine that tripped over it. keel-zen4's two
    # passes are why this is host-level and not per-row: pass 1 read 461.4 GFLOP/s
    # against three rates all above it, but pass 2 read 690.85 with ONE rate above and
    # two below, and a per-row test would have let those two PASS against a denominator
    # their own sibling proves impossible. Twice lucky is not a method.
    #
    # Strsm is excluded because it is judged against a floor on its own scaling and never
    # divides by the ceiling (§5 rule 6: a verdict may not be moved by a quantity it does
    # not use). It keeps whatever verdict its own inputs earn.
    CEIL_PAIRS=""
    for r in $P5_JUDGED; do
      CEIL_PAIRS="$CEIL_PAIRS $r=$(bench_gflops "$(scale_name "$r" "$P5_THREADS")" "$BENCHCSV")"
    done
    CEIL_IMP="$(bench_ceiling_refused "$CEIL8" "$CEIL_PAIRS")" || CEIL_IMP=""
    if [[ -n "$CEIL_IMP" ]]; then
      info "[$host] ceiling: REFUSED as a denominator — $CEIL8P GFLOP/s is below the ${P5_THREADS}-thread rate of $CEIL_IMP. Every share row on this host is unmeasured below; the scaling readings still print, and Strsm's floor still applies, because neither divides by this number"
    fi

    HOST_CLEARED=1
    HOST_MEASURED=1
    HOST_MISSED=0
    HOST_NOTADM=0
    HOST_BASE=0
    # Counted, not folded into the flags above: rule 19's class is PER ROW where every other
    # non-verdict here is per host, so a host can clear three bars and have its fourth row
    # out-resolved. The count decides after the loop, the only place that knows if it was all.
    HOST_NOISY=0
    HOST_NOISY_ROWS=0
    for r in "${P5_ROWS[@]}"; do
      one="$(scale_name "$r" 1)"
      many="$(scale_name "$r" "$P5_THREADS")"

      # ---- the numerator and the thread count: both declared, both checked
      RBAD=""
      for row in "$one" "$many"; do
        want_t="${row##*threads=}"
        fl="$(marker_row bench-flops "$BENCHLOG" name "$row")"
        th="$(marker_row bench-threads "$BENCHLOG" name "$row")"
        if [[ -z "$fl" ]]; then
          RBAD="$RBAD ${row}(no keel-bench-flops declaration: its rate has an unstated numerator)"
        else
          got="$(field flops "$fl")"; exp="$(flops_expect "$r" "$fl")"
          gf="$(field formula "$fl")"; wf="$(flops_formula "$r")"
          if [[ -z "$exp" ]]; then
            RBAD="$RBAD ${row}(declares no dimensions, so its flop count cannot be recomputed)"
          elif [[ "$got" != "$exp" ]]; then
            RBAD="$RBAD ${row}(declares flops=$got, this gate computes $exp)"
          elif [[ "$gf" != "$wf" ]]; then
            RBAD="$RBAD ${row}(declares formula=$gf, this gate's is $wf)"
          fi
        fi
        if [[ -z "$th" ]]; then
          RBAD="$RBAD ${row}(no keel-bench-threads declaration: nothing says how many workers this row ran on)"
        else
          gp="$(field gomaxprocs "$th")"; wk="$(field workers "$th")"
          [[ "$gp" == "$want_t" ]] || RBAD="$RBAD ${row}(ran at GOMAXPROCS=${gp:-unstated} where its own name says threads=$want_t)"
          [[ "$wk" == "$want_t" ]] || RBAD="$RBAD ${row}(used ${wk:-unstated} worker(s) where the name says $want_t: a bounded pool sized by GOMAXPROCS(0) is the design instruction)"
        fi
      done
      if [[ -n "$RBAD" ]]; then
        fail "[$host] $r: the scaling ratio's inputs do not check out:$RBAD"
        HOST_CLEARED=0; HOST_MEASURED=0
        continue
      fi

      lo="$(bench_ratio_lo "$many" "$one" "$BENCHCSV" GFLOP/s)"
      pt="$(bench_ratio "$many" "$one" "$BENCHCSV" GFLOP/s)"
      # BOTH, not just the bound: rule 19's clause SUBTRACTS $pt, and an unset one reads as 0 in
      # awk, so `p-l` goes large-negative and a missing point estimate would judge as a tight
      # reading. Checked here because eight sentences below also print it (§5 rule 6).
      if [[ -z "$lo" || -z "$pt" ]]; then
        unmeasured "[$host] $r: no bounded scaling ratio — benchstat established no interval, or no point estimate, and either is a failure to measure rather than a pass (lo='${lo:-}' point='${pt:-}')"
        HOST_CLEARED=0; HOST_MEASURED=0
        continue
      fi
      info "[$host] $r: 1 thread $(bench_describe "$one" "$BENCHCSV" GFLOP/s), $P5_THREADS threads $(bench_describe "$many" "$BENCHCSV" GFLOP/s)"
      # Reported, never judged (criterion 8). A single-thread peak times the thread
      # count is the only ceiling available here, and it assumes a clock that does
      # not drop with core count — which is exactly what it does on these parts. So
      # it over-estimates the ceiling, and says so.
      m8="$(bench_gflops "$many" "$BENCHCSV")"
      if [[ -n "$m8" ]]; then
        info "[$host] $r: $(awk -v a="$m8" -v b="$PEAK1" -v t="$P5_THREADS" 'BEGIN{printf "%.1f", 100*a/(b*t)}')% of ${P5_THREADS}x the single-thread ${GATE_PEAK#"$P5_PEAK_PFX"/} peak ($PEAK1 GFLOP/s) — reported, not a criterion, and that denominator ignores the clock's drop with core count"
      fi

      # Admission after the reading and before either bar (#104), the order p2 and p3 use:
      # the scaling is a fact worth having whatever the class, and only whether a FLOOR may
      # be applied is the class's business. A scaling floor is as much a claim about owned
      # silicon as percent-of-peak is — a partial-size guest's eight threads may sit on four
      # cores it shares with tenants this run cannot see.
      #
      # PER ROW, not once per host, so an unadmitted host prints its class up to three
      # times. Deliberate: adm_judgeable's contract is that it states the reading it
      # declines to judge, and each row has its own reading.
      if ! adm_judgeable "$host" "$GOV_PROV" \
           "$r scales ${pt}x at $P5_THREADS threads, ${lo}x net of CI"; then
        # Not a clear and not a miss. HOST_MEASURED drops too, because the aggregate's
        # `nmeas` counts hosts that produced a JUDGEABLE reading and this host produced
        # none — an unadmitted host left in nmeas would make "no host produced a
        # judgeable ratio" unreachable on a fleet where exactly that happened.
        HOST_NOTADM=1; HOST_CLEARED=0; HOST_MEASURED=0
        continue
      fi

      # ---- the declared work split, EVIDENCE and never a bar (#37/#89, retired as a
      # criterion 2026-10-05 by the ruling on #177)
      #
      # This was a whole second criterion -- a T8/T1 floor on Strsm, with its own derivation
      # set, its own margin, its own width cap in x, and a `continue` that kept this row out of
      # the share criterion below. All of that is gone and the row falls through. What remains
      # is what was always evidence rather than a threshold: the routine's declared work split,
      # and the Amdahl ceiling that split implies, which nine readings cleared.
      #
      # DRIVEN OFF THE MARKER AND NOT OFF A ROW LIST, which is what keeps the retired class from
      # growing back as a list of names: a routine either declares a p5-model line or it does
      # not, and only Strsm does. A row that declares none prints nothing here and is judged by
      # the share criterion exactly like the other three -- where the old code FAILED it, on the
      # strength of a floor "deferred to this measurement PLUS a model" that no longer exists.
      mdl="$(p5_line p5-model "$SWEEPLOG" "$r")"
      ru="$(field rank_update "$mdl")"; ds="$(field diag_solve "$mdl")"
      if [[ -n "$mdl" && -n "$ru" && -n "$ds" ]]; then
        # The work accounting is still checked, and it is still worth checking -- a split that
        # does not sum to 1 is a broken instrument, not a slow routine -- but it is reported.
        # It cannot lower HOST_MEASURED any more: that would be the retired criterion deciding
        # a host's coverage under another name.
        if ! awk -v a="$ru" -v b="$ds" 'BEGIN{s=a+b; exit !(s > 0.98 && s < 1.02)}'; then
          info "[$host] $r's declared model does not account for its work: rank_update=$ru + diag_solve=$ds does not sum to 1. Reported: no bar is set from it since 2026-10-05 (#177), so this says the marker is wrong rather than that the routine is slow"
        elif [[ -n "$STRSM_AMDAHL_NOTE" ]]; then
          amd="$(awk -v s="$ds" -v p="$P5_THREADS" 'BEGIN{ if (s < 0 || s >= 1 || p < 1) exit 1; printf "%.4f", 1/(s + (1-s)/p) }')" || amd=""
          if [[ -z "$amd" ]]; then
            info "[$host] $r work split at this shape: rank_update=$ru diag_solve=$ds — a work split, NOT a serial fraction; no Amdahl ceiling computed from it this run (diag_solve out of range)"
          else
            rel="$(awk -v v="$lo" -v c="$amd" 'BEGIN{ if (c <= 0) exit 1; printf "%+.2f%%", (v/c - 1)*100 }')" || rel="?"
            side="$(awk -v v="$lo" -v c="$amd" 'BEGIN{print (v >= c) ? "above" : "below"}')"
            info "[$host] $r work split at this shape: rank_update=$ru diag_solve=$ds. This is a WORK split, not a serial fraction: read as Amdahl s=$ds at p=$P5_THREADS it implies a ceiling of ${amd}x, and this run's ${lo}x sits $rel $side it. Nine readings above that ceiling are what falsified the model (#37/#89), and the bar that replaced it is itself retired now (#177): this row is judged as a SHARE below, with the other three"
          fi
        fi
      fi

      # ---- achieved against this host's OWN measured ceiling (ruling on #6, 2026-08-20)
      #
      # BOTH intervals in one call, which bench.sh's contract requires: this site divided
      # bench_gflops_lo by bench_gflops until 2026-08-21 and flattered every share by the
      # ceiling's own CI. The T8/T1 ratio is still printed, because it is what every
      # published row and historical log is stated in and DESIGN.md §4/P5 re-adjudicates
      # them against this — but it is no longer what decides anything.
      # The impossible-denominator refusal, before anything divides (ruled 2026-08-22).
      # AHEAD OF bench_ratio_lo AND NOT INSTEAD OF ITS EMPTY CHECK: that check catches an
      # unbounded rate or a non-positive ceiling, which are absent readings. This catches a
      # PRESENT reading that cannot be what its name says, and bench_ratio_lo answers such a
      # reading with a number — 152.7% raw arrived as 93.7% net of CI, which is a plausible
      # pass. So this cannot be expressed as a bar: at no confidence level is dividing by an
      # impossible ceiling a verdict, and there is no CI at which it becomes one.
      if [[ -n "$CEIL_IMP" ]]; then
        unmeasured "[$host] $r: no share of the ${P5_THREADS}-thread ceiling is computable — the ceiling reading $CEIL8P GFLOP/s sits BELOW a rate it denominates ($CEIL_IMP), so it is not a ceiling for this run. Refused rather than failed: this says the denominator was mismeasured, not that $r regressed"
        HOST_CLEARED=0; HOST_MEASURED=0
        continue
      fi
      ratio="$(bench_ratio_lo "$many" "$(compute_name "$P5_THREADS")" "$BENCHCSV" GFLOP/s)"
      if [[ -z "$ratio" ]]; then
        unmeasured "[$host] $r: no bounded fraction of the ${P5_THREADS}-thread ceiling ($CEIL8P GFLOP/s) can be formed — an unbounded rate or a non-positive ceiling, and the printed ceiling says which. Either is a broken denominator rather than a verdict"
        HOST_CLEARED=0; HOST_MEASURED=0
        continue
      fi
      frac="$(awk -v x="$ratio" 'BEGIN{ printf "%.1f", 100*x }')"

      # ---- width admissibility (docs/rulings.md rule 19, ruled 2026-08-22 on #6). Three local
      # choices; the law is in the ruling. The cap is BASELINE_MARGIN, this criterion's own
      # declared slack. The width is POINTS OF SHARE, because the bar is in points and a
      # relative rate CI converts to more or fewer of them depending on how high the share sits
      # (#110's units error, one criterion over). And it sits BEFORE bar selection, so it cannot
      # be read as choosing which bar a wide row is measured against.
      ratio_raw="$(bench_ratio "$many" "$(compute_name "$P5_THREADS")" "$BENCHCSV" GFLOP/s)"
      # A can't-happen written as a refusal, not a fall-through: an absent instrument that
      # defaults to judging greens forever and tells no reader which it was.
      if [[ -z "$ratio_raw" ]]; then
        unmeasured "[$host] $r: the share's point estimate is missing where its lower bound is not, so the width of its interval — the quantity that decides whether this share can be adjudicated at all — is not computable. A row of unknown resolution is not a row within cap, so it is refused rather than judged (docs/rulings.md rule 19)"
        HOST_CLEARED=0; HOST_MEASURED=0
        continue
      fi
      SHARE_WIDTH="$(awk -v r="$ratio_raw" -v n="$ratio" 'BEGIN{ printf "%.2f", 100*(r-n) }')"
      if awk -v w="$SHARE_WIDTH" -v c="$BASELINE_MARGIN" 'BEGIN{exit !(w > c)}'; then
        reported "[$host] $r reaches ${frac}% of this host's measured ${P5_THREADS}-thread ceiling ($CEIL8P GFLOP/s), scaling ${pt}x / ${lo}x — NOISE-LIMITED, NOT JUDGED: the intervals cost this share ${SHARE_WIDTH} points (raw $(awk -v x="$ratio_raw" 'BEGIN{printf "%.1f", 100*x}')% net to ${frac}%), which exceeds the ${BASELINE_MARGIN}-point margin every bar here is set by, so no comparison at this bar has the resolution to decide it. The reading stands and is archived; what is refused is the verdict, not the number"
        HOST_NOISY_ROWS=$((HOST_NOISY_ROWS + 1))
        continue
      fi

      # ---- which bar is in force for this host x this criterion (#6, ruled 2026-08-21)
      #
      # The states are decided from two tracked artifacts rather than from a flag, and every
      # one of them printed with its derivation. The fleet bar is the default only for the
      # hosts that derived it; for everyone else absence of a row is either newness or an
      # obligation, and which one it is is not this criterion's opinion. Both artifacts are
      # read at (cpu_model, era): a baseline governs only readings from the instrument that
      # produced it, so an era boundary renders BASELINE fleet-wide once instead of
      # convicting every host of a methodology change. The classification itself is
      # baseline_state, which was shared with a ratio criterion until #177 retired it; one
      # criterion now calls it here and gate-p3 calls it for peak/*.
      #
      # ---- THE KEY CARRIES THE DISPATCHED MICROKERNEL (#177, 2026-10-05)
      #
      # It read `share/$r`. A baseline is a claim about what a kernel achieved on a host, and a
      # key with no kernel in it carries that claim across a kernel change: ALL EIGHT arm64
      # rows in scripts/host-baselines.tsv were measured on 8x8/neon -- read off 029e24f's own
      # keel-bench-kern marker in the archives their source column names, not inferred -- and
      # were being applied on 3x24/neon, two dispatch changes later. The three amd64 rows are
      # 2x32/avx512 from 969c360 and have not moved, which is the point: the hazard is per host
      # and a shape-blind key cannot tell the two cases apart. #167 keyed peak/* on the full measured configuration for exactly
      # this reason and said so; its scale/* and share/* siblings were left bare. Same form as
      # that one, deliberately -- `<criterion>/<tile>/<backend>/<row>`, so a reader sorting
      # scripts/host-baselines.tsv sees one convention and not two.
      #
      # RE-KEYING ALONE WAS REFUSED, and the refusal is why this lands at an era boundary. It
      # was attempted on 2026-10-05 and the witness mechanism caught it: rule 17(a)'s witness is
      # keyed on (cpu_model, era) and NOT on the criterion key, so a re-key makes the registry
      # lookup miss while the witness stands, and every row resolves `owing` -- eight FAILs
      # where first sights were predicted (archive/arm64-register-attempt/). That is the
      # mechanism working, not a bug to route around: a re-key must not be able to launder a
      # registered obligation into newness. Era ceil8 is the door; the key string was a way
      # around it. With the era new, baseline_lookup and baseline_spent BOTH miss, so the state
      # is `new` and the row renders BASELINE exactly once -- which is what makes this an
      # amendment that convicts rather than a loosening (§5 rule 16(c)).
      if [[ -z "$HOST_KERN" ]]; then
        # Fail-closed on the one input the key cannot be formed without. Unreached today: the
        # same marker seeds GATE_PEAK above and the WANT_ROWS check skips a host whose peak row
        # is absent — so this is a second reader of one marker, written as a refusal because the
        # alternative is a key of `share//neon/Sgemm`, which would miss every registry row and
        # read as newness (§5 rule 12).
        unmeasured "[$host] $r reaches ${frac}% of this host's measured ${P5_THREADS}-thread ceiling ($CEIL8P GFLOP/s), but the sweep declared no keel-bench-kern marker, so the dispatched microkernel is unknown and this criterion's key cannot be formed. A baseline is a claim about a kernel; an unkeyed reading is unjudged rather than cleared (#177)"
        HOST_CLEARED=0; HOST_MEASURED=0
        continue
      fi
      BCRIT="share/$HOST_KERN/$r"; BBAR="$CEIL_FRACTION"
      BWHY="the fleet bar, whose derivation is printed in this criterion's preamble"
      BSTATE="$(baseline_state "$BASELINE_REGISTRY" "$BASELINE_WITNESS" "$hcpu" "$BCRIT" "$P5_ERA" "$CEIL_DERIVED_FROM")"
      if [[ "$BSTATE" == nokey ]]; then
        # FAIL-CLOSED, and not a fallback to the fleet bar: the host's identity is the key
        # to its bar, so without it there is no bar in force, and a reading judged against
        # a bar that may not be this host's is not a verdict. Falling back would be looser
        # than the truth for any host whose registered baseline sits above the fleet's.
        # UNEXERCISED: an unreadable model means remote_probe failed, and a host that
        # cannot answer a probe did not produce the benchmark rows this line stands after
        # — so the branch is written fail-closed and stated as unreached (§5 rule 12).
        unmeasured "[$host] $r reaches ${frac}% of this host's measured ${P5_THREADS}-thread ceiling ($CEIL8P GFLOP/s), but the CPU model is unreadable so no bar can be keyed to this host: the reading is unjudged rather than cleared (#6)"
        HOST_CLEARED=0; HOST_MEASURED=0
        continue
      elif [[ "$BSTATE" == conflict ]]; then
        # Two independent statements of who governs a host, disagreeing. Reported rather
        # than resolved by precedence: a silent winner here would judge a host against a
        # bar neither the registry nor CEIL_DERIVED_FROM meant it to have.
        fail "[$host] $BCRIT is claimed by both CEIL_DERIVED_FROM and $BASELINE_REGISTRY, so two artifacts disagree about which bar governs this host and neither may be applied (#6)"
        HOST_CLEARED=0; HOST_MEASURED=0
        continue
      elif [[ "$BSTATE" == new || "$BSTATE" == owing ]]; then
        # The class itself. The candidate row is fully formed so that landing it is a
        # review and not a re-derivation — but its estimator column says what one run can
        # support, which is a draw and not a reference (§5 rule 16). The gate proposes;
        # it never writes the registry.
        # It records $frac, which is NOT a rounding (#143): $ratio carries 3 decimals of a
        # fraction, so 100*$ratio has one and $frac reproduces it exactly. If
        # bench_ratio_lo gains resolution this line must too; the comparison below already
        # did, which is why it reads $ratio.
        baseline_candidate "$BASELINE_CANDIDATES" "$hcpu" "$BCRIT" "$P5_ERA" "$frac" \
          "SINGLE DRAW from gate-p5 at $P5_REV -- NOT landable as-is (§5 rule 16): re-reduce as a median over N archived runs before committing" \
          "$BENCH_ARCHIVE" "$(date -u +%Y-%m-%d)" \
          "admitted after CEIL_FRACTION's derivation set, so the fleet bar's reference artifact predates this host"
        if [[ "$BSTATE" == new ]]; then
          # The witness that spends this era's one BASELINE is proposed HERE, beside the
          # baseline it spends, and once per host rather than once per routine. Both rows
          # land in one reviewed commit or neither does; landing neither leaves the host
          # unregistered and re-renders BASELINE next run, which is the honest state and is
          # printed as a debt below rather than absorbed (judged-runs.tsv states the trade).
          witness_once
          baseline "[$host] $r reaches ${frac}% of this host's measured ${P5_THREADS}-thread ceiling ($CEIL8P GFLOP/s), and this silicon has no registered baseline and no witness row in era $P5_ERA: the fleet bar's reference artifact predates its admission to this era, so the reading is RECORDED as its candidate baseline rather than judged (#6). Candidate rows: $BASELINE_CANDIDATES and $WITNESS_CANDIDATES"
        else
          BASELINE_OWING="$BASELINE_OWING $host/$BCRIT"
          fail "[$host] $r has no registered baseline in $BASELINE_REGISTRY for era $P5_ERA, and $BASELINE_WITNESS says this silicon was already judged in that era — so the absence is an unmet registration rather than newness, and BASELINE is spent (#6). Land the candidate row emitted at $BASELINE_CANDIDATES"
        fi
        HOST_CLEARED=0; HOST_MEASURED=0
        continue
      elif [[ "$BSTATE" == registered ]]; then
        # Field 3 is the era, matched by baseline_lookup, so value/estimator/source/as_of are
        # 4..7. Named here because these ordinals moved when the era column landed and an
        # off-by-one would print a bar made out of a date.
        BROW="$(baseline_lookup "$BASELINE_REGISTRY" "$hcpu" "$BCRIT" "$P5_ERA")"
        bval="$(awk -F'\t' '{print $4}' <<<"$BROW")"
        BBAR="$(awk -v b="$bval" -v m="$BASELINE_MARGIN" 'BEGIN{printf "%.1f", b-m}')"
        BWHY="this host's registered baseline ${bval}% (era $(awk -F'\t' '{print $3}' <<<"$BROW")) less the same ${BASELINE_MARGIN} points of margin the fleet bar uses (estimator: $(awk -F'\t' '{print $5}' <<<"$BROW"); recomputable from $(awk -F'\t' '{print $6}' <<<"$BROW"); registered $(awk -F'\t' '{print $7}' <<<"$BROW"))"
      fi

      # THE RESOLVED BAR DECIDES, NOT THE FLEET CONSTANT (#119). This read `-z $CEIL_FRACTION`,
      # which let a suspended fleet bar excuse a host whose own registered bar was sitting in
      # $BBAR two lines up — a per-host bar overridden by the absence of a bar that does not
      # govern it. It is REACHED THIS ERA, where it was unreachable while 44.2 stood: with the
      # constant suspended, a host inside CEIL_DERIVED_FROM resolves `fleet` and lands here.
      # That it is stricter when reached is what makes the distinction safe, and it stays
      # fixture-checked rather than asserted: baseline-test.sh drives registered-with-an-empty-
      # fleet-bar and requires a verdict rather than a pass, so a registered host cannot take
      # this branch. $BBAR is empty only when a fleet-governed host meets an empty constant.
      if [[ -z "$BBAR" ]]; then
        # Measured, reported, and the input to setting the bar rather than a bar itself. Named
        # as unjudged so no reader can mistake a silent pass for cleared coverage — this class
        # HAS no fraction in force right now.
        pass "[$host] $r reaches ${frac}% of this host's measured ${P5_THREADS}-thread ceiling ($CEIL8P GFLOP/s), scaling ${pt}x / ${lo}x net of CI — measured and REPORTED, NO FRACTION IN FORCE in era $P5_ERA $(if [[ "$KEEL_ELEM" == f64 ]]; then echo "(#6, #193): no fraction has ever been typed at float64, so this reading is an input to deriving the first one; the retired ${SCALE_FLOOR_RETIRED}x floor is not applied"; else echo "(#6, #177): 44.2 was typed 2026-08-22 and is retired at the 2026-10-05 boundary, where Strsm joined this class and every judged baseline gained the dispatched kernel ($HOST_KERN here) in its key. This reading is an input to re-deriving the fraction; neither 44.2, nor the suspended 51.0 before it, nor the retired ${SCALE_FLOOR_RETIRED}x floor is applied"; fi)"
      # $ratio, not the rendered $frac (#143), and 100* because $ratio is a fraction
      # and every bar here is in points — a substitution without it fails everything.
      elif awk -v v="$ratio" -v f="$BBAR" 'BEGIN{exit !(100*v >= f)}'; then
        pass "[$host] $r reaches ${frac}% of this host's measured ${P5_THREADS}-thread ceiling ($CEIL8P GFLOP/s) (>= ${BBAR}%, $BWHY), scaling ${pt}x / ${lo}x net of CI"
      else
        fail "[$host] $r reaches only ${frac}% of this host's measured ${P5_THREADS}-thread ceiling ($CEIL8P GFLOP/s) (< ${BBAR}%, $BWHY), scaling ${pt}x / ${lo}x net of CI"
        HOST_CLEARED=0
        HOST_MISSED=1
      fi
    done

    # ---- every row noise-limited: the host adjudicated nothing (docs/rulings.md rule 19)
    #
    # Both flags start at 1 and are only ever lowered, so a host every row of which rendered
    # REPORTED would leave this loop looking like a clean sweep — the vacuous pass §5 rule 6
    # exists against, arriving through a class designed to be green-compatible. Against the row
    # COUNT and not a "judged something" flag, which would have to be set on all eight paths
    # that reach a verdict and would be invisible on a healthy run if one were missed. Its own
    # bucket, not no-coverage, whose sentence would be false about a printed reading.
    if [[ "$HOST_NOISY_ROWS" -gt 0 && "$HOST_NOISY_ROWS" -eq "${#P5_ROWS[@]}" ]]; then
      HOST_NOISY=1; HOST_CLEARED=0; HOST_MEASURED=0
      # info and not a verdict, on CEIL_IMP's precedent above: this states the CONSEQUENCE of
      # lines already printed, and the aggregate is where one red is issued for it. A second
      # red here would convict the host twice for one condition, and it would also make a
      # green-compatible class not green-compatible at the level a reader greps.
      info "[$host] all ${#P5_ROWS[@]} rows are noise-limited, so this host adjudicated nothing this run and is neither a clear nor a miss. Its readings above stand as measured; the aggregate below is what refuses (#6, docs/rulings.md rule 19)"
    fi

    # ---- retention, printed and not judged (criterion 8, issue #26)
    rk="$(marker bench-retention "$BENCHLOG")"
    [[ -n "$rk" ]] && info "[$host] retention (the blocked nest against its own microkernel): $rk — reported, never judged; #26 is a direction to work in, not a threshold invented after the fact"

    # ---- the L1 routines' rates, printed and NOT YET JUDGED (#56, 2026-10-01)
    #
    # WHAT THIS CLOSES AND WHAT IT DOES NOT. #47's regression was invisible to every gate
    # because no gate measured these routines at all; after this it is visible in the gate that
    # signs the certificate, per host, with its interval. That is the half of #56 that needed no
    # ruling. The bar itself is NOT here, and the reason is a unit the ruling did not reach:
    # BASELINE_MARGIN is 2.6 PERCENTAGE POINTS, which is meaningless against a GFLOP/s rate, and
    # #119 is explicit that the share and ratio margins are not reused for each other precisely
    # because their units differ. Typing a third constant here would be a free parameter chosen
    # after seeing the readings -- the thing this project refuses. So these rows are REPORTED,
    # and the rows a bar needs start accumulating from this run either way.
    #
    # NOT in WANT_ROWS/require_bench on purpose: that gates with `continue`, so a missing L1 row
    # would skip the host's JUDGED criteria over a reported one. Absence is stated below instead.
    #
    # P5_L1_SIZES must match bench/bench_test.go's `sizes`. It is not derived from it, and the
    # mismatch is self-announcing rather than silent: a size this gate asks for and the binary
    # does not emit lands in L1_ABSENT and is printed, so the failure mode is a stated gap and
    # never a quietly shorter sweep.
    # THE UNIT IS PER ROUTINE, and Isamax is why. It reports MB/s and deliberately no GFLOP/s --
    # bench/bench_test.go says so at the call site: "Isamax does comparisons, not arithmetic.
    # Reporting a flop rate for it would be inventing a numerator." Asking for GFLOP/s there
    # returns empty, so a single-metric loop would have marked all four of its rows absent on
    # every run forever: a permanent false gap in the tally, indistinguishable from a sweep that
    # failed to emit them. The unit travels with each printed line for the #119 reason -- a list
    # whose rows are in different units is the one shape a future bar must not be typed against
    # as though it were homogeneous.
    L1_SEEN=0; L1_ABSENT=""; L1_REGRESSED=""; L1_HELD=0; L1_NEW=0; L1_OWING=""; L1_UNRES=""; L1_RPT=""; L1_DRIFT=""
    for lr in $P5_L1; do
      # `B/s`, not `MB/s`: tools/benchci normalises the unit testing.B reports, so asking for the
      # unit as the benchmark SPELLS it returns nothing. Asking the CSV what units it carries
      # (`grep '^,'`) is how this was settled rather than by reading the benchmark source --
      # the consumer's spelling is the one that resolves. Scaled to GB/s for the printed line
      # because a raw B/s reading renders as 3.89815e+09, which no reader compares by eye.
      case "$lr" in
        Isamax|Idamax) lmetric="B/s"; lscale=1000000000; lunit="GB/s" ;;
        *)      lmetric="GFLOP/s"; lscale=1; lunit="GFLOP/s" ;;
      esac
      lline=""
      for ln in $P5_L1_SIZES; do
        lrow="$P5_L1_PFX$lr/n=$ln"
        read -r lmed _lci llo lhi _ _ <<<"$(bench_stat "$lrow" "$BENCHCSV" "$lmetric")" || :
        if [[ -z "${lmed:-}" || "$lmed" == inf ]]; then L1_ABSENT="$L1_ABSENT $lrow"; continue; fi
        L1_SEEN=$((L1_SEEN + 1))
        # #179: below the judged tier, a reading is printed and never compared or proposed --
        # rule 19's refusal applied to between-run spread (docs/rulings.md). Not `new`: a
        # proposed row for an unjudged tier would be landed and then read by nothing.
        [[ " $P5_L1_JUDGED " == *" $ln "* ]] || L1_RPT="$L1_RPT $lrow"
        # Rounded for the line, never for a comparison: nothing here compares, and when a bar
        # does arrive it must read the unrounded value (#143's rule, stated now so the next
        # editor does not reach for $lline).
        lline="$lline n=$ln $(awk -v v="$lmed" -v s="$lscale" 'BEGIN{printf "%.2f", v/s}')($(awk -v v="$llo" -v s="$lscale" 'BEGIN{printf "%.2f", v/s}'))"

        # ---- THE BAR: criterion 9's rule, BOTH halves (ruled 2026-10-01; completed 2026-10-21,
        # #179/#180). A regression needs the intervals disjoint on the wrong side (run UPPER bound
        # below the registered LOWER bound) AND this run's lower bound more than README_TOL below
        # the baseline -- the same-claim band the row was admitted under (#178). Until 2026-10-21
        # it took only the first half while claiming criterion 9's discipline, and that version
        # failed 4 rows of arm64's own founding run against the baselines founded on it: within-run
        # intervals are narrower than between-run drift. A shift inside the band is still PRINTED.
        # BASELINE_MARGIN's 2.6 points remain the wrong unit for a rate (#119).
        #
        # ONE-SIDED ON PURPOSE. Criterion 9 tests overlap in both directions because a published
        # number drifting either way is stale. This is a REGRESSION bar: a reading above its
        # baseline is the library getting faster, which is not a defect. Stated because a future
        # editor reading "CI-overlap" may reach for the symmetric form.
        #
        # SINCE is this criterion's birthday (#169). Without it every already-registered host
        # resolves `owing` -> FAIL for a criterion that did not exist when it registered.
        [[ " $P5_L1_JUDGED " == *" $ln "* ]] || continue
        lcrit="rate/$lr/n=$ln"
        lstate="$(baseline_state "$BASELINE_REGISTRY" "$BASELINE_WITNESS" \
                                 "$hcpu" "$lcrit" "$P5_ERA" "" "$L1_CRIT_SINCE")"
        case "$lstate" in
          registered)
            lbrow="$(baseline_lookup "$BASELINE_REGISTRY" "$hcpu" "$lcrit" "$P5_ERA")"
            lblo="$(awk -F'\t' '{print $4}' <<<"$lbrow")"
            # $lhi and $lblo unrounded, never the rendered $lline (#143).
            # +0 on both: awk would compare these as STRINGS if either failed to look numeric,
            # and that is precisely how the unset-variable version of this line (it read $lhi
            # while the read bound $_lhi) returned "" < "55.3" == true and reported a regression
            # on every registered row instead of erroring. shellcheck SC2154 caught it.
            # #179/#180 (ruled 2026-10-21): criterion 9's WHOLE rule, one-sided, on the
            # statistic the row was admitted on. See l1_bucket in gate-lib.sh.
            case "$(l1_bucket "$lhi" "$llo" "$lblo" "$README_TOL")" in
              held)      L1_HELD=$((L1_HELD + 1)) ;;
              drift)     L1_HELD=$((L1_HELD + 1))
                         L1_DRIFT="$L1_DRIFT $lcrit(hi=$lhi below $lblo, lo=$llo within ${README_TOL})" ;;
              regressed) L1_REGRESSED="$L1_REGRESSED $lcrit(hi=$lhi below $lblo, lo=$llo past ${README_TOL})" ;;
              *)         L1_UNRES="$L1_UNRES $lcrit(unreadable: hi=$lhi lo=$llo base=$lblo)" ;;
            esac ;;
          new)
            L1_NEW=$((L1_NEW + 1))
            baseline_candidate "$BASELINE_CANDIDATES" \
              "$hcpu" "$lcrit" "$P5_ERA" "$llo" \
              "net-of-CI lower bound of this run, $lunit; the bar is a RUN whose upper bound falls below this (#56, CI-disjointness)" \
              "$BENCH_ARCHIVE" "$(date -u +%Y-%m-%d)" \
              "first sight of $lcrit: no row and no witness predating this criterion (#169)"
            # THE WITNESS IS THE HOST'"'"'S, NOT A CRITERION'"'"'S (#178, ruled 2026-10-07). This arm
            # proposed a baseline row and no witness, so a host whose ONLY first sight was here
            # got its BASELINE back on every run forever. See the once-per-host guard'"'"'s comment
            # at the share criterion for the whole ruling; the guard is HOST_BASE, shared, so
            # whichever arm reaches it first proposes the one row and the others do not repeat it.
            witness_once ;;
          owing)
            L1_OWING="$L1_OWING $lcrit" ;;
          *)
            L1_UNRES="$L1_UNRES $lcrit($lstate)" ;;
        esac
      done
      [[ -n "$lline" ]] && info "[$host] L1 $lr $lunit, median(net of CI):$lline"
    done
    # The tally states what it did not see INSIDE the number (§5 rule 12): a count of rows read
    # with no statement of rows missed would read as full coverage of the six shipped routines.
    L1_WANT=$(( $(printf '%s\n' $P5_L1 | grep -c .) * $(printf '%s\n' $P5_L1_SIZES | grep -c .) ))
    if [[ "$L1_SEEN" -eq 0 ]]; then
      unmeasured "[$host] no L1 rows in this sweep at all, so none of the six shipped L1 routines is judged here — unmeasured, not cleared (#56)"
    else
      # ONE verdict for the host's L1 set, not 24. The registry keys are per (routine, size)
      # because rates differ by more than 2x across sizes, but a verdict per row would put 120
      # lines in a five-host certificate and bury the one that moved.
      #
      # PRECEDENCE, and every term printed inside the number (§5 rule 12): a resolved regression
      # outranks everything, then an unmet registration, then a state this criterion cannot read,
      # then first sight. A missing row is named in every branch, because 24-of-24 and 20-of-24
      # are different claims and only one of them is full coverage.
      l1cov="$L1_SEEN of $L1_WANT routine-size rows${L1_ABSENT:+, absent:$L1_ABSENT}${L1_RPT:+; $(wc -w <<<"$L1_RPT" | tr -d ' ') reported, not judged}"
      [[ -n "$L1_RPT" ]] && reported "[$host] L1 rows below the judged tier ($P5_L1_JUDGED) are printed above and not compared: $P5_L1_WHY:$L1_RPT"
      if [[ -n "$L1_REGRESSED" ]]; then
        fail "[$host] L1 regression, whole interval below the registered baseline:$L1_REGRESSED ($l1cov; $L1_HELD held, $L1_NEW first-sight)"
      elif [[ -n "$L1_OWING" ]]; then
        fail "[$host] L1 rows with no registered baseline whose witness postdates this criterion, so the absence is an unmet registration:$L1_OWING ($l1cov)"
      elif [[ -n "$L1_UNRES" ]]; then
        unmeasured "[$host] L1 rows whose governing bar this run could not resolve:$L1_UNRES ($l1cov) — unmeasured, not cleared"
      elif [[ "$L1_HELD" -eq 0 ]]; then
        baseline "[$host] all $L1_NEW measured L1 rows are first sight in era $P5_ERA — RECORDED as candidate baselines, not judged ($l1cov). Candidates: $BASELINE_CANDIDATES"
      else
        pass "[$host] every registered L1 row holds its baseline: $L1_HELD held, $L1_NEW first-sight ($l1cov)${L1_DRIFT:+; disjoint but inside the same-claim band, printed so no shift is absorbed silently:$L1_DRIFT}"
      fi
    fi

    # ---- the README's published numbers, against this run (criterion 9)
    #
    # Checked against the judged sweep, which since 2026-08-17 is the only pass there
    # is: a README row and the verdict now describe the same regime. At float64 the block is the
    # keel-numbers-f64 one (README_BEGIN), published by #203, which lifted the #193 guard here.
    if [[ ! -r README.md ]]; then
      fail "README.md is missing, and DESIGN.md §4/P5 asks for it with honest numbers in it"
    else
      # hcpu is resolved once per host above, with the derivation-set membership and the
      # prior-archive witness this criterion's three states share with the share bar's.
      RROWS="$(awk -v b="$README_BEGIN" -v e="$README_END" '
        index($0, b) { inb = 1; next }
        index($0, e) { inb = 0 }
        inb && /^\|/ { print }' README.md)"
      if [[ -z "$RROWS" ]]; then
        fail "[$host] README.md has no \`keel-numbers\` block, so its published numbers cannot be re-measured by the gate that ships them"
      elif [[ -z "$hcpu" ]]; then
        # The missing block above is checked first and stays FAIL: that is a fact
        # about this repository, true whoever asks. This one is a fact about the
        # host, and an empty CPU model matches no README row at all — which the
        # RMATCH branch below would have reported as "publishes no row for ''",
        # a claim about the README earned by a host that stopped answering (#76).
        unmeasured "[$host] the CPU model is unreadable, so this host's README rows cannot be located: an empty model matches no row, and that is not the README publishing none"
      else
        RMATCH=0; RBADN=""; RDEN1=""; RDENT=""; RDENSKIP=0
        # This host's REFERENCE-CI corpus: benchci over its canonical era archives (#163/#165),
        # computed once here so each row below overlaps its reference interval against the run's.
        # Gate-side read, nothing published; unreadable/absent archives leave REFCSV empty and every
        # row falls back to the README_TOL band (fail-closed to the prior center-band behaviour).
        REFCSV=""; read -r -a REF_ARCH <<<"$(readme_ref_archives "$hcpu")"
        if [[ "${#REF_ARCH[@]}" -gt 0 && -r "${REF_ARCH[0]}" ]]; then
          REFPOOL="$(mktemp)"; REFCSV="$(mktemp)"
          if cat "${REF_ARCH[@]}" >"$REFPOOL" 2>/dev/null && go run ./tools/benchci "$REFPOOL" >"$REFCSV" 2>/dev/null; then :; else REFCSV=""; fi
          rm -f "$REFPOOL"
        fi
        while IFS= read -r row; do
          [[ -n "$row" ]] || continue
          rcpu="$(awk -F'|' '{gsub(/^ +| +$/, "", $2); print $2}' <<<"$row")"
          rben="$(awk -F'|' '{gsub(/^ +| +$/, "", $3); print $3}' <<<"$row")"
          rthr="$(awk -F'|' '{gsub(/^ +| +$/, "", $4); print $4}' <<<"$row")"
          rgf="$(awk -F'|'  '{gsub(/^ +| +$/, "", $5); print $5}' <<<"$row")"
          rden="$(awk -F'|' '{gsub(/^ +| +$/, "", $6); print $6}' <<<"$row")"
          # the header row and its separator carry no measurement
          [[ -z "$rcpu" || "$rcpu" == CPU || "$rcpu" == ---* ]] && continue
          [[ "$hcpu" == *"$rcpu"* ]] || continue
          RMATCH=$((RMATCH + 1))
          if [[ -z "$rden" ]]; then
            RBADN="$RBADN ${rben}/threads=${rthr}(no denominator column: never a number without one, §7 rule 7)"
            continue
          fi
          # ARM B (#100): the denominator column's VALUE, where this criterion tested only that
          # the column was non-empty. Every share a host publishes divides by one quantity —
          # the 1-thread avx512 peak, or that peak times the thread count — so 9 sentences
          # reduce to 1 number, and it is one this gate already measures. Arm A (P == 100·R/D)
          # is refused, not deferred: its band is derived from how many digits each figure was
          # printed to and ranges 0.05→0.868 points across the block, so on its widest row it
          # cannot see a share mistyped by half a point. That is #110's class.
          rd="$(sed -nE 's|^[^%]*% of ([0-9]+(\.[0-9]+)?) GFLOP/s.*|\1|p' <<<"$rden")"
          if [[ -z "$rd" ]]; then
            RBADN="$RBADN ${rben}/threads=${rthr}(denominator column names no '<N> GFLOP/s' quantity, so what its share divided by is unstated)"
            continue
          fi
          # Judged at the two thread counts an identity exists for; anything else is COUNTED and
          # named in the verdict rather than refused, since a future row at another width would
          # be correct and this arm simply has no identity to check it by (§5 rule 12).
          if [[ "$rthr" == 1 ]]; then RDEN1="$RDEN1 $rd"
          elif [[ "$rthr" == "$P5_THREADS" ]]; then RDENT="$RDENT $rd"
          else RDENSKIP=$((RDENSKIP + 1)); fi
          rname="$(row_name "$rben" "$rthr")"
          if [[ -z "$rname" ]]; then
            RBADN="$RBADN ${rben}/threads=${rthr}(no benchmark family here addresses this published name, so criterion 9 cannot re-measure it — #113)"
            continue
          fi
          # CI-OVERLAP (criterion 9, #163 2026-09-15). A published rate is a benchstat MEDIAN over
          # the era's pooled samples — an estimator with an interval — and so is this run's reading.
          # Two estimators are CONSISTENT iff their confidence intervals OVERLAP. The reference
          # interval [rlo,rhi] is read HERE from the canonical archives via benchci (README numbers
          # untouched); the run interval [mlo,mhi] is this run's benchstat CI. The row passes when
          # they overlap; only when they are DISJOINT (or a run interval is unbounded, or no
          # reference corpus resolved) does the flat README_TOL band decide — and it still binds, so
          # a cell whose intervals miss AND whose center is >5% off is a different claim and FAILs.
          # This corrects a flat center-to-center band that, on a cell whose interval is wider than
          # the band (Strsm/8 on EPYC 9R45), tested NOISE not drift (#116, the interval-not-point fix).
          read -r mgf _mci mlo mhi _ _ <<<"$(bench_stat "$rname" "$BENCHCSV" GFLOP/s)" || :
          rlo=""; rhi=""
          [[ -n "$REFCSV" ]] && { read -r _ _ rlo rhi _ _ <<<"$(bench_stat "$rname" "$REFCSV" GFLOP/s)" || :; }
          if [[ -z "$mgf" ]]; then
            RBADN="$RBADN ${rben}/threads=${rthr}(published, but this gate measured no such row)"
          elif ! rmiss="$(awk -v a="$rgf" -v b="$mgf" -v t="$README_TOL" -v rlo="$rlo" -v rhi="$rhi" -v mlo="$mlo" -v mhi="$mhi" 'BEGIN{
                 # consistent: reference and run intervals overlap (rhi >= mlo && rlo <= mhi) AND the
                 # README figure sits in its reference CI, to half its last printed digit (#203): the
                 # overlap alone never read the README, so a +20% planted 9R45 Dgemm/8 passed here
                 ov = (mlo != "inf" && mhi != "inf" && rlo != "" && rhi != "" && rlo != "inf" && rhi != "inf" && rhi+0 >= mlo+0 && rlo+0 <= mhi+0)
                 h = index(a, ".") ? 0.5 * 10^-(length(a) - index(a, ".")) : 0.5
                 if (ov && a+0 >= rlo-h && a+0 <= rhi+h) exit 0
                 # disjoint, unbounded, no reference, or a README figure off its own: the README_TOL band binds
                 d=(a-b)/b; if (d<0) d=-d; if (d <= t) exit 0; print (ov ? "outside" : "disjoint"); exit 1 }')"; then
            if [[ "$rmiss" == outside ]]; then RBADN="$RBADN ${rben}/threads=${rthr}(README $rgf outside its own reference CI [$rlo, $rhi], run $mgf CI [$mlo, $mhi], and past ${README_TOL})"
            else RBADN="$RBADN ${rben}/threads=${rthr}(README $rgf ref CI [$rlo, $rhi] disjoint from run $mgf CI [$mlo, $mhi] and past ${README_TOL})"; fi
          fi
        done <<<"$RROWS"
        [[ -n "$REFCSV" ]] && rm -f "$REFCSV"
        # Arm B decides once per host, because the property is a property of the column. `<=`,
        # not `<`: readme-numbers.sh prints p1 ROUNDED and computes p8 from the UNROUNDED value,
        # so Intel's 192.6 / 1541.2 pair sits exactly ON the 8·hw(p1) endpoint — written `<`
        # this arm would refuse a correct row in the first data it ever saw. PEAK1 is the
        # measured tie and require_bench guarantees it resolves; its band is README_PEAK_TOL.
        RDV=""
        [[ "$RMATCH" -gt 0 ]] && RDV="$(awk -v o="$RDEN1" -v m="$RDENT" -v t="$P5_THREADS" \
          -v p="$PEAK1" -v tol="$README_PEAK_TOL" -v pk="$GATE_PEAK" 'BEGIN{
          n=split(o,A," "); k=split(m,B," ")
          for(i=1;i<=n;i++) if(A[i]!=A[1]){printf "its 1-thread rows divide by %s and also by %s, so this host publishes more than one peak", A[1], A[i]; exit}
          for(i=1;i<=k;i++) if(B[i]!=B[1]){printf "its %d-thread rows divide by %s and also by %s, so this host publishes more than one peak", t, B[1], B[i]; exit}
          if(n==0||k==0){printf "%d row(s) at 1 thread and %d at %d, so there is no pair to check the peak-times-cores identity on", n, k, t; exit}
          a=A[1]; b=B[1]
          # In INTEGERS, and that is not fastidiousness. `e <= t*hw` in doubles refused the correct
          # Intel pair 192.6 / 1541.2: 8*192.6 lands at 1540.79999999999995, so the delta reads
          # 0.40000000000009 against a band of 0.40000000000000 — the row that motivated `<=`
          # failing under `<=`. Both figures are decimals the README printed, so scaling each to
          # units-in-its-last-place settles it exactly instead of picking an epsilon. Both are ROUNDED, so the
          # band is t half-ULPs of a PLUS one of b; without b, 58.53 / 468.3 and 61.14 / 489.2 failed (#209).
          da=index(a,"."); da=(da==0)?0:length(a)-da
          db=index(b,"."); db=(db==0)?0:length(b)-db
          D=(da>db)?da:db
          e=2*(int(b*10^D+0.5)-t*int(a*10^D+0.5)); if(e<0)e=-e; w=t*10^(D-da)+10^(D-db)
          if(!(e<=w)){printf "%s at 1 thread and %s at %d differ from that peak times %d by %.4g, past the %.4g its own printed resolution allows", a, b, t, t, e/(2*10^D), w/(2*10^D); exit}
          f=(a-p)/p; if(f<0)f=-f
          if(!(f<=tol)){printf "published peak %s is %.2f%% from the %s this run measured (%s), past the %g%% band", a, 100*f, pk, p, 100*tol; exit}
          printf "ok %s / %s", a, b }')"
        # Fail CLOSED on an absent verdict: RMATCH>0 means the awk above ran, so an empty RDV is a
        # broken arm, and reading empty as "nothing to report" would pass the column silently.
        [[ "$RMATCH" -eq 0 || "$RDV" == ok\ * ]] \
          || RBADN="$RBADN denominator-column(${RDV:-arm B reached its input and produced no verdict at all})"
        RDSKIPMSG=""
        [[ "$RDENSKIP" -gt 0 ]] && RDSKIPMSG=", with $RDENSKIP row(s) at neither 1 nor $P5_THREADS threads, for which this arm has no identity to check"
        if [[ "$RMATCH" -eq 0 && "$HOST_SPENT" -eq 0 ]]; then
          # THE SAME CLASS, ONE CRITERION OVER (#6). A README row is born from a judged
          # run, so a host whose first judged run is this one cannot have had a row to
          # publish, and convicting it for the absence measures its admission date. Its
          # rows are created by the regeneration that reduces every row to a median over
          # archived runs — which is the artifact-creating act here, and why this
          # branch proposes no candidate: there is no registry row to propose, only a
          # README the campaign rewrites wholesale.
          baseline "[$host] README.md publishes no row for '$hcpu', and $BASELINE_WITNESS records no judged run for this silicon in era $P5_ERA: a published row is born from a judged run, so its absence here is this host's admission date and not an unpublished number (#6). Its rows are created when the README is regenerated as medians over archived runs from this era"
          # No BASELINE row to propose -- the comment above says why -- but the WITNESS is still
          # owed, because it is a fact about the host and this era and not about a registry row
          # (#178). This arm set HOST_BASE=1 and proposed nothing, so a host whose only first
          # sight was the README criterion never spent its BASELINE anywhere.
          witness_once
        elif [[ "$RMATCH" -eq 0 ]]; then
          BASELINE_OWING="$BASELINE_OWING $host/README"
          fail "[$host] README.md publishes no row for '$hcpu', and $BASELINE_WITNESS records a judged run for this silicon in era $P5_ERA — so its numbers are unpublished rather than unborn, and BASELINE is spent (#6)"
        elif [[ -z "$RBADN" ]]; then
          pass "[$host] every README row for this CPU is consistent with this run — its reference CI overlaps this run's, or (where they miss) the rate is within ${README_TOL} of center (criterion 9, CI-overlap #163; $RMATCH row(s)), and their denominators reduce to the one peak this run measured — ${RDV#ok } GFLOP/s${RDSKIPMSG}"
        else
          fail "[$host] README rows disagree with this run:$RBADN"
        fi
      fi
    fi

    # ---- A HOST THAT RENDERED BASELINE MUST HAVE PROPOSED ITS WITNESS (#178, 2026-10-07)
    #
    # The structural guarantee, as a criterion rather than as a convention. Three arms in this
    # gate render a per-host BASELINE and each must route through witness_once; before the #178
    # ruling only ONE of them proposed the row, and the day its reachability changed the other
    # two renewed a first-sight exemption silently on every run. A fourth arm added later would
    # do the same, and no reader would see it, because BASELINE is green-compatible.
    #
    # So the invariant is checked where it can be OBSERVED rather than where it is written: at
    # the end of the host's block, against the candidates FILE. A grep over call sites would
    # have to be re-keyed every time the wording moves and could not see an arm that calls
    # witness_once after something already set HOST_BASE. This reads what was actually emitted.
    #
    # THE PREDICATE IS baseline_spent's, NOT A SECOND ONE. A first draft of this check wrote its
    # own awk, which was the same test on the same six-column schema -- and two spellings of one
    # predicate is the thing §5 rule 10 objects to, with the added cost that the copy would not
    # inherit the controls baseline-test.sh already drives over this function. What differs is
    # only the SUBJECT: baseline_spent is named for the TRACKED witness ("has this host's
    # BASELINE been spent"), and here it is pointed at the CANDIDATES file, asking "did this run
    # propose the row". Same question, different file, and said out loud because one name over
    # two mechanisms is how a reader ends up sure of the wrong one. No SINCE argument: the
    # question is whether a row exists at all, not whether one postdates a criterion.
    #
    # FAIL and not unmeasured: the reading is fine, and what is wrong is the instrument's own
    # bookkeeping -- the gate would be about to hand this host a BASELINE it never recorded
    # spending, which is a defect in the certificate and not a property of the silicon.
    if [[ "$HOST_BASE" -eq 1 && -n "$hcpu" ]]; then
      if ! baseline_spent "$WITNESS_CANDIDATES" "$hcpu" "$P5_ERA"; then
        fail "[$host] rendered BASELINE this run but proposed no witness row for ('$hcpu', $P5_ERA) in $WITNESS_CANDIDATES. A BASELINE that records no witness is a first-sight exemption this era can renew forever, which is the failure #178 was filed for — the host is not at fault and nothing about its reading is in doubt (#178)"
        HOST_MEASURED=0
      fi
    fi

    SCALE_HOSTS_MEASURED=$((SCALE_HOSTS_MEASURED + HOST_MEASURED))
    SCALE_NOISY_ROWS=$((SCALE_NOISY_ROWS + HOST_NOISY_ROWS))
    SCALE_HOSTS_BASE=$((SCALE_HOSTS_BASE + HOST_BASE))
    # The five aggregate buckets PARTITION the fleet: each host lands in exactly one, by the
    # strict precedence in scale_bucket, so the conservation residual below is never negative
    # and no host is graded twice (#90). This replaced independent per-flag increments, under
    # which a host noise-limited on scale AND BASELINE on README (vesta, the #119 exercise) was
    # counted in both NOISY and BASEONLY — the old BASEONLY clause guarded CLEARED==0 && MISSED==0
    # but not NOISY. scale_bucket is the one classifier; baseline-test.sh proves the sum.
    case "$(scale_bucket "$HOST_CLEARED" "$HOST_MISSED" "$HOST_NOTADM" "$HOST_NOISY" "$HOST_BASE")" in
      cleared)       SCALE_HOSTS_OK=$((SCALE_HOSTS_OK + 1)) ;;
      missed)        SCALE_HOSTS_MISSED=$((SCALE_HOSTS_MISSED + 1)) ;;
      unadmitted)    SCALE_HOSTS_NOTADM=$((SCALE_HOSTS_NOTADM + 1)) ;;
      noise-limited) SCALE_HOSTS_NOISY=$((SCALE_HOSTS_NOISY + 1)) ;;
      baseline-only) SCALE_HOSTS_BASEONLY=$((SCALE_HOSTS_BASEONLY + 1)) ;;
      nocover) ;; # counted as the conservation residual (SCALE_NOCOVER) below, never negative now
    esac
  done < <(hosts_lines)
  # ONE BAR IN ONE TALLY as of 2026-10-05, and the collapse is the fix rather than a tidy-up
  # (#177). It read as two halves because there were two criteria, and the comment that stood
  # here named the hazard exactly: HOST_CLEARED is lowered by a miss on ANY judged row, so a
  # sentence naming one class while the flag covered two credited less than it verified, which
  # is the same defect as crediting more (§5 rule 6). With Strsm in the judged class there is
  # one sentence and one flag, so the two can no longer disagree.
  #
  # BOTH branches are still rendered before landing and that check is still a session act, not
  # a standing one — there is no harness for this file (§5 rule 12: the gap is stated, not
  # implied), as with the six-shape render of the BASEONLY residual above. The empty branch is
  # the one this era's runs take, so it is the one a reader will actually see.
  if [[ -n "$CEIL_FRACTION" ]]; then
    BARS="(${CEIL_FRACTION}% of each host's own ${P5_THREADS}-thread ceiling for $P5_JUDGED on the hosts that derived that fraction, and a registered baseline less ${BASELINE_MARGIN} points elsewhere; #6, #177)"
  else
    BARS="($P5_JUDGED reported against each host's own ceiling with no fraction in force, era $P5_ERA being unTYPED; #6, #177)"
  fi
  # Hosts that left the loop with no verdict for a reason that is not admission: no
  # complete set of ratio inputs, no bounded interval, no declared parallelism model.
  # Named, because they are neither cleared nor slow.
  SCALE_NOCOVER=$((NHOSTS - SCALE_HOSTS_OK - SCALE_HOSTS_MISSED - SCALE_HOSTS_NOTADM - SCALE_HOSTS_NOISY - SCALE_HOSTS_BASEONLY))
  # A negative residual is arithmetic asserting a fleet shape that did not occur: reported,
  # never published as a quantity (#90).
  if [[ "$SCALE_NOCOVER" -lt 0 ]]; then
    fail "the scaling aggregate's buckets over-count this fleet: $NHOSTS host(s) but $SCALE_HOSTS_OK cleared + $SCALE_HOSTS_MISSED missed + $SCALE_HOSTS_NOTADM unadmitted + $SCALE_HOSTS_NOISY noise-limited + $SCALE_HOSTS_BASEONLY BASELINE-only, so a host was graded in two buckets and no aggregate over them is a fact (#6, #90)"
    SCALE_NOCOVER=0
  fi
  # The debt, printed where eyes are rather than left to be found by grep. Emitted in
  # both directions the class can point: a host that spent its BASELINE and owes a
  # landed row, and a host that rendered one this run and will owe it next time.
  if [[ -n "$BASELINE_OWING" ]]; then
    info "hosts owing registration:$BASELINE_OWING — candidate rows emitted at $BASELINE_CANDIDATES, and landing them is a reviewed commit act, never this gate's (#6)"
  fi
  if [[ "$SCALE_HOSTS_BASE" -gt 0 ]]; then
    # What spends BASELINE is a LANDED WITNESS ROW, not the existence of this run's archive.
    # The earlier wording said the archive — true on the operator's machine and false on
    # every other one, since build/ is gitignored (#114) — and it also over-promised: this
    # run cannot spend anything by itself, because the witness is landed by review. Stated
    # as the conditional it is, so a reader who lands nothing is not told the debt is closed.
    info "$SCALE_HOSTS_BASE of $NHOSTS host(s) rendered BASELINE this run in era $P5_ERA: green-compatible, and spent ONLY once the witness rows at $WITNESS_CANDIDATES are landed in $BASELINE_WITNESS by a reviewed commit. Until then the same absence re-renders BASELINE rather than becoming an unmet registration, and this line is the record of it (#6, #114)"
    # The line above names only the witness, and followed literally it manufactures reds: a
    # landed witness with no landed baseline IS the unmet-registration branch, and the baseline
    # half cannot land off one run (§5 rule 16). Said out loud, 2026-08-29.
    info "  landing is BOTH-OR-NEITHER: a witness row landed without its baseline row spends BASELINE and renders the unmet-registration FAIL instead. A single run cannot supply the baseline half (§5 rule 16, the emitted row says so in its own estimator column), so a fleet with one archived run in this era lands NEITHER and re-renders BASELINE next time"
  fi
  # Absence semantics decided once in `fleet_coverage`, not a third time here: the
  # divergent-copies defect at the verdict layer is what #90's sharing ruling was about, and
  # an inline chain here was the last candidate for it. NINDET is a literal 0 as a fact, not
  # a placeholder — gate-p3's indeterminate state is a split between two CANDIDATE
  # DENOMINATORS; each class here has exactly one — the measured 8-thread ceiling for the judged
  # classes, its own single-thread rate for Strsm. A host with no bounded ratio is no-coverage above.
  #
  # THE DENOMINATOR DROPS THE BASELINE-ONLY HOSTS, and that is a changed denominator on a
  # published aggregate, so it is stated rather than left to be diffed (#6, 2026-08-21).
  # Only BASELINE-ONLY: a host judged on any class stays inside the denominator it was
  # judged against, or the aggregate excuses a miss it printed one line above.
  # `pass` requires nclear == the denominator, so leaving such a host in NHOSTS would
  # resolve every such fleet to `partial` and block green — which contradicts the ruling
  # that the class is green-compatible, and would do it silently, by arithmetic, one
  # function away from the branch that renders the verdict. The excluded count is named in
  # every branch below for the same reason. If EVERY host renders BASELINE the denominator
  # is 0 and fleet_coverage returns `unmeasured`: a fleet on which no host has a bar has
  # measured nothing judged, which is the fail-closed reading and the correct one.
  SCALE_NJUDGE=$((NHOSTS - SCALE_HOSTS_BASEONLY))
  # ONE CLAUSE, EMPTY WHEN THE CLASS DID NOT FIRE, on BARS's precedent above. Written
  # inline in each branch first, and rendering the six fleet shapes is what rejected
  # that: today's healthy green carried "0 of 3 rendered BASELINE and are outside this
  # denominator" on the headline PASS, which is noise on the common path and, worse,
  # invites a reader to think the class fired on a fleet where it did not.
  # TWO clauses, because BASELINE is per criterion: one sentence for both would assert the
  # exclusion of a host the aggregate just judged.
  BASE_NOTE=""
  [[ "$SCALE_HOSTS_BASEONLY" -gt 0 ]] && BASE_NOTE=" — and a further $SCALE_HOSTS_BASEONLY of $NHOSTS configured host(s) sit outside that denominator entirely: each rendered BASELINE on some criterion and neither cleared nor missed (#6)"
  [[ $((SCALE_HOSTS_BASE - SCALE_HOSTS_BASEONLY)) -gt 0 ]] && BASE_NOTE="$BASE_NOTE — and $((SCALE_HOSTS_BASE - SCALE_HOSTS_BASEONLY)) host(s) rendered BASELINE on one criterion while being judged on another, so they remain inside it and their per-host lines above say which was which (#6)"
  # On BASE_NOTE's precedent and for its reason: empty when the class did not fire. Appended to
  # EVERY branch including pass — a pass over hosts three of whose twelve rows were out-resolved
  # is a pass over nine rows, and crediting more than it verified is §5 rule 6's defect.
  NOISY_NOTE=""
  [[ "$SCALE_NOISY_ROWS" -gt 0 ]] && NOISY_NOTE=" — and $SCALE_NOISY_ROWS row(s) across the fleet rendered REPORTED, their intervals wider than the margin their own bar is set by, so they are outside every count in this sentence (docs/rulings.md rule 19)"
  # THE ALL-BASELINE FLEET IS ITS OWN SENTENCE, not fleet_coverage's `unmeasured`. Both
  # resolve to no verdict, but for different reasons, and rendering the case is what
  # caught it: with every host new, the shared wording said "no host produced a judgeable
  # set of scaling ratios … 0 produced no complete set of ratios", of which the first
  # clause is false about the mechanism and the second contradicts it. Every host produced
  # a complete, bounded, admitted set of ratios; not one of them had a bar (§5 rule 6).
  if [[ "$SCALE_NJUDGE" -le 0 && "$SCALE_HOSTS_BASE" -gt 0 ]]; then
    unmeasured "all $SCALE_HOSTS_BASE configured host(s) rendered BASELINE, so the headline criterion has no host it may judge: every one of them produced a complete set of ratios and not one has a bar whose reference artifact predates its admission (#6). Unmeasured, and not a clean sweep"
  else
  case "$(fleet_coverage "$SCALE_NJUDGE" "$SCALE_HOSTS_MEASURED" "$SCALE_HOSTS_OK" "$SCALE_HOSTS_MISSED" 0)" in
  unmeasured)
    unmeasured "no host produced a judgeable set of scaling ratios, so the headline criterion is unmeasured rather than missed ($SCALE_HOSTS_NOTADM of $NHOSTS not admitted to the evidentiary class, so no ratio from them is judgeable however high it reads; $SCALE_HOSTS_NOISY had every row out-resolved by its own interval; $SCALE_NOCOVER produced no complete set of ratios)$BASE_NOTE$NOISY_NOTE" ;;
  pass)
    pass "every gate host a bar governs cleared its class's bar $BARS ($SCALE_HOSTS_OK/$SCALE_NJUDGE)$BASE_NOTE$NOISY_NOTE" ;;
  fail)
    fail "$SCALE_HOSTS_OK of $SCALE_NJUDGE governed gate hosts cleared their class's bar $BARS and $SCALE_HOSTS_MISSED measured below one ($SCALE_HOSTS_NOTADM not admitted to the evidentiary class, $SCALE_HOSTS_NOISY noise-limited on every row, $SCALE_NOCOVER produced no ratio); the criterion is per host and per class — the per-host lines above say which comparison missed$BASE_NOTE$NOISY_NOTE" ;;
  *)
    unmeasured "$((SCALE_HOSTS_NOTADM + SCALE_HOSTS_NOISY + SCALE_NOCOVER)) of $SCALE_NJUDGE governed gate hosts could not be judged this run ($SCALE_HOSTS_NOTADM not admitted to the evidentiary class, so no scaling ratio from them is judgeable; $SCALE_HOSTS_NOISY had every row out-resolved by its own interval; $SCALE_NOCOVER produced no complete set of ratios at all); the other $SCALE_HOSTS_OK cleared their class's bar $BARS, and no host measured below one — the per-host PASSes above stand as measured$BASE_NOTE$NOISY_NOTE" ;;
  esac
  fi
fi

# --------------------------------------- the documentation the phase promises
echo
echo "-- doc.go, and no rate outside the block this gate re-measures (criterion 9) --"
if [[ -r doc.go ]]; then
  if [[ -n "$(GOEXPERIMENT=simd go doc . 2>/dev/null | sed -n '2,$p' | tr -d '[:space:]')" ]]; then
    pass "doc.go carries a package comment that \`go doc\` renders"
  else
    fail "doc.go exists but \`go doc .\` renders no package documentation"
  fi
else
  fail "doc.go is missing (DESIGN.md §4/P5)"
fi
if [[ -r README.md ]]; then
  # The block's existence is checked HERE as well as inside the host loop, and it is
  # checked before the stray-rate scan, because a README with no rates in it at all
  # would otherwise pass the scan for the wrong reason: "no number outside the block"
  # is only a property worth reporting once there is a block. A vacuous pass is the
  # failure mode this project has spent five phases closing (§5 rule 6), and it does
  # not get to reappear in the last gate. It is also the only place the block's
  # absence is reported at all when the host loop never reached its own check.
  if ! grep -qF "$README_BEGIN" README.md || ! grep -qF "$README_END" README.md; then
    unmeasured "README.md has no \`keel-numbers\` block ($README_BEGIN ... $README_END), so there is nothing for this gate to re-measure and the criterion is unmeasured rather than met"
  fi
  STRAY="$(awk '
    /<!-- keel-numbers(-f64)?: begin -->/ { inb = 1 }  # either element block (#203)
    /<!-- keel-numbers(-f64)?: end -->/ { inb = 0; next }
    !inb && /GFLOP\/s/ { print FNR ": " $0 }' README.md)"
  if ! grep -q 'GFLOP/s' README.md; then
    # No verdict, deliberately: a check with nothing to check has no colour, and
    # printing a green here would be this gate reporting a property the README does
    # not yet have the content to have.
    info "README.md publishes no rate anywhere, so the stray-number scan has nothing to scan; the missing-block failure above is the one that binds"
  elif [[ -z "$STRAY" ]]; then
    pass "every GFLOP/s figure in README.md sits inside a block gate-p5 re-measures (keel-numbers, or keel-numbers-f64 at KEEL_ELEM=f64)"
  else
    fail "README.md states a rate outside the re-measured block, which makes it a claim rather than a measurement (§7 rule 7):"
    sed 's/^/        /' <<<"$STRAY" | head -10
  fi
fi

# ------------------------------------------- P4's gate, carried forward whole
echo
echo "-- carried from P4 (criterion 10): every absolute bar this ratio stands on --"
info "\">= ${SCALE_FLOOR_RETIRED}x single-thread\" was a ratio whose denominator this phase is chartered"
info "to change: stage 1 makes the serial path faster, which made that bar harder, and a"
info "parallel nest that SLOWED the serial path made it easier. This gate's own carried text"
info "predicted that hazard before it decided any verdict, and #6's ruling of 2026-08-20"
info "removed it — the denominator is now a measured hardware ceiling, which stage 1 cannot"
info "move in either direction. The absolute bars are still carried by running the gates that"
info "own them: gate-p4 runs gate-p3, which carries P2's kernel audit — three phases of"
info "thresholds, not one of them restated here."
if [[ "$TREE_CLEAN" -eq 0 ]]; then
  unmeasured "the delegated P4 gate did not run: this gate refused a dirty tree above, and a gate that could not run is unmeasured rather than green"
else
  mkdir -p "$(dirname "$P4LOG")"
  P4RC=0
  bash scripts/gate-p4.sh >"$P4LOG" 2>&1 || P4RC=$?
  info "full output: $P4LOG ($(grep -c '' "$P4LOG" || true) lines) — paste it verbatim into the umbrella issue beside this gate's own; it names gate-p3's log in turn"
  # Count the delegated gate's own verdict lines, not every line containing the
  # word: a bare `grep -c FAIL` also matches gate-p3's summary line *inside*
  # gate-p4's log ("47 PASS / 0 FAIL"), which made a green gate report 1 FAIL.
  #
  # UNMEASURED is counted as its own column, not folded into either. gate-p4's
  # criterion 7 is three-state since #67, and a tally that printed only PASS and
  # FAIL would show a straddled interval as neither — the same disappearing act
  # this comment's own bug did, one column over.
  P4_STRIP=$(sed $'s/\033\\[[0-9;]*m//g' "$P4LOG")
  P4V="$(grep -E '^gate-p4: (GREEN|RED)' "$P4LOG" | tail -1 || true)"
  info "$(printf '%s\n' "$P4_STRIP" | grep -c '^  PASS  ' || true) PASS / $(printf '%s\n' "$P4_STRIP" | grep -c '^  FAIL  ' || true) FAIL / $(printf '%s\n' "$P4_STRIP" | grep -c '^  UNMEASURED  ' || true) UNMEASURED / $(printf '%s\n' "$P4_STRIP" | grep -c '^  BASELINE  ' || true) BASELINE / $(printf '%s\n' "$P4_STRIP" | grep -c '^  REPORTED  ' || true) REPORTED, verdict: ${P4V:-none printed}"
  # Three-way on the delegate (#76), the identical shape to gate-p4's reading of
  # gate-p3 — and this is the deeper of the two chains, so a death inside gate-p3
  # arrives here twice removed: gate-p4 now reports it as UNMEASURED, and this gate
  # must not convert that into a RED of its own on the way past. Exit 0 with a GREEN
  # line, exit 1 with a RED line; anything else is a delegate that did not reach a
  # verdict, and DESIGN.md §5.6 forbids inventing one for it.
  if [[ "$P4RC" -eq 0 && "$P4V" == *GREEN* ]]; then
    pass "gate-p4 is green on this commit ($(git rev-parse --short HEAD)), so every rate this gate divided by is still a measured one"
  elif [[ "$P4RC" -eq 1 && "$P4V" == *RED* ]]; then
    fail "gate-p4 is RED on this commit (exit $P4RC), so nothing above that divides by a measured rate means what it says"
    printf '%s\n' "$P4_STRIP" | grep -E '^  (FAIL|UNMEASURED)  ' | sed 's/^/        /' | head -20
    info "  DESIGN.md §4's one-re-run allowance for a failing throughput sentinel applies inside the delegated gates exactly as it does when they are run directly: one immediate re-run, both outputs archived, never for a correctness criterion"
  else
    unmeasured "gate-p4 reached no verdict on this commit (exit $P4RC, verdict line: ${P4V:-none printed}), so the absolute bars this gate's ratio stands on are unverified rather than red"
    printf '%s\n' "$P4_STRIP" | tail -20 | sed 's/^/        /'
    info "  the delegated log is $P4LOG in full, and it names gate-p3's in turn; an exit that is neither 0 nor 1 is the delegate dying, which is a defect to find rather than a threshold to re-run"
  fi
fi

assumed_ledger

# ------------------------------------------------------------------ verdict
gate_verdict gate-p5
