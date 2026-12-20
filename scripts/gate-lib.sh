#!/usr/bin/env bash
# Copyright 2026 The keel Authors
# SPDX-License-Identifier: Apache-2.0
#
# gate-lib.sh — helpers that were byte-identical in two or more gates. Sourced
# after remote.sh and bench.sh, which it depends on: require_bench calls
# bench_expect and unmeasured, so sourcing this first gives a function that fails
# only when a criterion tries to use it.
#
# Third instalment of an established lift: remote.sh:128-143 records pass/fail/
# info/unmeasured coming out of six gates, and 708ddbb did the governor check.
# Every body here was compared byte-for-byte across its copies before moving, and
# all seven were identical. What was NOT identical is the comments — and they
# diverged only in bookkeeping about the duplication itself ("Same helper, same
# wording and the same reason as gate-p3.sh", then "as gate-p3.sh and gate-p4.sh").
# That tax was quadratic in the number of copies, and being duplication-aware was
# the only work those lines did, so the lift deletes them rather than merging them.
# Each helper below keeps the fullest of its copies' comments, which is the one
# that stated the reason instead of naming the neighbours.
#
# WHAT DOES NOT BELONG HERE: the carried-from-P2 threshold constants
# (PEAK_FLOOR, ROOF_FLOOR, SWEEP_BEST_IPF, ...). gate-p3.sh:346-350 says why in
# terms — they are "duplicated rather than factored into a shared file on purpose",
# because two independent statements of a threshold are what make a divergence
# visible. This file existing is not an argument for moving them into it. What does
# belong here is the *reconciliation* of one against a live derivation
# (reconcile_sweep_best_ipf, below): a check is not a threshold, and both gates run
# the identical one.
#
# Nor do helpers that merely look alike. check_flops_decl was drafted for this file
# and refused: gate-p4's and gate-p5's flop-declaration checks differ in three of four
# messages and fork on control flow, so a shared body needed a mode flag. Ruled
# 2026-08-18 — when the lifted function must be told which caller it is, nothing was
# lifted. The law is one semantic, one definition; it never licensed lookalikes.

# require_bench LABEL LOG CSV UNIT NAME... — declare what a criterion is about to
# read, and give absence exactly one verdict.
#
# Returns 0 when every declared benchmark produced its full complement of rows, so
# the caller reads only measurements it has already confirmed exist. Otherwise it
# emits a single "unmeasured" failure naming the run as the suspect, and the caller
# must skip the criterion rather than interpret the gap. See bench_expect in
# scripts/bench.sh for why empty is not a readable value, and DESIGN.md §5 rule 6
# for why an unmeasured criterion may not resolve as either colour.
require_bench() {
  local label miss
  label="$1"; shift
  miss="$(bench_expect "$@")" && { ceiling_race "$label" "$1"; return 0; }
  unmeasured "$label $miss — a criterion cannot be resolved in either direction until every benchmark it reads has its rows, so this is neither a pass nor a miss"
  return 1
}

# ceiling_race LABEL LOG: the loop that won LOG's arm64 ceiling race, with both rates (#210).
# Silent where no race ran: amd64, no ceiling row, or an archived log from before the race.
ceiling_race() {
  local r; r="$(grep -h '^keel-ceiling-race ' "$2" 2>/dev/null)" || return 0
  info "$1: ceiling loop raced in this process (#210): ${r//$'\n'/; }"
}

# audit_ipf FUNC FILE -> that function's audited instructions per FMA.
#
# Computed from the audit's own integer counts, not from its rounded "(N.NN per
# arith)" display, because this number is a gate input. "arith" appears twice on
# the line ("16 arith" and "per arith):"); only the first is a bare token.
audit_ipf() {
  awk -v fn=".$1: steady-state loop" '
    index($0, fn) {
      for (i = 2; i <= NF; i++) {
        if ($i == "insns") ins = $(i-1)
        if ($i == "arith") ar  = $(i-1)
      }
      if (ins != "" && ar != "" && ar + 0 > 0) { printf "%.6f", ins / ar; exit }
    }' "$2"
}

# anchor_mix ROW PEAKROW CSV AUDIT FUNC — the roofline's anti-sandbag pin as one ceiling mix,
# "anchor|f:I:f_lo:f_hi", or nothing if either half is missing (the caller fails closed).
#
# Ruled 2026-10-28 on #199 (DESIGN.md P2): the canonical peak is NOT a ceiling mix. Since the
# family-max denominator, it is the family's fastest loop, which is by construction the one
# least limited by the front end, so it cannot witness an issue ceiling. On skx it read 1.19
# while every other loop converged near 2.0. Its old role, pinning the ceiling from beneath so
# a sandbagged alternate shape breaks convergence instead of lowering the roofline, passes to
# the family's highest-IPF member (`shared`, the pre-family peak loop: register-only, audited,
# and no kernel author's to tune) at its MEASURED fraction of the canonical peak. In corrected
# units that is the same pin the old peak gave: 0.889 x 2.25 = 2.0 on skx, against 2.25 / 1.125.
anchor_mix() {
  local row="$1" peakrow="$2" csv="$3" audit="$4" fn="$5" f flo fhi ii
  f="$(bench_ratio "$row" "$peakrow" "$csv" GFLOP/s)"
  flo="$(bench_ratio_lo "$row" "$peakrow" "$csv" GFLOP/s)"
  fhi="$(bench_ratio_hi "$row" "$peakrow" "$csv" GFLOP/s)"
  ii="$(audit_ipf "$fn" "$audit")"
  [[ -n "$f" && -n "$flo" && -n "$fhi" && -n "$ii" ]] || return 0
  printf 'anchor|%s:%s:%s:%s' "$f" "$ii" "$flo" "$fhi"
}

# kern_key — the provenance marker naming the dispatched microkernel at this element:
# bench-kern at float32, bench-kern64 at KEEL_ELEM=f64 (#193). Its -class and -audit
# siblings are this plus the suffix.
kern_key() {
  if [[ "${KEEL_ELEM:-f32}" == f64 ]]; then printf 'bench-kern64'; else printf 'bench-kern'; fi
}

# reg_file NAME — the registry file a gate at this element reads: NAME.tsv at
# float32, NAME-f64.tsv at KEEL_ELEM=f64. float64's registry state lives in files of
# its own, so no float32 era, baseline or witness can be read or spent by a float64
# run (Scott, 2026-10-29, #193).
reg_file() {
  if [[ "${KEEL_ELEM:-f32}" == f64 ]]; then printf '%s-f64.tsv' "$1"; else printf '%s.tsv' "$1"; fi
}

# audit_ipf_tile TILE FILE — audit_ipf for a tile named by its MRxNR, empty TILE
# meaning "no tile declared", which is not an error.
# At KEEL_ELEM=f64 the functions are the float64 kernels, KernelD<tile> (#193).
audit_ipf_tile() {
  [[ -n "$1" ]] || return 0
  local d=""
  [[ "${KEEL_ELEM:-f32}" == f64 ]] && d=D
  case "$1" in
    *-pb) audit_ipf "Kernel${d}PB${1%-pb}" "$2" ;; # a pre-broadcast tile's function (#198)
    *) audit_ipf "Kernel$d$1" "$2" ;;
  esac
}

# peak_ipf_criterion CEILINGS FILE — peak_ipf_verdicts rendered as gate verdicts.
#
# One emitter for both gates, because two copies of a verdict loop is how two
# aggregates came to disagree about absence before. The pure function above is
# what baseline-test.sh fixtures; this is the thin shell around it.
peak_ipf_criterion() {
  echo
  echo "-- peak kernels: insns/FMA at or under its recorded ceiling (#145) --"
  # ${1-} and not "$1", deliberately. This is called from carry_p2_properties,
  # which gate-p3 AND gate-p4 both run, and on 2026-10-04 gate-p4 reached it
  # without declaring PEAK_IPF_CEILINGS: under `set -u` the expansion KILLED the
  # gate, which exited 1 with 53 PASS / 0 FAIL and printed no verdict line at all
  # -- on a judged run with two instances billing. gate-p5 then correctly reported
  # the carried bars UNMEASURED, so no verdict was forged, but a criterion that
  # takes the whole gate down when its own input is absent is the wrong failure
  # mode: §5 rule 6 gives an absent measurement exactly one verdict, `unmeasured`,
  # and that verdict has to be reachable. Declared-but-empty and never-declared
  # are reported as one state here on purpose -- both mean this criterion has no
  # ceilings to judge against, and neither is the host's fault.
  if [[ -z "${1-}" ]]; then
    unmeasured "no insns/FMA ceilings were declared for this ISA, so the denominator's instruction count went unchecked (#145). The caller must set PEAK_IPF_CEILINGS"
    return 0
  fi
  info "the denominator's OWN instruction count. Inflating it lowers measured peak and so RAISES every percent-of-peak figure; the chain-independence and no-memory checks cannot see that"
  local v name got max
  while read -r v name got max; do
    case "$v" in
      pass) pass "$name audits $got insns/FMA, at or under its recorded ceiling $max" ;;
      fail) fail "$name audits $got insns/FMA, ABOVE its recorded ceiling $max: a fatter denominator loop silently raises every percent-of-peak figure (#145)" ;;
      *)    unmeasured "$name reported no insns/arith in the audit, so the denominator's instruction count went unchecked (#145)" ;;
    esac
  done < <(peak_ipf_verdicts "$1" "$2")
}

# peak_ipf_verdicts CEILINGS FILE — #145's criterion, on the instruction count of
# the kernels that ARE the percent-of-peak denominator.
#
# WHY A CRITERION EXISTS HERE AT ALL. internal/vec/peak_test.go already defends
# that every accumulator chain survives compilation (the T8 guard) and that the
# flop accounting matches the shape, and `-mode nomemory` defends that the loop
# is register-only. Nothing defended the instruction COUNT -- and because these
# kernels are a denominator, inflating their loop body fails nothing: it lowers
# measured peak GFLOP/s and therefore silently RAISES every percent-of-peak
# figure computed against it. That is T8's failure mode with the sign flipped.
# Not hypothetical: an unconditional 231-operand-form rewrite took avx512Peak
# from 27 insns / 0 copies to 53 / 26, 2.25 -> 4.42 per FMA, with both existing
# tests correctly green, because the arithmetic and the chain count were
# untouched (#145).
#
# A ONE-SIDED CEILING, not the equality check gate-p3 applies to the shipped
# tiles, and the deviation from #145's wording is deliberate. The dangerous
# direction is one-sided: a fatter loop inflates every percentage, while a
# leaner one lowers measured peak's reciprocal and makes every bar STRICTER. The
# other direction is also already covered twice over -- a collapsed kernel is
# what the chain-independence test and BenchmarkPeak's own witness check exist
# to catch -- so pinning equality here would buy nothing and would red a gate
# for an improvement.
#
# Empty from audit_ipf means the audit reported no insns-per-arith for that
# function, which is `unmeasured` and never a pass: the caller's unmeasured()
# sets FAIL, so an unreadable count blocks green exactly as a breach does
# (DESIGN.md §5 rule 6). That state was reachable on arm64 until #173 -- the
# audit's arith rule was vector-only, so every scalar function read 0 arith.
#
# Prints one line per entry: "<verdict> <name> <audited|-> <ceiling>".
peak_ipf_verdicts() {
  local spec name max got
  for spec in $1; do
    name="${spec%%:*}"
    max="${spec##*:}"
    got="$(audit_ipf "$name" "$2")"
    if [[ -z "$got" ]]; then
      echo "unmeasured $name - $max"
    elif awk -v g="$got" -v m="$max" 'BEGIN { exit !(g > m) }'; then
      echo "fail $name $got $max"
    else
      echo "pass $name $got $max"
    fi
  done
}

# field KEY LINE — the value of a `key=value` token in a marker line.
field() {
  awk -v k="$1" '{
    for (i = 1; i <= NF; i++) {
      n = index($i, "=")
      if (n && substr($i, 1, n - 1) == k) { print substr($i, n + 1); exit }
    }
  }' <<<"$2"
}

# marker NAME FILE — the last `keel-NAME:` value in FILE.
marker() { sed -n "s/.*keel-$1: *//p" "$2" | tail -1; }

# marker_all NAME FILE — every `keel-NAME:` value, one per line. The markers this
# reads are emitted once per size in gate-p3, and once per routine or once per
# (routine, size) in gate-p4 — three vocabularies over one shape, which is why the
# comment describes the shape and each caller declares its own vocabulary.
marker_all() { sed -n "s/.*keel-$1: *//p" "$2"; }

# set_has SET VALUE — is VALUE one of SET's comma-separated members.
set_has() { [[ ",$1," == *",$2,"* ]]; }

# gate_provenance — the one line that says what was measured (#68). Called by every gate
# right after its banner.
#
# A gate log is a measurement record, and until now none of them recorded the revision it
# measured: the rev survived only in whatever the operator typed into `scripts/detach.sh run
# <name>`, and the two oldest gate-p4 logs predate even that convention. It has already cost
# analysis — reconstructing #67 had to drop a comparison because two standalone logs could not
# say what they ran, and dating them by mtime put them on either side of a commit that moved
# janus's 1-thread Sgemm by 1.92%. The gate already reads back governor, corename and boost
# state on the principle that a measurement's conditions are part of the measurement
# (DESIGN.md §5.5); the revision is the same kind of fact and was the one left assumed.
#
# `info`, never a verdict: this must not move any gate's tally. The tree state is recorded
# beside the rev because a dirty tree means the rev names something other than what ran — the
# delegated chain already refuses that case, and a log that says `clean` is what makes the
# refusal checkable after the fact rather than trusted. The toolchain is here because it is
# the other input no host line reports, and #118 asks whether a compiler change opens a
# measurement era: a log that cannot say which compiler built it cannot answer that.
gate_provenance() {
  local rev state
  rev="$(git rev-parse HEAD 2>/dev/null || echo unknown)"
  if [[ -z "$(git status --porcelain 2>/dev/null)" ]]; then state=clean; else state=DIRTY; fi
  info "rev $rev tree=$state toolchain=$(go version 2>/dev/null | awk '{print $3}' || echo unknown) goexperiment=${GOEXPERIMENT:-none}"
}

# test_verdict NAME LOG RC PHRASE — the pass/fail/paste-the-tail triple that every
# gate wraps around a `go test` run. Eight copies, in all six gates, byte-identical
# but for the phrase: gate-p5 says "every test passes" where p3/p4 say "all tests
# pass", and p0/p1/p2 each name the package they ran. So PHRASE is a parameter and
# not a decision — normalising it would have edited three gates' output text, which
# is the one thing a de-duplication may not do.
test_verdict() {
  local name="$1" log="$2" ok="$3" phrase="$4"
  if [[ "$ok" -eq 0 ]]; then
    pass "[$name] $phrase"
  else
    fail "[$name] $phrase"
    sed 's/^/        /' "$log" | tail -40
  fi
}

# gate_tmpdir — the scratch paths every gate builds into, plus the trap that removes
# them. Sets LOG, BINDIR, BIN, BENCHBIN, BENCHLOG and BENCHCSV in the caller, which is
# the point: five gates declared the same six and then each added its own tail
# (AUDITKERN, SWEEPLOG, ALTCSV, KERNBIN, ...). The shared prefix lifts; the tail stays.
#
# THE SIGNAL TRAPS EXIT RATHER THAN CLEAN, which neither prior copy did, and each
# prior copy was wrong in its own direction. Measured, bash 3.2.57 and 5.3.15 alike:
#   SIGTERM, `EXIT` alone         -> cleaned, rc=143. The EXIT trap DOES run on an
#                                    untrapped fatal signal, so p1..p4 never leaked
#                                    and gate-p5's comment claiming otherwise was false.
#   SIGTERM, `EXIT INT TERM`      -> cleaned, then RESUMED. gate-p5 has been carrying
#                                    on past a TERM with its scratch dir deleted.
#   SIGINT to the process group   -> `EXIT` alone RESUMES at rc=0: a real Ctrl-C killed
#     (i.e. an actual Ctrl-C)        the `sleep`/`go test` child and the gate kept going.
# Exiting from the handler runs the EXIT trap, which removes the directory once: rc=143
# on TERM and rc=130 on a group SIGINT, neither RESUMED.
gate_tmpdir() {
  LOG="$(mktemp)"
  BINDIR="$(mktemp -d)"
  BIN="$BINDIR/keel.test"
  BENCHBIN="$BINDIR/bench.test"
  BENCHLOG="$BINDIR/bench.log"
  BENCHCSV="$BINDIR/bench.csv"
  trap 'rm -rf "$LOG" "$BINDIR"' EXIT
  trap 'exit 130' INT
  trap 'exit 143' TERM
}

# assert_kern_audit_drift LOG AUDITFILE HOST EXTRA — the insns/FMA internal/kern
# records for each shipped shape, against what the audit counts in the object code
# emitted. Checked from a marker a host produced, not from source: the point is what
# the shipped library believes. gate-p3 criterion 5b part 1 and gate-p4 criterion 4,
# whose executable lines were byte-identical; only the fail message's trailing clause
# differed, so EXTRA is a parameter for the reason test_verdict's PHRASE is.
#
# SETS DRIFT_CHECKED IN THE CALLER, hence absent from the local list. Both gates read
# it after their host loop to tell "no drift" from "no host reported the marker", and
# printing the second when every host did print it is #32/#33's misattribution.
assert_kern_audit_drift() {
  local log="$1" auditfile="$2" host="$3" extra="$4" kaudit bad="" pair rtile rval raud
  kaudit="$(marker "$(kern_key)-audit" "$log")"
  [[ -z "$DRIFT_CHECKED" && -n "$kaudit" ]] || return 0
  DRIFT_CHECKED="$host"
  for pair in $kaudit; do
    rtile="${pair%%/*}"; rval="${pair#*=}"
    raud="$(audit_ipf_tile "$rtile" "$auditfile")"
    if [[ -z "$raud" ]]; then
      bad="$bad ${rtile}(recorded $rval, not audited by this gate)"
    elif ! awk -v a="$rval" -v b="$raud" 'BEGIN{exit !(a - b < 0.001 && b - a < 0.001)}'; then
      bad="$bad ${rtile}(recorded $rval, audited $(printf '%.3f' "$raud"))"
    fi
  done
  if [[ -z "$bad" ]]; then
    pass "every shipped shape's recorded insns/FMA matches the audited object code ($kaudit)"
  else
    fail "the shape ranking reads stale instruction counts:$bad — internal/kern's registry has drifted from the K-loop it describes$extra"
  fi
}

# marker_row NAME FILE KEY VALUE — the first keel-NAME line carrying the token
# `KEY=VALUE`, or nothing. `marker`'s last-wins reading is wrong wherever a marker
# is emitted more than once per file, which is every P4 and P5 marker and gate-p3's
# per-size verification line; each caller names the key that distinguishes its own
# rows. Five copies of this awk existed, three of them as helpers and two inlined —
# including one inlined in gate-p4 three hundred lines below gate-p4's own helper,
# which is how a divergence starts.
marker_row() {
  marker_all "$1" "$2" | awk -v want="$3=$4" '{
    if (!hit) for (i = 1; i <= NF; i++) if ($i == want) { print; hit = 1; break }
  }'
}

# flops_expect ROUTINE LINE — a gate's own count of ROUTINE's USEFUL flops at the
# dimensions the marker declares, recomputed rather than trusted:
#
#   Sgemm: 2*m*n*k        one multiply and one add per (i, j, p).
#   Ssyrk: k*n*(n+1)      the same, over one triangle including its diagonal —
#                         about half of Sgemm at the same n, so a wrong count moves
#                         gate-p4's ratio by 2x and its bar would be cleared by a
#                         routine that did not clear it.
#   Ssymm: 2*m*n*k        A is symmetric and k x k, but every entry of C still gets
#                         a full k-deep dot product: symm's saving is memory, never
#                         arithmetic, so its count is GEMM's.
#   Strsm: n*m*(m+1)      one multiply-add per (row, column) pair of one triangle
#                         including the diagonal, per right-hand side.
#
# USEFUL, not executed: a masked diagonal tile is computed whole and half of it
# discarded. Counting what the routine delivers rather than what it performed is
# what makes the ratios mean something — the discarded half is precisely the cost
# they exist to expose, and counting it as work would hide it.
#
# SHARING THIS DOES NOT WEAKEN CRITERION 7, which is the question a reader of
# gate-p3.sh:346-350 should ask here. That criterion is a gate checking the *Go
# harness*'s declared flops and formula against an independent recomputation; the
# independence that matters is gate-against-harness, and two gates agreeing on the
# recomputation costs it nothing. A shared *threshold* would be different, which is
# why the thresholds stay where they are. gate-p4 used to carry the Sgemm/Ssyrk
# arms only, and calls this for those two routines alone, so the extra arms are
# unreachable from there rather than newly permissive.
flops_expect() {
  local m n k
  m="$(field m "$2")"; n="$(field n "$2")"; k="$(field k "$2")"
  case "$1" in
    [SD]gemm|[SD]symm) awk -v m="$m" -v n="$n" -v k="$k" 'BEGIN { if (m == "" || n == "" || k == "") exit; printf "%.0f", 2 * m * n * k }' ;;
    [SD]syrk)       awk -v n="$n" -v k="$k" 'BEGIN { if (n == "" || k == "") exit; printf "%.0f", k * n * (n + 1) }' ;;
    [SD]trsm)       awk -v m="$m" -v n="$n" 'BEGIN { if (m == "" || n == "") exit; printf "%.0f", n * m * (m + 1) }' ;;
  esac
}

# flops_formula ROUTINE — the formula string the harness must say it applied. The
# arithmetic is checked by flops_expect; this checks the STATEMENT, so a harness
# that changed its reasoning and happened to land on the same number at one shape
# still has to say what it now believes.
flops_formula() {
  case "$1" in
    [SD]gemm|[SD]symm) printf '2*m*n*k' ;; # the D routines do the same arithmetic (#193)
    [SD]syrk)       printf 'k*n*(n+1)' ;;
    [SD]trsm)       printf 'n*m*(m+1)' ;;
  esac
}

# ---------------------------------------------------------------------------
# The BASELINE-REGISTERED class (#6, ruled 2026-08-21). scripts/host-baselines.tsv
# carries the whole of the design and is the authority; these are its readers, here
# rather than in gate-p5.sh only because a decision no harness can drive is a
# decision nothing checks, and scripts/baseline-test.sh drives every branch of these.

# era_current LEDGER ARCH — print ARCH's current era id, or nothing at all.
#
# An era is scoped (DESIGN.md §5 rule 17, amended 2026-10-28, #200): column 6 names `all`,
# `amd64` or `arm64`, and a row without it is `all`. ARCH's era is the last row in ITS
# scope, so an arm64 instrument change opens an era for arm64 hosts only. Every edge fails
# closed. A scope value this reader does not recognise is in scope for EVERY arch AND
# resolves nothing: skipping it would judge new readings against the era before it, and
# honouring it would open an era fleet-wide by typo, so every gate fails loudly on "no era"
# until it is fixed. An empty ARCH resolves nothing once any row is scoped, so a caller
# that forgets the argument cannot fall through to another architecture's era.
#
# The current era is the LAST data row, and it is validated rather than searched for:
# a ledger whose final row is malformed, unnamed, or cites no amendment yields NOTHING,
# and the caller must treat that as unmeasured. Skipping a bad row to reach an older
# valid one would be the opposite of failing closed — it would silently judge new-era
# readings against old-era baselines, which is the exact misattribution eras exist to
# prevent. The amendment column is what an era is made of (measurement-eras.tsv states
# the two conditions), so an era with no cited amendment is not an era: that is the
# loophole guard, and it lives here because a guard only in prose is a wish.
era_current() {
  local tsv="$1" arch="${2:-}"
  [[ -r "$tsv" ]] || return 0
  awk -F'\t' -v a="$arch" '
    /^#/ || /^[[:space:]]*$/ || $1 == "era" { next }
    {
      s = (NF >= 6 && $6 != "") ? $6 : "all"
      if (s != "all") scoped = 1
      known = (s == "all" || s == "amd64" || s == "arm64")
      if (a != "" && known && s != "all" && s != a) next
    }
    { last = $0; n = NF; lastknown = known }
    END {
      if (last == "" || (a == "" && scoped) || !lastknown) exit 0
      split(last, f, "\t")
      # No `f[1] != ""` conjunct: an unnamed era would print an empty line, which every
      # caller already reads as "no era" — the guard was unkillable by mutation because it
      # changed nothing observable. Deleted rather than explained; the fixture asserting an
      # unnamed era resolves nothing still stands, on the outcome instead of the branch.
      if (n >= 5 && f[3] != "" && f[3] != "—") print f[1]
    }' "$tsv"
}

# era_provisional LEDGER ERA — 0 while the era's both-arms transition archive is absent.
# Provisional is a DISCLOSURE, not a permission: it widens nothing about what BASELINE
# covers, because what bounds BASELINE is the witness index. It exists so a run under a
# freshly opened era says so in its own log rather than reading as a settled state.
era_provisional() {
  local tsv="$1" era="$2"
  [[ -r "$tsv" && -n "$era" ]] || return 1
  awk -F'\t' -v e="$era" '
    /^#/ || $1 == "era" { next }
    NF >= 5 && $1 == e { if ($4 == "" || $4 == "—") prov = 1; exit }
    END { exit !prov }' "$tsv"
}

# baseline_lookup TSV CPU CRIT ERA — the registry row for one host × criterion × era,
# or nothing. Absent file and absent row are deliberately the SAME answer: "this host is
# not registered" is what the caller needs, and a missing registry is a repository with no
# registered hosts. A row from ANOTHER era does not match, and that is the point rather
# than an inconvenience — it is what makes an instrument change render BASELINE fleet-wide
# instead of booking the methodology delta against every host as drift. What separates
# newness from an unmet obligation is baseline_spent, below, and keeping the two apart is
# the point: a lookup that also guessed at newness would decide the verdict in the accessor.
baseline_lookup() {
  local tsv="$1" cpu="$2" crit="$3" era="$4"
  [[ -r "$tsv" && -n "$era" ]] || return 0
  awk -F'\t' -v c="$cpu" -v k="$crit" -v e="$era" '
    /^#/ || $1 == "cpu_model" { next }
    NF >= 8 && $1 == c && $2 == k && $3 == e { print; exit }' "$tsv"
}

# baseline_spent INDEX CPU ERA — 0 if this CPU model has already been judged in this era,
# which is what forbids a second BASELINE. The witness is scripts/judged-runs.tsv: TRACKED
# state, keyed (cpu_model, era), read by anyone with the repo.
#
# THE PREDECESSOR WAS A GLOB OVER build/, and it was right only on the machine that had
# been running the gate (#114). build/ is gitignored, so on a fresh clone, on CI, or on a
# second operator's machine every host was `new` forever and BASELINE renewed on every
# run — a per-machine witness defeats single-shot exactly as thoroughly as the permanent
# exemption the class was built to kill, and more quietly. The self-citation guard the
# glob needed (excluding this run's own archives by exact rev, so the run writing the
# evidence could not cite itself) is gone with it: a witness row is landed by a reviewed
# commit, so a run cannot mint its own precedent mid-flight. judged-runs.tsv states what
# the trade costs — reviewed-and-visible in place of automatic-and-invisible.
#
# THE OPTIONAL FOURTH ARGUMENT IS A CRITERION'S BIRTHDAY (#169, 2026-10-01). Without it this
# function answers "was this silicon judged in this era", which is the right question for a host
# and the WRONG one for a criterion that did not exist yet. Measured, not reasoned: adding any
# new registry-governed criterion to an existing era resolved `owing` -> FAIL on every
# already-registered host, because the key is (cpu_model, era) and nothing in it is per-criterion.
#
#   baseline_state ... "rate/Sdot/n=65536" pinned8 ""   -> owing   on Neoverse-V2 and keel-skx
#   baseline_state ... "peak/8x8/neon/kc=128" pinned8 "" -> owing  (a #167 shape change)
#
# `owing` means "this host was judged and should have registered a row". A host cannot have
# registered a row for a criterion that did not exist when it was judged, so convicting it
# measures the CRITERION's age, not the host's performance -- §5 rule 17's own argument, with the
# order of the two artifacts reversed. SINCE is the date the criterion was introduced; a witness
# row older than that does not spend the new criterion's BASELINE.
#
# FAIL-CLOSED on a date it cannot read: only a well-formed as_of that is strictly older than
# SINCE is skipped. A malformed or absent date still spends, because the loose direction here
# would be a permanent exemption from registration -- the one thing single-shot BASELINE exists
# to prevent -- and `new` is green-compatible while `owing` is a FAIL.
baseline_spent() {
  local tsv="$1" cpu="$2" era="$3" since="${4:-}"
  [[ -r "$tsv" && -n "$cpu" && -n "$era" ]] || return 1
  awk -F'\t' -v c="$cpu" -v e="$era" -v s="$since" '
    /^#/ || $1 == "cpu_model" { next }
    NF >= 6 && $1 == c && $2 == e {
      # ISO-8601 dates compare chronologically as strings, which is why the format is asserted
      # rather than parsed. Both operands are non-numeric to awk, so this is a string compare.
      if (s != "" && $4 ~ /^[0-9]{4}-[0-9]{2}-[0-9]{2}$/ && $4 < s) next
      found = 1; exit
    }
    END { exit !found }' "$tsv"
}

# baseline_state REGISTRY WITNESS CPU CRIT ERA DERIVED_FROM — which bar governs one host x
# one criterion, as ONE WORD (#119, extending §5 rule 17 to the ratio criteria).
#
# TWO CRITERIA CONSUME THIS, and that is why it is a function rather than a second copy.
# Until #119 only the share-of-ceiling criterion had per-host admission; the scaling-ratio
# bar judged every host that reported, including hosts absent from its derivation set by
# chronology rather than by any property of their code — which is rule 17's entire subject,
# unenforced one criterion over.
#
# NO CALLER FLAG, deliberately. The derivation list is an ARGUMENT because the two criteria
# genuinely have different ones — the share bar was derived on two CPU models and the ratio
# bar on three, skx being in the second and not the first — and a differing list is data, not
# a mode. What a state MEANS stays at the call site: the units, the margin, the wording and
# which counters drop are per criterion, and a classifier told which criterion it serves
# would be two functions wearing one name.
#
# States, fail-closed one first:
#   nokey       no CPU model, so no bar can be keyed to this host and none may be applied
#   conflict    the derivation list AND the registry both claim it: two artifacts disagree
#   fleet       in the derivation list, so the bar's artifact does not predate this admission
#   registered  a row for this era governs; the caller re-reads it with baseline_lookup
#   owing       no row, but the witness says this silicon was judged in this era already
#   new         no row and no witness: genuine newness, BASELINE's only legitimate state
#   new         no row and no witness that could have carried one for THIS criterion
#
# The optional SEVENTH argument is the criterion's introduction date, passed straight to
# baseline_spent; see its header for why a criterion needs one (#169). Omitted, behaviour is
# byte-identical to before, which is what keeps the two older criteria unchanged.
baseline_state() {
  local reg="$1" wit="$2" cpu="$3" crit="$4" era="$5" derived="$6" since="${7:-}" d dv=0 row
  [[ -n "$cpu" ]] || { printf 'nokey\n'; return 0; }
  # Substring, and in this direction: a probe string that gains a suffix must not silently
  # move a host out of the derivation set and into registry governance, changing its bar.
  while IFS= read -r d; do
    [[ -n "$d" && "$cpu" == *"$d"* ]] && dv=1
  done < <(printf '%s\n' "${derived//|/$'\n'}")
  row="$(baseline_lookup "$reg" "$cpu" "$crit" "$era")"
  if [[ "$dv" -eq 1 ]]; then
    if [[ -n "$row" ]]; then printf 'conflict\n'; else printf 'fleet\n'; fi
  elif [[ -n "$row" ]]; then printf 'registered\n'
  elif baseline_spent "$wit" "$cpu" "$era" "$since"; then printf 'owing\n'
  else printf 'new\n'
  fi
}

# scale_bucket CLEARED MISSED NOTADM NOISY BASE -> exactly one bucket word, by strict
# precedence: missed > unadmitted > noise-limited > cleared > baseline-only > nocover.
#
# The scaling aggregate's five buckets (cleared/missed/unadmitted/noise-limited/baseline-only)
# must PARTITION the fleet, so their sum reconciles to the host count and the conservation
# residual is never negative -- the oldest gate law, buckets partition or the tally lies (#90).
# Independent per-flag increments do NOT partition: a host noise-limited on the scaling
# criterion AND BASELINE on another (vesta, the #119 live exercise) sets HOST_NOISY and
# HOST_BASE both, and the old BASEONLY clause -- guarded only on CLEARED==0 && MISSED==0 --
# counted it in two buckets. This is the single classifier: scalar 0/1 flags in, one word out,
# precedence ordered by what most limits the host's headline verdict. baseline-test.sh drives
# every flag combination and proves the fleet sum.
# peak_bucket STATE READING BASELINE MARGIN -> exactly one bucket word, for gate-p3's arm64
# percent-of-peak criterion (#167). On scale_bucket's precedent below and for its reason: the
# decision was inline in gate-p3, where the only way to exercise it is to run a gate against an
# arm64 corpus, so gate-p5's "readers pass their controls" count had to EXCLUDE it by name
# (#169's sibling gap). A pure function is a thing baseline-test.sh can drive, and gate-p5
# already runs baseline-test.sh -- which is the difference between a control and an unread one:
# scripts/exercise-baseline.sh is run by no gate and by no CI job.
#
#   holds        a registered baseline, and the reading clears it net of margin
#   below        a registered baseline, and the reading does not
#   first-sight  no row and no witness that predates this criterion -> BASELINE, green-compatible
#   owed         no row, but a witness postdating the criterion -> an unmet registration
#   conflict     the derivation set and the registry both claim the host
#   unresolved   any input the caller could not read, and any state this does not know
#
# THE BAR IS COMPUTED UNROUNDED HERE, which is a fix and not a move. gate-p3 rendered it with
# `printf "%.1f"` and then fed that STRING to the comparison, so a baseline of 55.25 against a
# 2.6 margin compared the reading to 52.7 rather than 52.65 -- a bar 0.05 points stricter than
# the registry says, because the rendering became the operand (#143). The caller still renders
# the bar for its message; it no longer judges with the rendering.
#
# FAIL-CLOSED on an unreadable number: an empty or non-numeric baseline, margin or reading is
# `unresolved`, never `holds`. awk would coerce "" to 0 and silently clear every reading.
peak_bucket() {
  local state="$1" reading="$2" base="$3" margin="$4"
  case "$state" in
    registered)
      local n='^-?[0-9]+([.][0-9]+)?$'
      [[ "$reading" =~ $n && "$base" =~ $n && "$margin" =~ $n ]] || { printf 'unresolved\n'; return 0; }
      if awk -v r="$reading" -v b="$base" -v m="$margin" 'BEGIN{exit !(r+0 >= (b+0)-(m+0))}'; then
        printf 'holds\n'
      else
        printf 'below\n'
      fi ;;
    new)      printf 'first-sight\n' ;;
    owing)    printf 'owed\n' ;;
    conflict) printf 'conflict\n' ;;
    *)        printf 'unresolved\n' ;;
  esac
}

# l1_bucket HI LO BASE TOL — the L1 regression decision (#179/#180, ruled 2026-10-21).
# BASE is a registered net-of-CI LOWER bound and LO is this run's, so the comparison is between
# like statistics, exactly as the rows were admitted (two draws are the same claim when their
# lower bounds are within TOL, #178). `regressed` needs BOTH halves of criterion 9's rule,
# one-sided: the intervals are disjoint (HI < BASE) AND the lower bound falls more than TOL below.
# `drift` is disjoint but inside the same-claim band, and it is printed, never absorbed silently.
# Unresolvable input is `unresolved`, never a pass. Accepts e-notation (Isamax is in B/s).
l1_bucket() {
  local hi="$1" lo="$2" base="$3" tol="$4"
  local n='^[0-9]+([.][0-9]+)?([eE][+-]?[0-9]+)?$'
  [[ "$hi" =~ $n && "$lo" =~ $n && "$base" =~ $n && "$tol" =~ $n ]] || { printf 'unresolved\n'; return 0; }
  awk -v h="$hi" -v l="$lo" -v b="$base" -v t="$tol" 'BEGIN{
    if (h+0 >= b+0) { print "held"; exit }
    if (l+0 < (b+0) * (1 - t)) print "regressed"; else print "drift" }'
}

scale_bucket() {
  local cleared="$1" missed="$2" notadm="$3" noisy="$4" base="$5"
  if   [[ "$missed"  -eq 1 ]]; then printf 'missed\n'
  elif [[ "$notadm"  -eq 1 ]]; then printf 'unadmitted\n'
  elif [[ "$noisy"   -eq 1 ]]; then printf 'noise-limited\n'
  elif [[ "$cleared" -eq 1 ]]; then printf 'cleared\n'
  elif [[ "$base"    -eq 1 ]]; then printf 'baseline-only\n'
  else printf 'nocover\n'
  fi
}

# baseline_candidate FILE FIELDS... — append one fully formed candidate row, tab-joined.
# The gate calls this and nothing else: it never opens the registry or the witness index
# for writing, because an instrument that mints the reference it will judge against has
# certified itself. Emitting a complete row (not a diff, not a reminder) is what makes the
# reviewed commit act a review rather than a re-derivation. Variadic because a BASELINE
# rendering proposes TWO rows into two files — the baseline and the witness that spends it
# — and they have different widths; one of them landing without the other is the state
# judged-runs.tsv describes, not a state this function may paper over.
baseline_candidate() {
  local file="$1"; shift
  mkdir -p "$(dirname "$file")" || return 1
  [[ -s "$file" ]] || printf '# candidate rows proposed by gate-p5; landing them is a reviewed commit act (#6)\n' >"$file"
  local IFS=$'\t'
  printf '%s\n' "$*" >>"$file"
}

# reconcile_sweep_best_ipf VALUE LOG [ARCH] — check a stated SWEEP_BEST_IPF against a
# live derivation rather than trusting it (#107, ruled 2026-08-18). ARCH is optional
# and defaults to amd64 (no -arch flag, byte-identical to the pre-ARCH callers); pass
# arm64 to reconcile the NEON frontier (#156), which shapegen derives via its arm64
# emitter and arm64 spill classification.
#
# The constant states "the best insns/FMA any emittable, zero-spill shape reaches",
# and tools/shapegen re-derives exactly that from a 140-shape audit in ~7s. It was
# wrong for the whole life of the threshold: 4.438 was attributed to a Permute shape
# needing 16 index vectors against the 15 SIMD values go1.26.x allocates (T10), so it
# named a kernel that cannot exist — and nothing could have caught that while the
# figure was only ever read. A number that can be re-derived and is not is a summary
# cache with its invalidation protocol sitting unused one directory over.
#
# This is the mint check, not the drift check. Both gates still state the constant
# independently (see each one's carried-from-P2 block) and both call this, so a
# divergence between the two copies stays visible where it was and neither copy is
# trusted on its own.
reconcile_sweep_best_ipf() {
  # arch defaults to amd64; -arch amd64 is the tool's own default, so it is byte-identical
  # to the pre-ARCH invocation and avoids an empty-array expansion under set -u (bash 3.2).
  local stated="$1" log="$2" arch="${3:-amd64}" elem="${4:-f32}" got n shape
  if ! GOEXPERIMENT=simd go run ./tools/shapegen -frontier -arch "$arch" -elem "$elem" >"$log" 2>&1; then
    sed 's/^/        /' "$log" | tail -10
    fail "shapegen -frontier stated no frontier, so SWEEP_BEST_IPF=$stated is unreconciled (#107)"
    return
  fi
  read -r got n shape <"$log"
  if [[ -z "$got" || -z "$shape" ]] || ! awk -v a="$got" 'BEGIN { exit !(a > 0) }'; then
    sed 's/^/        /' "$log" | tail -5
    fail "shapegen -frontier printed no usable figure ($(wc -l <"$log" | tr -d ' ') lines), so SWEEP_BEST_IPF=$stated is unreconciled (#107)"
  elif ! awk -v a="$got" -v b="$stated" 'BEGIN { exit !(sprintf("%.3f", a) == sprintf("%.3f", b)) }'; then
    fail "SWEEP_BEST_IPF=$stated but shapegen -frontier derives $got ($shape, best of $n emittable zero-spill shapes): criterion 5b would judge the shipped shape against a figure no shape reaches (#107)"
  else
    pass "SWEEP_BEST_IPF=$stated reconciles against shapegen -frontier: $got from $shape, best of $n emittable zero-spill shapes"
  fi
}

# carry_p2_properties PHASE LOOP-DESC — P2's three compile-time properties, re-audited against
# the object code a later phase's kernels actually compile to: no accumulator spill, no call and
# no surviving bounds check in the steady-state K-loop, plus the register-only peak mix that
# makes the percent-of-peak denominator a ceiling.
#
# Lifted from gate-p3 and gate-p4 (#131), which carried it verbatim apart from the phase name
# and the loop's description — two arguments, not a mode flag, so this never asks which caller
# it is. gate-p2's ancestor copy is deliberately NOT folded in: its wording and its ordering
# both differ, and a divergent copy is a finding to settle on its own rather than a caller to
# convert (uniformity is not correctness — the divergent one can be the right one).
carry_p2_properties() {
  echo
  echo "-- carried from P2 (criterion 4): the K-loop after $2 --"
  info "compile-time property, audited against the linux/${KEEL_GOARCH:-amd64} object code the hosts run"
  if GOEXPERIMENT=simd go run ./internal/spill/cmd/spill-audit \
       -goarch "${KEEL_GOARCH:-amd64}" -pkg "$KERN_PKG" -func "$KERN_FUNCS" -mode spill -ssa "$SSADIR" >"$AUDITKERN" 2>&1; then
    sed 's/^/        /' "$AUDITKERN"
    pass "0 accumulator spills in the steady-state K-loop (P2 property held)"
    pass "0 calls in the steady-state K-loop (P2 property held)"
    pass "0 surviving bounds checks in the steady-state K-loop (P2 property held)"
  else
    sed 's/^/        /' "$AUDITKERN"
    fail "$1 broke a P2 kernel property; the audit above says which"
  fi
  if go run ./internal/spill/cmd/spill-audit \
       -goarch "${KEEL_GOARCH:-amd64}" -pkg ./internal/vec -func "$PEAK_FUNCS" -mode nomemory >"$AUDITPEAK" 2>&1; then
    pass "every peak kernel's steady-state loop is still register-only (the denominator is still a ceiling)"
  else
    sed 's/^/        /' "$AUDITPEAK"
    fail "a peak kernel's loop touches memory; the percent-of-peak denominator is not a ceiling"
  fi
  peak_ipf_criterion "$PEAK_IPF_CEILINGS" "$AUDITPEAK"
  # Every package a derived routine can live in, so a bounds check introduced by an index
  # expression shows up as provenance even where it is outside the K-loop the criterion covers.
  BCE_PKGS="$KERN_PKG ./internal/kern ./internal/pack ./internal/block"
  [[ "${KEEL_ELEM:-f32}" == f64 ]] && BCE_PKGS="$KERN_PKG ./internal/kern ./internal/pack64 ./internal/block64"
  # shellcheck disable=SC2086 # BCE_PKGS is a deliberate list of package patterns, not one word
  if GOEXPERIMENT=simd GOOS=linux GOARCH="${KEEL_GOARCH:-amd64}" \
       go build -gcflags='-d=ssa/check_bce' $BCE_PKGS 2>"$LOG"; then
    BCE_N="$(grep -c 'Found Is\(Slice\)\?InBounds' "$LOG" || true)"
    info "check_bce: ${BCE_N:-0} bounds check(s) across vec+kern+pack+block, all outside the K-loop (provenance; the criterion is the loop-body audit above)"
    pass "check_bce output recorded as provenance"
  else
    sed 's/^/        /' "$LOG" | tail -20
    fail "build with -d=ssa/check_bce failed"
  fi
}
