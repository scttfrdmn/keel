#!/usr/bin/env bash
# Copyright 2026 Scott Friedman
# SPDX-License-Identifier: Apache-2.0
#
# readme-numbers.sh -- regenerate README.md's keel-numbers block, and the caption region
# under it (the run's provenance, plus which ratios sit below the gate's floors), from a
# gate-p5 log. scripts/docs-gen.sh extracts both regions onto doc-site/numbers.md.
#
# THE LAW THIS ENFORCES IS docs-gen.sh'S OWN LAW, MOVED ONE FILE UPSTREAM.
# docs-gen.sh already refuses to let doc-site/numbers.md be a hand-copy of README's
# keel-numbers block. Until this script existed the block was itself hand-assembled
# from a gate log, so that law stopped one file short of the numbers and the last
# hand-maintained duplicate in the chain was the published one.
#
# What that cost, measured 2026-08-19 (ruling on #6, gate-p5 at 7ee750d): the block's
# own ratios put FIVE rows on THREE hosts below the gate's scaling floors, while the
# caption three lines below it said the floor "was missed ... on the two hosts that
# keep the most of their single-thread peak". Prose that decayed while the numbers it
# summarised sat in the same file. The caption is therefore generated here too, from
# the same parse, so it cannot describe a table it disagrees with.
#
# THE BLOCK IS A PUBLISHED, CITABLE ARTIFACT, so this generator is in-tree rather
# than a scratch derivation: a script that produces published numbers from outside
# version control is provenance living in a gitignore -- unreviewable, unreproducible
# by anyone else, and the hand-assembly hole with one extra step. Same reasoning as
# tools/shapegen, whose emitted kernels are checked against the shipped ones in-tree.
#
# It NEVER measures. It reads a log a gate produced and rewrites two marked regions
# of README.md in place, so README stays the single source docs-gen.sh extracts from
# and this adds no second home for a rate.
#
# Usage:
#   scripts/readme-numbers.sh build/gate-p5-<rev>.log      rewrite README.md in place
#   scripts/readme-numbers.sh build/gate-p5-<rev>.log -n   print the block, touch nothing
set -euo pipefail

# KEEL_ELEM=f64 (#203) writes the float64 block: its own markers, routines, row families and -f64
# registries, so a float64 row can neither be looked up as a float32 one nor pool float32 archives.
S=""; [[ "${KEEL_ELEM:-f32}" == f64 ]] && S=-f64
NUM_BEGIN="<!-- keel-numbers$S: begin -->"
NUM_END="<!-- keel-numbers$S: end -->"
CAP_BEGIN="<!-- keel-caption$S: begin -->"
CAP_END="<!-- keel-caption$S: end -->"

# Kept in step with gate-p5.sh by the check at the bottom of this script, not by
# being remembered: a floor that drifts from the gate's would publish a disclosure
# about a bar nothing enforces.
#
# CEIL_FRACTION replaced SCALE_FLOOR on 2026-08-20 (#6): the judged class is compared to
# each host's own measured 8-thread ceiling. Ratified 2026-08-21 at 58.5, re-typed to 57.8
# that day when a repair restored the ceiling's interval to the site computing its input (#6
# Q2), then emptied the same day when the `pinned8` era boundary retired it. The empty-bar
# branch below is live, not dead code — it has served two deferred bars and will serve a third.
#
# 51.0 was TYPED 2026-08-22 from rows measured under the mask's confined first form, and
# SUSPENDED the same day when the spread amendment changed the instrument its denominator was
# measured with; 44.2 replaced it from the founding campaign's take four, recomputed under #116.
#
# ONE BAR SINCE 2026-10-05 (ruled on #177; DESIGN.md §4/P5 is the authority). STRSM_FLOOR is
# RETIRED, not deferred -- the T8/T1 ratio was the quantity #6 retired for the whole judged
# class in 2026-08-20, kept in service for one routine, and it reddened #136's microkernel
# promotion for improving its own 1-thread denominator. Strsm is judged as a SHARE with the
# other three, so this script publishes one bar and not two.
#
# 44.2 went with it and 42.8 REPLACES IT, typed 2026-10-06 from era ceil8's founding run: the
# lowest of eight admissible rows (keel-gvt4 Strsm, 45.4% net of both intervals) less the 2.6
# points of margin, which is how 44.2, 51.0 and 57.8 were each set. gate-p5.sh prints the whole
# derivation, the refused stricter alternative and the confirmation run's pre-registered
# sensitivities, and is the authority; restated here only because the check below reads that
# line back verbatim, so this is a second edit and not a second decision.
#
# THE BAR IS NOW arm64-ONLY, which this caption must not blur. Its derivation set is the two
# Graviton models (#155 ruling 2: a bar travels with its derivation set, never across ISAs), so
# every amd64 host is registry-governed and renders BASELINE once in era ceil8. A caption over
# an amd64 log that says "the judged routines must reach 42.8%" would be naming a bar that does
# not govern a single row in it -- the per-host branches below are what keep that honest, and a
# future amd64 README block is published from its own hosts' registered rows.
#
# The empty-bar branches below stay live, not dead code: they have served every deferral since
# #37 and they will serve the next era boundary. SCALE_FLOOR_RETIRED stays because the caption
# NAMES it as retired; the readback reads it for that reason and would catch it being revived
# as a live comparison.
CEIL_FRACTION=42.8
SCALE_FLOOR_RETIRED=6.0
ROUTINES='Sgemm Ssyrk Ssymm Strsm' FAM='Scale Peak Ceiling/compute'
CF_LINE="CEIL_FRACTION=$CEIL_FRACTION"
# Era f64init types no fraction, and gate-p5 resolves an era its case does not name to an empty bar.
[[ -n "$S" ]] && { CEIL_FRACTION=""; CF_LINE='  *) CEIL_FRACTION="" CEIL_DERIVED_FROM="" ;;'; ROUTINES='Dgemm Dsyrk Dsymm Dtrsm' FAM='Level3F64 FMARoof64 WideRoof64'; }

die() { echo "readme-numbers: $*" >&2; exit 1; }

# MORE THAN ONE LOG IS THE NORMAL CASE (#6): the published rows are rule-16 medians over an
# era's archives, so the estimator needs the whole era at once. One log still works and is
# still N=1 -- stated as N=1, because the point of naming the estimator per row is that a
# reader can tell one draw from a median without counting this script's arguments.
LOGS=(); DRY=""
for a in "$@"; do
  if [[ "$a" == "-n" ]]; then DRY="-n"; else LOGS+=("$a"); fi
done
(( ${#LOGS[@]} > 0 )) || die "usage: $0 <gate-p5 log> [<gate-p5 log> ...] [-n]"
for l in "${LOGS[@]}"; do [[ -r "$l" ]] || die "cannot read $l"; done

# The floors are read back out of the gate rather than trusted here. A published
# disclosure naming 6.0x while the gate enforces something else is exactly the
# caption-drift defect this script exists to end, one level up. The RETIRED constant
# is read back too, because the caption names it as retired: if it were deleted from
# the gate, or worse revived there as a live comparison, this disclosure would be
# describing the wrong one of two 6.0s.
for pair in "$CF_LINE" "SCALE_FLOOR_RETIRED=$SCALE_FLOOR_RETIRED"; do
  grep -qxF "$pair" scripts/gate-p5.sh \
    || die "'$pair' is not a line of scripts/gate-p5.sh; the disclosure would name a bar the gate does not enforce"
done

# ---- ONE POOLED ESTIMATOR PER CELL (#165, landed 2026-10-11; narrative in CHANGELOG.md)
#
# The rate, the peak it divides by and the ceiling row all come from a SINGLE benchstat estimator
# over the canonical sample archives, median AND CI, over the SAME corpus criterion 9 pools on its
# reference side (gate-p5.sh readme_ref_archives) -- so published and compared are one number.
# Both halves had to move together: on 4 of 40 rows the old median-of-per-run-medians fell outside
# the pooled bracket (9R14 Sgemm/1 published 107.2 against [106.9, 107.1]), so bolting a CI onto it
# would have printed a point outside its own interval.
#
# THE BOUND IS 1.144%, THE RENDERED ONE, not the estimator's 1.133% (skx Sgemm/8, 445.7 -> 440.65
# renders 440.6 at %.4g). Quantization adds at most half a last digit, but it adds it to the only
# bound a reader can check, so that is the claim. A cell the manifest does not cover ABORTS rather
# than falling back to the log-derived median, because a table mixing two estimators is the defect.
POOLED="$(mktemp)"
if ! bash scripts/readme-pooled.sh > "$POOLED" 2>/dev/null || [[ ! -s "$POOLED" ]]; then
  die "could not build the pooled estimator table from scripts/readme-archives$S.tsv; refusing to publish a log-derived table"
fi

BLOCK="$(awk -v routines="$ROUTINES" -v cf="$CEIL_FRACTION" -v fam="$FAM" -v elem="$S" \
         -v retired="$SCALE_FLOOR_RETIRED" -v pooled="$POOLED" -v reg="scripts/host-baselines$S.tsv" '
  function strip(s) { gsub(/\033\[[0-9;]*m/, "", s); return s }
  BEGIN { loadpooled(); split(fam, FAM, " ") }
  function bn(p) { sub(/^.*\//, "", p); return p }
  # The pooled estimator, loaded once, keyed (cpu, benchmark name as benchci prints it).
  function loadpooled(   L, F) {
    while ((getline L < pooled) > 0) {
      split(L, F, "\t")
      if (F[1] == "" || F[2] == "") continue
      PM[F[1], F[2]] = F[3]; PLO[F[1], F[2]] = F[4]; PHI[F[1], F[2]] = F[5]; PN[F[1], F[2]] = F[6]
    }
    close(pooled)
  }
  # pget: the pooled median for one row on one host, or abort. Fail-closed by construction --
  # there is no branch here that can return a log-derived number.
  function pget(h, nm) {
    if (!((h, nm) in PM)) {
      printf "readme-numbers: cpu_model [%s] has no pooled estimator for %s; scripts/readme-archives%s.tsv does not cover this cell\n", h, nm, elem > "/dev/stderr"
      exit 4
    }
    return PM[h, nm]
  }
  function pest(h, nm) {
    return sprintf("pooled benchstat over N=%d archives, CI [%s, %s]", PN[h, nm], PLO[h, nm], PHI[h, nm])
  }

  # Rule-16 median over the era'"'"'s archives, pooled over the FILE LIST rather than over a
  # draw counter: the array is keyed (..., FILENAME) throughout, so the pool is exactly the
  # set of logs that carried the key and a log missing a row contributes nothing instead of
  # shifting every later draw'"'"'s index. N is 2 at the founding, so an insertion sort is the
  # whole algorithm; the even case averages the two middles rather than silently picking one,
  # which is the difference between a median and a preference for whichever log was typed
  # first. Every published rate goes through here even at N=1 -- one code path, so there is
  # no "single log" special case to diverge from the pooled one. Sets MEDN so a caller can
  # state the estimator'"'"'s N beside the number instead of assuming it.
  function med(a, kp,   i, j, c, s, t) {
    c = 0
    for (i = 1; i <= nf; i++) if ((kp, flist[i]) in a) { s[++c] = a[kp, flist[i]] + 0 }
    MEDN = c
    if (c == 0) return ""
    for (i = 2; i <= c; i++) { t = s[i]; for (j = i - 1; j >= 1 && s[j] > t; j--) s[j + 1] = s[j]; s[j + 1] = t }
    return (c % 2) ? s[(c + 1) / 2] : (s[c / 2] + s[c / 2 + 1]) / 2
  }

  # A verdict line'"'"'s PREFIX and its PROSE can disagree about whether anything judged the
  # row, and the prefix is the one that lies. Take four (rev 6ba6566) prints
  #   PASS [keel-zen5] Sgemm reaches 48.0% ... -- measured and REPORTED, NO FRACTION IN FORCE (#6)
  # where PASS means only that nothing failed, and nothing failed because no bar existed:
  # 44.2% and 6.066x were derived FROM that run. So the prose outranks the prefix. Reading
  # the prefix alone republished those 9 rows as clearing bars that postdate them -- the
  # mirror of the case guarded below, which is bars empty here and shortfalls in the log.
  # One function for BOTH verdict shapes, because a fix to one of two classifiers is a fix
  # to half the logs. Positive control: the phrase appears 10x in take four and 0x in the
  # confirmation log, so this cannot move a judged run'"'"'s caption, and does not.
  function vclass(line, rest) {
    if (rest ~ /NO FRACTION IN FORCE|NO FLOOR IN FORCE/) return "REPORTED"
    # The second unjudged form the gate prints: rule 19 out-resolved the row before any bar was chosen.
    # Until #199 it fell to OTHER below, and OTHER was counted as clearing the bars.
    if (line ~ /^ *REPORTED/ && rest ~ /NOISE-LIMITED/) return "NOISY"
    if (line ~ /^ *BASELINE/) return "BASELINE"
    if (line ~ /^ *FAIL/)     return "FAIL"
    if (line ~ /^ *PASS/)     return "PASS"
    return "OTHER"
  }

  # Every line the gate emits per host is tagged [host.local]; the provenance line
  # is the one whose first field after the tag is the CPU model.
  # PER-FILE, not per-run: with two logs every array keyed only by (host, routine) has the
  # second file overwriting the first, so provenance would depend on argument order and the
  # rule-10 identity checks below would compare a value against one from another machine-day.
  FNR == 1 { if (!(FILENAME in fseen)) { fseen[FILENAME] = 1; flist[++nf] = FILENAME } }

  {
    line = strip($0)
    # Run-wide provenance, before the host-tag guard or the guard skips it. The sha comes off
    # the OWN sample path of the run: any path let the archive a baseline cites name f18f110 for 736f05c (#210).
    if (match(line, /samples archived: [^ ]*bench-gate-p5-[0-9a-f]{7,40}-/)) { frev[FILENAME] = substr(line, RSTART, RLENGTH); sub(/.*bench-gate-p5-/, "", frev[FILENAME]); sub(/-$/, "", frev[FILENAME]) }
    if (match(line, /^-- scaling at 8 cores on [0-9]+\^3/)) { nsz = substr(line, RSTART + 25, RLENGTH - 27) }
    if (era == "" && match(line, /in era [a-z0-9]+/)) { era = substr(line, RSTART + 7, RLENGTH - 7) }
    if (match(line, /\[[a-zA-Z0-9_.-]+\]/) == 0) next
    host = substr(line, RSTART + 1, RLENGTH - 2)
    rest = substr(line, RSTART + RLENGTH + 1)

    # provenance: MODEL | instance=... | virt=... | ... | governor=... | ...
    if (rest ~ /\| instance=/ && !(host in model)) {
      m = rest; sub(/ *\|.*$/, "", m)
      model[host] = m
      if (match(rest, /governor=[a-z_]+/)) { gov[substr(rest, RSTART + 9, RLENGTH - 9)]++ }
      if (!(host in seen)) { order[++nh] = host; seen[host] = 1 }
    }

    # rates: ROUTINE: 1 thread X GFLOP/s +/- p%, 8 threads Y GFLOP/s +/- q%
    if (match(rest, /^[A-Za-z]+: 1 thread /)) {
      r = rest; sub(/:.*$/, "", r)
      # CLEARED FIRST. t1/t8 were assigned only on a match and never reset, so a line whose
      # "8 threads" clause failed to parse published the 8-thread rate of the PREVIOUS routine
      # as this one -- a wrong number with no missing-data symptom anywhere. Reachable by any
      # future edit to the rate line the gate emits, which is exactly the change nothing here
      # would catch. Now a failed parse refuses the log instead of borrowing the rate above it.
      t1 = ""; t8 = ""
      if (match(rest, /1 thread [0-9.]+/))  { t1 = substr(rest, RSTART + 9, RLENGTH - 9) }
      if (match(rest, /8 threads [0-9.]+/)) { t8 = substr(rest, RSTART + 10, RLENGTH - 10) }
      if (t1 == "" || t8 == "")
        { printf "readme-numbers: [%s] %s rate line yielded no %s-thread rate in %s\n", host, r, (t1 == "" ? "1" : "8"), bn(FILENAME) > "/dev/stderr"; bad = 1 }
      one[host, r, FILENAME] = t1; eight[host, r, FILENAME] = t8
    }

    # The scaling verdict is EXTRACTED, never recomputed. The first draft of this
    # script re-derived it from the point-estimate ratio b/a and disagreed with the
    # gate on 2 of 12 rows, because the gate judges net of CI -- so the caption would
    # have named 3 shortfalls where the gate fails 5. Checking that the floor
    # CONSTANTS matched gate-p5.sh did not catch it: the constants agreed and the
    # PREDICATE did not. The instrument adjudicates (DESIGN.md §5 rule 11), and a
    # disclosure that re-implements the criterion it discloses is the drift this
    # script exists to end, one level in. Two shapes, because Strsm omits the
    # thread-count clause:
    #   [h] Sgemm scales only 5.802x at 8 threads, 5.744x net of CI (< 6.0x)
    #   [h] Strsm scales 7.010x, 6.940x net of CI (< 7.0x, ...)
    if (match(rest, /^[A-Za-z]+ scales /) && rest ~ /net of CI/) {
      r = rest; sub(/ scales .*$/, "", r)
      pt = rest; sub(/^.*scales (only )?/, "", pt); sub(/x.*$/, "", pt)
      # Anchored on "x net of CI", not on the last comma: the Strsm lines carry a
      # comma INSIDE their trailing parenthetical ("(< 7.0x, the regression bar
      # ratified for this class)"), so a greedy comma split reads that prose as
      # the ratio. The Sgemm/Ssymm lines have no such comma and parsed correctly,
      # which is why only the two Strsm rows -- the near-margin ones this caption
      # exists to name -- came out wrong.
      ci = ""
      if (match(rest, /[0-9.]+x net of CI/)) { ci = substr(rest, RSTART, RLENGTH); sub(/x net of CI$/, "", ci) }
      vc = vd[host, r, FILENAME] = vclass(line, rest)
      if (vc == "PASS" || vc == "FAIL") { hasjudged[FILENAME] = 1; judgedBy[host, FILENAME] = 1 }
      # Both ratios must parse as numbers. A ratio that came out as prose would be
      # published as prose, and the row it describes is the one a reader checks.
      if (pt !~ /^[0-9]+\.?[0-9]*$/ || ci !~ /^[0-9]+\.?[0-9]*$/)
        { printf "readme-numbers: [%s] %s verdict line did not yield two ratios (point=%s, net=%s)\n", host, r, pt, ci > "/dev/stderr"; bad = 1 }
      ptr[host, r, FILENAME] = pt; cir[host, r, FILENAME] = ci
    }

    # The JUDGED class changed shape with the criterion (#6, 2026-08-20): it no longer
    # "scales Nx" against a cross-host floor, it "reaches F% of" its own measured
    # ceiling, and the ratio rides along as reported context. The apostrophe in the
    # gate wording is deliberately not matched -- this awk program is inside a
    # single-quoted shell string, so the discriminator is the thread-count clause.
    #   [h] Sgemm reaches 65.9% of this ... measured 8-thread ceiling (852.1 GFLOP/s), scaling 5.792x / 5.744x net of CI -- ...
    #   [h] Sgemm reaches only 65.9% of this ... 8-thread ceiling (852.1 GFLOP/s) (< 90%), scaling ...
    if (match(rest, /^[A-Za-z]+ reaches /) && rest ~ /measured [0-9]+-thread ceiling/) {
      r = rest; sub(/ reaches .*$/, "", r)
      fr = ""; if (match(rest, /reaches (only )?[0-9.]+%/)) { fr = substr(rest, RSTART, RLENGTH); sub(/^reaches (only )?/, "", fr); sub(/%$/, "", fr) }
      ce = ""; if (match(rest, /ceiling \([0-9.]+ GFLOP\/s\)/))  { ce = substr(rest, RSTART, RLENGTH); sub(/^ceiling \(/, "", ce); sub(/ GFLOP\/s\)$/, "", ce) }
      pt = ""; if (match(rest, /scaling [0-9.]+x/))              { pt = substr(rest, RSTART + 8, RLENGTH - 9) }
      ci = ""; if (match(rest, /[0-9.]+x net of CI/))            { ci = substr(rest, RSTART, RLENGTH); sub(/x net of CI$/, "", ci) }
      # ANCHOR ON THE SLASH when the `net of CI` suffix is absent (#165 finding 1, fixed
      # 2026-10-10 on the run that it blocked). A NOISE-LIMITED REPORTED row prints
      # `scaling 6.967x / 6.077x —` and stops: rule 19 out-resolved it before bar selection, so
      # there is no bar to be "net of" and the suffix is correctly missing. The `net of CI`
      # pattern then yields nothing, `want` demands four numbers, and the generator refuses the
      # WHOLE log — so a single noise-limited row anywhere in a campaign made the shipping
      # baseline unregenerable. Both numbers are present in the slash form in every verdict
      # shape, which is why that is the anchor rather than a second special case.
      if (ci == "" && match(rest, /scaling [0-9.]+x \/ [0-9.]+x/)) {
        ci = substr(rest, RSTART, RLENGTH); sub(/^scaling [0-9.]+x \/ /, "", ci); sub(/x$/, "", ci)
      }
      vc = vd[host, r, FILENAME] = vclass(line, rest)
      if (vc == "PASS" || vc == "FAIL") { hasjudged[FILENAME] = 1; judgedBy[host, FILENAME] = 1 }
      # Each recorded pair names its own era, so a page spanning two architectures says both (#196).
      if ((vc == "BASELINE" && match(rest, /in era [a-z0-9]+/)) || match(rest, /NO FRACTION IN FORCE in era [a-z0-9]+/) || match(rest, /\(era [a-z0-9]+\)/)) { her[host] = substr(rest, RSTART, RLENGTH); sub(/^.*era /, "", her[host]); sub(/\)$/, "", her[host]) }
      # The fleet bar AS THE JUDGING LOG STATES IT. The caption named the constant in this script,
      # CEIL_FRACTION, which read 42.8 after era famax judged arm64 at 47.0 (#199).
      if ((vc == "PASS" || vc == "FAIL") && match(rest, /\(>= [0-9.]+%, the fleet bar/)) { b = substr(rest, RSTART + 4); sub(/%.*/, "", b); lfb[FILENAME] = b }
      if ((vc == "PASS" || vc == "FAIL") && rest ~ /this host.s registered baseline/) lrb[host, FILENAME] = 1
      if (match(rest, /measured [0-9]+-thread/)) { nt = substr(rest, RSTART + 9, RLENGTH - 16) }
      # Same refusal as above, extended to the two new numbers: a fraction or a
      # ceiling that came out as prose would be published as prose. A BASELINE row
      # carries only the first two -- nothing judged it, so it has no ratio to print --
      # and demanding four refused the WHOLE log, which is why this generator could not
      # read the era it was written to publish. Predicted in this file 2026-08-22 and
      # confirmed by running it against the founding confirmation log 2026-08-23.
      want = (vc == "BASELINE") ? 2 : 4
      if (fr !~ /^[0-9]+\.?[0-9]*$/ || ce !~ /^[0-9]+\.?[0-9]*$/ || (want == 4 && (pt !~ /^[0-9]+\.?[0-9]*$/ || ci !~ /^[0-9]+\.?[0-9]*$/)))
        { printf "readme-numbers: [%s] %s ceiling verdict line did not yield %d numbers (frac=%s, ceiling=%s, point=%s, net=%s)\n", host, r, want, fr, ce, pt, ci > "/dev/stderr"; bad = 1 }
      frr[host, r, FILENAME] = fr; ptr[host, r, FILENAME] = pt; cir[host, r, FILENAME] = ci
      # One ceiling per host, printed once per judged routine: three printings of one
      # measurement are one witness (§5 rule 10), so they cross-check and never corroborate.
      # SCOPED TO THE FILE, because across archives two ceilings for one host is the normal
      # case and not a defect -- zen5 measured 2291 in take four and 2292 in the confirmation
      # run. Left unscoped, the check that exists to catch one run contradicting itself would
      # have failed the era for the ordinary fact that a measurement moved between days.
      if (((host, FILENAME) in ceil8) && ceil8[host, FILENAME] != ce)
        { printf "readme-numbers: [%s] prints two 8-thread ceilings in one run (%s), %s and %s\n", host, bn(FILENAME), ceil8[host, FILENAME], ce > "/dev/stderr"; bad = 1 }
      ceil8[host, FILENAME] = ce
    }

    # peak, printed once per routine per host, beside the 8-thread percent the gate computes.
    # Backend is [a-z0-9]+ not the literal avx512 (#163, 2026-09-16): the gate prints the ACTIVE
    # single-thread peak, which is avx512 on amd64 and neon on arm64 -- hardcoding avx512 made this
    # generator unable to read the peak on an arm64 run (no measured single-thread peak). Parse fix only.
    # A float64 log names the row family too (`FMARoof64/avx512`, #203); bk keeps the backend alone.
    if (match(rest, /% of 8x the single-thread [A-Za-z0-9\/]+ peak \([0-9.]+ GFLOP\/s\)/)) {
      r = rest; sub(/:.*$/, "", r)
      pc = rest; sub(/^.*: /, "", pc); sub(/%.*$/, "", pc)
      pk = rest; sub(/^.*peak \(/, "", pk); sub(/ GFLOP.*$/, "", pk)
      bk = rest; sub(/^.*single-thread /, "", bk); sub(/ peak.*$/, "", bk); sub(/^.*\//, "", bk)
      pkbk[host, FILENAME] = bk  # backend name for the row caption (avx512 on amd64, neon on arm64), #163
      # Four printings of one measurement are ONE witness (DESIGN.md §5 rule 10), so
      # they are used as a consistency check and never as corroboration. Scoped to the file
      # for the same reason as the ceiling above: within a run this must hold, across the
      # era it must not be required to.
      if (((host, FILENAME) in peak) && peak[host, FILENAME] != pk)
        { printf "readme-numbers: [%s] prints two single-thread peaks in one run (%s), %s and %s\n", host, bn(FILENAME), peak[host, FILENAME], pk > "/dev/stderr"; bad = 1 }
      peak[host, FILENAME] = pk; gpc[host, r, FILENAME] = pc
    }
  }

  END {
    if (bad) exit 3
    n = split(routines, R, " ")
    if (nh == 0) { print "readme-numbers: the log names no host with a provenance line" > "/dev/stderr"; exit 3 }

    # WHICH LOG RENDERED THE VERDICTS. Rates pool across the era; verdicts do not, because
    # a verdict belongs to the run whose gate rendered it and averaging two is meaningless.
    # Exactly one input may be a judged log. Zero is legal -- the founding run is judged by
    # nothing and the caption has a branch saying so -- but TWO is refused rather than
    # resolved: with two, whichever file awk read last would silently own the disclosure,
    # and "the verdicts came from the log you happened to type second" is not provenance.
    # This is the file'"'"'s own rule at the constants: a bar and the rows it judges are not
    # one act.
    # PER HOST, NOT PER PAGE (#166, 2026-09-30). The invariant above is that a verdict belongs
    # to the gate that rendered it and two cannot be averaged -- which is a property of a HOST,
    # since every row and every verdict is per CPU model. Requiring one judged log for the whole
    # page was a stricter reading that a two-ISA table cannot satisfy: a gate-p5 run measures one
    # GOARCH, so amd64 rows and arm64 rows can only ever come from different judged runs. It held
    # only while arm64 was first-sight and its rows came from an unjudged BASELINE log; once those
    # hosts are registered their runs carry verdicts, and there is no unjudged arm64 log left that
    # is not the superseded pre-#154 reference. So the refusal moves to where the averaging hazard
    # actually is -- two judged logs covering THE SAME host -- and is strictly stronger there,
    # while one judged run per host (hence per ISA) is allowed and each names itself in the caption.
    njf = 0
    for (i = 1; i <= nf; i++) if (flist[i] in hasjudged) njf++
    # The first NAMED judged log for a host owns that host'"'"'s verdicts -- by argument order, not by
    # hash iteration, so it is deterministic and the operator chooses it by where it is typed; the
    # caption then names it. That answers the original objection, which was not multiplicity but
    # SILENCE: "whichever file awk read last would own the disclosure" is not provenance, whereas
    # the first log named, printed in the caption, is.
    for (i = 1; i <= nf; i++)
      for (j = 1; j <= nh; j++)
        if (((order[j], flist[i]) in judgedBy) && !(order[j] in jfh)) jfh[order[j]] = flist[i]
    # Two judged logs may pool their RATES -- that is what an era median is. What cannot be
    # reconciled is two DIFFERENT verdicts for one row, so the refusal is material disagreement
    # rather than mere multiplicity: if a second judged log grades a row differently, the row has
    # no provenance and this exits instead of picking a side.
    for (kk in vd) {
      split(kk, K, SUBSEP)
      # Only a second JUDGED log competes. A REPORTED or BASELINE reading of the same row is not a
      # rival verdict but a statement that nothing judged it there -- the pre-bars take-four run
      # reads REPORTED on rows the confirmation run grades PASS, which is chronology, not conflict.
      # NOISE-LIMITED IS NOT A RIVAL (ruled 2026-11-03 on #142): it is the gate saying no bar could
      # decide the row in that run, so the verdict of the owning log stands and the split is named in
      # the caption rather than refused. First hit: Zen 4 Strsm, PASS in one run of a same-tree
      # pair and NOISE-LIMITED in the other (archive/p5-zen-kcdeep/).
      if ((K[1] in jfh) && K[3] != jfh[K[1]] && ((K[1], K[3]) in judgedBy) && ((K[1], K[2], jfh[K[1]]) in vd) && vd[K[1], K[2], jfh[K[1]]] != vd[kk] && (vd[kk] == "NOISY" || vd[K[1], K[2], jfh[K[1]]] == "NOISY")) {
        nsplit = nsplit sprintf(" %s %s reads %s in %s, which owns its verdict, and NOISE-LIMITED in %s.", K[1], K[2], (vd[kk] == "NOISY" ? vd[K[1], K[2], jfh[K[1]]] : "NOISE-LIMITED"), bn(jfh[K[1]]), bn(K[3]))
        continue
      }
      if ((K[1] in jfh) && K[3] != jfh[K[1]] && ((K[1], K[3]) in judgedBy) && ((K[1], K[2], jfh[K[1]]) in vd) && vd[K[1], K[2], jfh[K[1]]] != vd[kk]) {
        printf "readme-numbers: [%s] %s reads %s in %s but %s in %s; two judged logs disagree about one row, so its verdict has no provenance\n", \
          K[1], K[2], vd[K[1], K[2], jfh[K[1]]], bn(jfh[K[1]]), vd[kk], bn(K[3]) > "/dev/stderr"
        exit 3
      }
    }
    # The page is still DATED by one run, and that is the judged log covering the first host in
    # order -- the arch whose rows lead the table. The others are named beside it.
    jf = ""
    for (i = 1; i <= nh; i++) if (order[i] in jfh) { jf = jfh[order[i]]; break }
    # No judged log: the verdict classes are still needed (REPORTED/BASELINE both live in
    # the caption), so read them from the last archive, which is the only one there is to
    # read them from. Named here rather than defaulted silently.
    if (jf == "") jf = flist[nf]
    # The verdict AND the figures that state it. frr/ptr/cir are the numbers the shortfall
    # strings quote, so they belong to the same run as the verdict quoting them -- pooling
    # those would print a median ratio inside a sentence about one run'"'"'s FAIL.
    # Each host takes its verdict and figures from the log that judged THAT host (jfh), so a
    # two-ISA page carries the verdicts of each ISA from its own judged run rather than borrowing
    # the verdicts of one arch for the rows of another. A host judged by no log (BASELINE only)
    # falls through to the second pass below, which takes its single unjudged verdict.
    for (kk in vd)  { split(kk, K, SUBSEP); if ((K[1] in jfh) && K[3] == jfh[K[1]]) verdict[K[1], K[2]] = vd[kk] }
    for (kk in frr) { split(kk, K, SUBSEP); if ((K[1] in jfh) && K[3] == jfh[K[1]]) fr1[K[1], K[2]] = frr[kk] }
    for (kk in ptr) { split(kk, K, SUBSEP); if ((K[1] in jfh) && K[3] == jfh[K[1]]) pt1[K[1], K[2]] = ptr[kk] }
    for (kk in cir) { split(kk, K, SUBSEP); if ((K[1] in jfh) && K[3] == jfh[K[1]]) ci1[K[1], K[2]] = cir[kk] }
    # #163 (2026-09-16): a host no log JUDGED -- first-sight silicon whose reading is RECORDED as a
    # candidate baseline -- has exactly one verdict to take, BASELINE, so taking it is not averaging
    # two judged verdicts. The `!in` guard leaves every host already sourced above untouched.
    # BY ARGUMENT ORDER, the first log named wins, verdict and figures together (#203): this read
    # `for (kk in vd)`, the awk hash order, and the float64 r1/r2 disagree on 3 rows (zen4 Dsyrk/Dtrsm,
    # zen5 Dtrsm), so which verdict printed was the hash order choice, not the operator choice.
    for (q = 1; q <= nf; q++) for (kk in vd) {
      split(kk, K, SUBSEP); if (K[3] != flist[q] || ((K[1], K[2]) in verdict)) continue
      verdict[K[1], K[2]] = vd[kk]; if (kk in frr) fr1[K[1], K[2]] = frr[kk]
      if (kk in ptr) pt1[K[1], K[2]] = ptr[kk]; if (kk in cir) ci1[K[1], K[2]] = cir[kk]
    }

    # One fleet bar in words, from the logs that judged against it; two distinct ones would be
    # two sentences this caption has no way to write, so that refuses rather than picking one.
    nfb = 0
    for (i = 1; i <= nh; i++) if ((order[i] in jfh) && (jfh[order[i]] in lfb)) { b = lfb[jfh[order[i]]]; if (!(b in fbs)) { fbs[b] = 1; nfb++; cfl = b } }
    if (nfb > 1) { printf "readme-numbers: the judging logs state %d different fleet bars, and this caption can name one\n", nfb > "/dev/stderr"; exit 3 }
    cf = (nfb == 1 ? cfl : "")  # a bar no judging log states is not in force (#210: the fomax logs state none, and 42.8 leaked)
    nrb = 0; for (i = 1; i <= nh; i++) if ((order[i] in jfh) && ((order[i], jfh[order[i]]) in lrb)) nrb++

    print "| CPU | benchmark | threads | GFLOP/s | denominator |"
    print "| --- | --- | --- | --- | --- |"
    for (i = 1; i <= nh; i++) {
      h = order[i]
      # med() survives the #165 re-basing as a PRESENCE PREDICATE only: no published figure is
      # log-derived any more, but "this host contributed no peak / no 1+8 pair to these logs" is
      # still what drops a host, and that question is about the logs rather than the archives.
      p1 = med(peak, h)
      if (p1 == "") { printf "readme-numbers: [%s] has no measured single-thread peak\n", h > "/dev/stderr"; exit 3 }
      # #163: the microkernel-peak backend named in the row caption, read from this host peak line --
      # avx512 on amd64 (the default keeps amd64 byte-unchanged), neon on arm64. Constant per host.
      pkbname = "avx512"
      for (pq = 1; pq <= nf; pq++) if ((h, flist[pq]) in pkbk) { pkbname = pkbk[h, flist[pq]]; break }
      pkdesc = (elem == "" ? pkbname " microkernel" : FAM[2] "/" pkbname)
      for (j = 1; j <= n; j++) {
        r = R[j]
        a = med(one, h SUBSEP r); b = med(eight, h SUBSEP r)
        # A thin block is not a table with one row fewer; it is a published table
        # that silently dropped a host. Same refusal the docs-gen.sh extractions make.
        if (a == "" || b == "") { printf "readme-numbers: [%s] %s has no 1-thread/8-thread pair in these logs\n", h, r > "/dev/stderr"; exit 3 }

        # The 1-thread percent is computed because the gate does not print it. The
        # 8-thread percent the gate DOES print, so it is recomputed and checked --
        # this script auditing its own denominator against the one the instrument used.
        # CHECKED PER ARCHIVE, against that archive'"'"'s own peak and its own printed share:
        # the pooled median matches no single log by construction, so comparing the pooled
        # share against one log'"'"'s printed share would fire on every honest N>1 pool. Same
        # instrument, moved inside the loop that has a denominator it can be right about.
        for (q = 1; q <= nf; q++) {
          f = flist[q]
          if (!((h, r, f) in gpc) || !((h, f) in peak) || !((h, r, f) in eight)) continue
          fc8 = (eight[h, r, f] + 0) / (peak[h, f] * 8) * 100
          d = fc8 - (gpc[h, r, f] + 0); if (d < 0) d = -d
          if (d > 0.15) { printf "readme-numbers: [%s] %s 8-thread share computes to %.1f%% in %s but that run printed %s%%\n", h, r, fc8, bn(f), gpc[h, r, f] > "/dev/stderr"; exit 3 }
        }
        # N rides on every row, per the ratified repair (#6): the estimator is part of the
        # number. "median of 2" and a lone draw are different claims and a reader cannot tell
        # them apart from the rate alone -- which is the whole defect that repair addressed.
        # RE-BASED to the pooled estimator (#165): the rate AND the peak it divides by both come
        # from one benchstat over this host canonical archives, so the printed share is not a
        # hybrid of two estimators. pest() names the corpus and carries the interval, and N now
        # comes from the pool rather than a draw counter -- so est(), an, bn8, cn, c8 and p8 were
        # deleted as dead stores rather than left looking live. Control on that deletion: the
        # generated block is byte-identical across it, which a prune of a live store would not be.
        pn1 = FAM[1] "/" r "/n=4096/threads=1"; pn8 = FAM[1] "/" r "/n=4096/threads=8"
        pa = pget(model[h], pn1); pb = pget(model[h], pn8); pp1 = pget(model[h], FAM[2] "/" pkbname); pp8 = pp1 * 8
        printf "| %s | %s | 1 | %.4g | %.1f%% of %.4g GFLOP/s, the 1-thread %s peak; %s |\n", \
          model[h], r, pa, (pa + 0) / pp1 * 100, pp1, pkdesc, pest(model[h], pn1)
        printf "| %s | %s | 8 | %.4g | %.1f%% of %.1f GFLOP/s, that same peak x 8 cores; %s |\n", \
          model[h], r, pb, (pb + 0) / pp8 * 100, pp8, pest(model[h], pn8)

        # A row with no verdict is not a passing row. Fail closed: the caption would
        # otherwise be silent about exactly the row the gate could not judge.
        # A log from before the #6 ruling has rates and no ceiling verdict, and lands
        # here rather than being republished under a criterion it was never judged by.
        # Re-adjudicating those runs is its own deliverable working from the archived
        # samples, not something this generator may do by silently keeping the old bar.
        if (!((h, r) in verdict)) { printf "readme-numbers: [%s] %s has rates but no scaling verdict in this log, so its disclosure cannot be derived (a pre-2026-08-20 log has no ceiling verdict to publish)\n", h, r > "/dev/stderr"; exit 3 }
        # Counted, not skipped: a BASELINE pair is measured and unjudged, and the caption
        # below subtracts it from the population it says "clears the bars" rather than
        # letting it ride inside that claim. REPORTED is the second way to be unjudged and
        # is counted apart from it, because the two have different causes and a reader owed
        # the reason cannot get it from a merged count: BASELINE means this silicon had no
        # reference artifact in the era, REPORTED means the bar itself did not exist yet.
        if (verdict[h, r] == "BASELINE") { nb++; if (!((her[h] == "" ? era : her[h]) in nbe)) nbo[++nbn] = (her[h] == "" ? era : her[h]); nbe[(her[h] == "" ? era : her[h])]++ }
        if (verdict[h, r] == "REPORTED") nu++
        if (verdict[h, r] == "NOISY") nn++
        if (verdict[h, r] == "OTHER") { printf "readme-numbers: [%s] %s carries a verdict this caption cannot classify, so it is not counted as clearing anything\n", h, r > "/dev/stderr"; exit 3 }
        if (verdict[h, r] == "FAIL") {
          # ONE KIND SINCE 2026-10-05 (#177). There were three, because there were two
          # classes judged by different instruments: a share shortfall for the GEMM-shaped
          # three, and -- for Strsm on its T8/T1 ratio -- a point-estimate shortfall kept
          # apart from one that clears the floor and fails only net of CI, since the remedy
          # for the second is precision rather than a discussion about the nest. That ratio
          # is retired and Strsm is judged as a share, so the distinction has nothing left to
          # draw: a share is compared net of CI against one measured ceiling and yields ONE
          # fraction. The `near`/`low` arrays and their two caption clauses went with it.
          #
          # Named as a share of the ceiling and NOT as that ceiling in GFLOP/s: this string
          # lands in the caption, which is outside the block criterion 9 re-measures, so a
          # rate here would be a claim (§7 rule 7). It was one, latently -- unreachable only
          # because CEIL_FRACTION ships deferred-empty, so the day a fraction is ratified and
          # any row missed it, criterion 9 would have gone red for an unrelated reason.
          short[++ns] = sprintf("%s %s at %s%% of its own measured %s-thread ceiling", model[h], r, fr1[h, r], (nt == "" ? "8" : nt))
        }
      }
      # THE DENOMINATOR EVERY BAR DIVIDES BY IS NOW A ROW (#113). Caption-only until now, and the
      # caption is outside the region criterion 9 re-measures -- the defect 0bbf964 was reverted
      # for. Emitted after this host'"'"'s routines, so "that same peak" has a referent above it.
      hce = med(ceil8, h)
      if (hce == "") { printf "readme-numbers: [%s] has no measured 8-thread ceiling in these logs, so the denominator its shares divide by cannot be published as a re-measured row (#113)\n", h > "/dev/stderr"; exit 3 }
      pnc = FAM[3] "/" pkbname "/threads=8"
      phc = pget(model[h], pnc); pcp1 = pget(model[h], FAM[2] "/" pkbname); pcp8 = pcp1 * 8
      printf "| %s | Ceiling/compute | 8 | %.4g | %.1f%% of %.1f GFLOP/s, that same peak x 8 cores; %s |\n", \
        model[h], phc, (phc + 0) / pcp8 * 100, pcp8, pest(model[h], pnc); gpr[h] = sprintf("%.1f%%", (phc + 0) / pcp8 * 100)
    }
    # The caption, derived from the same parse that produced the rows above it.
    printf "\n%s\n", "CAPTION:" > "/dev/stderr"
    # The run that produced the rows, named from the run rather than from memory: the
    # hand-written form of this sentence still said rev 083cbdb four runs later. One
    # governor is printed only if all hosts agree, because "performance governor" over a
    # mixed fleet is the caption-drift defect with a smaller blast radius. Idleness is
    # NOT claimed: the gate witnesses the governor and not the load, and a provenance
    # sentence may only assert what its log shows.
    # TWO QUANTITIES, TWO DENOMINATORS (DESIGN.md §7 rule 7). The table has nh*n*2 rows
    # and they form nh*n ratios, because a ratio consumes the 1-thread and 8-thread row
    # of one routine. The first draft published "All 12 rows" above a 24-row table and
    # "4 of 12 rows" for a count of ratios, in the same paragraph. The conflation is
    # older than this script -- the issue-6 comment says "5 of 12 published README rows"
    # about the same 12 ratios -- so naming both denominators is the fix, not renaming one.
    nr = nh * n; nrow = nr * 2
    # A THIRD COUNT (#113): a ceiling row is not a routine row, so what a reader counts and what
    # forms pairs diverged. Reusing nrow would have published "All 24 rows" above 27 of them.
    nrowall = nrow + nh
    g = ""; for (k in gov) g = (g == "" ? k : "mixed")
    # "rev `<sha>`", not "commit `<sha>`": docs-gen.sh:92 parses this exact sentence for
    # /rev `[0-9a-f]{7,40}`/ to date doc-site/numbers.md, and dies with "the page has no
    # run to date itself by" if it cannot find one. The generated sentence has to satisfy
    # the parser that was already reading the hand-written one.
    # The judged run leads, and not for style: docs-gen.sh:92 takes the FIRST match and exits,
    # so whichever rev is named first is the one that as-of dates the whole numbers page. That
    # is the judged run, because the verdicts on the page are its verdicts.
    # THE PATH AS INVOKED, not a basename under a hardcoded `build/`. This said `build/`
    # literally, which is right on the machine that ran the gate and a dead citation
    # everywhere else, because build/ is gitignored — the #114 defect at the PUBLICATION
    # layer: 24 green rows citing evidence no reader could open. Printing the argument
    # makes the sentence as verifiable as the caller chose to make it, and preserving the
    # logs into archive/ is what makes that choice available (era pinned8, 2026-08-28).
    src = ""; jrev = (jf in frev ? frev[jf] : "")
    src = sprintf("`%s`", jf)
    for (q = 1; q <= nf; q++) if (flist[q] != jf) {
      src = src sprintf(", `%s`", flist[q])
      others = others (others == "" ? "" : ", ") sprintf("`%s`", (flist[q] in frev ? frev[flist[q]] : "unrecorded"))
    }
    # ONE RUN vs AN ERA is a different provenance claim, so it is a different sentence rather
    # than the same sentence with a plural. At N=1 the old wording is still exactly right and
    # still printed; the pooled wording names the estimator, both revs, and -- the part a
    # reader cannot recover from the table -- that the verdicts come from ONE of the archives
    # while the rates come from all of them.
    if (nf == 1) {
      printf "All %d rows come from one run — `scripts/gate-p5.sh` at rev `%s`, log in %s — at n=%s square, `GOMAXPROCS` pinned to the threads column, %s. The 1-thread and 8-thread rows for a routine are the two arms of that run'"'"'s scaling ratio, so they are directly comparable to each other; rows from different CPUs are not, because the peaks differ.\n\n", \
        nrowall, (jrev == "" ? "unrecorded" : jrev), src, (nsz == "" ? "4096" : nsz), \
        (g == "" ? "governor unrecorded" : g == "mixed" ? "governors differing between hosts (see the log)" : "`" g "` governor on every host") > "/dev/stderr"
    } else {
      # The verdict-provenance sentence has two forms because the claim differs (#166). With one
      # judged run it owns every verdict on the page. With more than one -- which a two-ISA table
      # forces, since a gate-p5 run measures one GOARCH -- each owns the verdicts for the hosts it
      # measured, and the generator refuses two covering the same host rather than averaging them.
      vprov = "The verdicts below are the judged run'"'"'s for every host it judged, and each other host takes its verdicts from the first run named for it — a verdict belongs to the gate that rendered it and two cannot be averaged."
      if (njf == 0) { src = ""; for (q = 1; q <= nf; q++) src = src (q > 1 ? ", " : "") sprintf("`%s`", flist[q]) }
      if (njf == 0) vprov = "No run named here judged a row -- none prints a PASS or FAIL against a bar in force -- so each host takes its verdict class, and the shares quoted below, from the first of these runs named for it."
      if (njf > 1) vprov = sprintf("A gate-p5 run measures one GOARCH, so no single run can judge this table: the rates pool every archive named above, while each host takes its verdicts from the first of the %d judged runs named for that host. Two judged runs that grade one row differently are refused rather than averaged, because a verdict belongs to the gate that rendered it.", njf)
      printf "All %d rows are one pooled `benchstat` estimator per cell, not a median of per-run medians: every sample a host contributed across its own era'"'"'s archived runs (%d runs in all here) is pooled into a single population, and the median and 95%% CI printed beside it are both read off that one population — `scripts/gate-p5.sh` at rev `%s` (%s) and %s, logs in %s — at n=%s square, `GOMAXPROCS` pinned to the threads column, %s. Each cell names its own N, counting archives. Because the point and the interval come from the same estimator, every published value lies inside its own CI; the percent-of-peak denominator is pooled the same way, so the 1-thread and 8-thread rows for a routine are a ratio of like estimators. Rows from different CPUs are not comparable, because the peaks differ. %s\n\n", \
        nrowall, nf, (jrev == "" ? "unrecorded" : jrev), (njf == 0 ? "the last run named, which dates this page; none of these runs judged a row" : "the judged run, which dates this page"), others, src, (nsz == "" ? "4096" : nsz), \
        (g == "" ? "governor unrecorded" : g == "mixed" ? "governors differing between hosts (see the log)" : "`" g "` governor on every host"), vprov > "/dev/stderr"
    }
    # THE COLUMN DENOMINATOR IS NOT THE CRITERION DENOMINATOR, and after #6 that has
    # to be said in the caption rather than inferred from the column. "8x the 1-thread
    # peak" is a true statement about what the percent divides by and an unattainable
    # ceiling by construction -- every part here loses several hundred MHz going from
    # one active core under a 512-bit license to eight, for reasons having nothing to
    # do with the parallel nest. The gate judges against a ceiling measured AT that
    # thread count instead, which is the number named in the bars sentence below.
    if (nt != "") {
      printf "The 8-thread rows divide by 8x the 1-thread peak, which no host can reach: the clock drops with core count, so that share is a floor on how well the nest did and not a score. The bar below divides by a ceiling measured at %s threads on the host itself, where the droop is inside the reading.\n\n", nt > "/dev/stderr"
      # THE CRITERION'"'"'S OWN READINGS BELONG ON THE NUMBERS PAGE. Without this the
      # caption publishes the share it just called "not a score" and withholds every
      # share the gate actually judges by. The per-host gap between the two
      # denominators is the measured form of #6'"'"'s argument: 8x-the-1-thread-peak
      # overstates the attainable ceiling by a DIFFERENT factor on each host, which is
      # what makes a fixed cross-host ratio rank them wrongly -- an argument that
      # arrived as a rank inversion and is now a spread.
      cl = ""; gp = ""
      for (i = 1; i <= nh; i++) {
        h = order[i]
        # The ceiling and the peak are both pooled, and the RATIO of the two is what this
        # prints -- so both must come from the same pool or the gap between the denominators
        # would be a gap between eras. med() over the same file list gives that for free.
        hc = med(ceil8, h); hp = med(peak, h)
        if (hc == "" || hp == "") continue
        lo = ""; hi = ""
        # The shares are the JUDGED run'"'"'s, not the pool'"'"'s: they are the readings the bar
        # compared against, and a median share would not be the number anything judged.
        for (j = 1; j <= n; j++) if ((h, R[j]) in fr1) {
          v = fr1[h, R[j]] + 0
          if (lo == "" || v < lo) lo = v; if (hi == "" || v > hi) hi = v
        }
        if (lo == "") continue
        cl = cl (cl == "" ? "" : "; ") sprintf("%s %.1f-%.1f%%", model[h], lo, hi)
        # %.1f since #113 put this quantity in the table too: at %.0f the caption said "100%"
        # three lines under a row saying 99.8% -- caption-vs-table drift, by rounding.
        gp = gp (gp == "" ? "" : ", ") gpr[h]  # the table row'"'"'s own figure (#203): a median of log ceilings read 99.4% under a 99.5% row
      }
      sub(/, ([^,]*)$/, " and&", gp); sub(/ and, /, " and ", gp)
      # WHERE THE SHARES COME FROM, said rather than misnamed (#203): each host takes them from the
      # run that supplies its verdicts, net of CI. This said "Derived from the table above, so pooled",
      # which they are not -- 9R45 Strsm printed 33.7% where the table gives 847.2 / 2294 = 36.9% --
      # and, read in hash order, 2 of 6 float32 ranges (9R14, V3) joined readings from two runs.
      if (cl != "")
        printf "As the run that supplies each host its verdicts printed them, net of CI -- the reading a bar compares, not a ratio of the medians above -- as a share of each host'"'"'s own %s-thread ceiling: %s. Those ceilings are %s of 8x each host'"'"'s own 1-thread peak -- a different factor per host%s. The ceilings'"'"' own rates are the `Ceiling/compute` rows of the table above, one per host, so criterion 9 re-measures each on the host whose CPU the row names%s.\n\n", (nt == "" ? "8" : nt), cl, gp, \
          (elem == "" ? sprintf(", which is why the retired %sx cross-host ratio could rank a host that kept more of its own silicon below one that kept less", retired) : ""), \
          (elem == "" ? " -- until #113 they were caption-only, outside the region that gate re-measures, which made the one rate every judged share divides by the one rate nothing re-checked (§7 rule 7, and criterion 9 is what noticed)" : "") > "/dev/stderr"
    }
    # The bars in words, not as a ">= %s" with a hole in it. Either may be deferred to
    # its own measurement and both have been, at different times and for the same
    # reason (#37 then #6), so "deferred" is a state this sentence can be in.
    jb = (cf == "" \
      ? sprintf("the judged routines are reported against each host'"'"'s own measured %s-thread ceiling with no fraction in force (#6)", (nt == "" ? "8" : nt)) \
      : sprintf("the judged routines must reach %s%% of each host'"'"'s own measured %s-thread ceiling (#6)", cf, (nt == "" ? "8" : nt)))
    if (nrb > 0) jb = jb sprintf(", or, on the %d %s with a landed registry row, %s own registered baseline less the same margin (scripts/host-baselines%s.tsv)", nrb, (nrb == 1 ? "host" : "hosts"), (nrb == 1 ? "its" : "their"), elem)
    # The second bar'"'"'s sentence is a RETIREMENT and no longer a hole: Strsm was judged
    # against its own 1-thread rate from #37 until 2026-10-05, when #177 retired that ratio and
    # moved the routine into the sentence above. Kept as a named disclosure rather than deleted,
    # because every published row this caption has ever governed was judged under two bars and a
    # reader comparing against an older README is owed the reason one of them is gone.
    tb = sprintf("Strsm'"'"'s own >= x T8/T1 floor is RETIRED (#177, 2026-10-05): it was the same quantity the %sx cross-host floor was retired for, and it reddened a microkernel that improved both of its arms", retired)
    # Float64 has no such history (#203): no T8/T1 floor or cross-host ratio ever judged a float64 row.
    rt = sprintf(" The %sx cross-host scaling floor these numbers were once judged against is retired -- it was rank-ordered against per-core efficiency, refusing the host that kept the most of its core peak.", retired)
    wu = "that run predates the bars it would be judged by, which were derived from it"
    if (elem != "") { tb = "Dtrsm is in that class with the other three and has never had a T8/T1 floor"; rt = ""; wu = "their gate lines read PASS only because NO FRACTION IN FORCE left nothing to fail" }
    # ONE SPELLING OF EACH UNJUDGED DISCLOSURE, shared by every branch that can reach it.
    # The era is read off the log rather than named here: a generator that hardcodes the
    # era would keep publishing "pinned8" into the era after it.
    eras = ""; for (k = 1; k <= nbn; k++) eras = eras (k == 1 ? "" : (k == nbn ? " and " : ", ")) (nbn == 1 ? nbo[k] : sprintf("%s (%d)", nbo[k], nbe[nbo[k]]))
    era0 = era; if (nbn > 0) era = eras
    bc = (nb == 0 ? "" : sprintf(" A further %d of those pairs %s RECORDED as a candidate baseline in era %s and judged by nothing, so those rows are published as measurements and not as passes (#6).", nb, (nb == 1 ? "is" : "are"), (era == "" ? "the one this log names no id for" : era)))
    # Second unjudged class, second sentence: these rows ran BEFORE the bars existed, so no
    # verdict is available to publish at any strictness. Saying so is not optional -- their
    # gate lines are prefixed PASS, and that prefix is what made this caption claim they
    # cleared bars derived from them.
    bc = bc (nu == 0 ? "" : sprintf(" A further %d %s measured under no bar at all -- %s -- so %s no verdict.", nu, (nu == 1 ? "pair was" : "pairs were"), wu, (nu == 1 ? "it is REPORTED and carries" : "they are REPORTED and carry")))
    bc = bc (nn == 0 ? "" : sprintf(" A further %d %s NOISE-LIMITED: %s own intervals cost more than the margin every bar is set by, so no bar could decide %s and %s no verdict (§5 rule 19).", nn, (nn == 1 ? "pair was" : "pairs were"), (nn == 1 ? "its" : "their"), (nn == 1 ? "it" : "them"), (nn == 1 ? "it carries" : "they carry")))
    bc = bc (nsplit == "" ? "" : " A second judged log of the same tree could not decide a row its owning log judged:" nsplit)
    if (cf == "" && nrb == 0 && ns > 0) {  # a registry-judged host can fail with no fleet bar (#210)
      # The log disagrees with this tree about whether a bar exists. The constants readback
      # above compares this script with gate-p5.sh and cannot see this: the rows come from a
      # LOG, and a log written when a bar was in force carries FAIL verdicts no suspended bar
      # could have produced. Refuse rather than publish either sentence -- "none was judged"
      # over evidence of judging is the worse of the two lies available here.
      printf "readme-numbers: the bar for the judged class is suspended in this tree, but %s shortfall verdict(s) appear in %s -- that log was judged by a bar this tree does not have, so no caption over it can be true\n", ns, FILENAME > "/dev/stderr"
      exit 3
    }
    if (cf == "" && nrb == 0) {  # no fleet bar AND no registry verdict; amd64 is judged per host with no fleet bar (#210)
      # BOTH bars suspended: "clears the bars" would be vacuously true and would read as a
      # pass, which is the one sentence this caption may not print -- a check that could not
      # have come out otherwise is not evidence (DESIGN.md §5 rule 8). No row can fail here,
      # so the shortfall clauses below are unreachable and are not the reason none printed.
      #
      # UNEXERCISED BY ANY ARCHIVED LOG, stated rather than implied (§5 rule 12): every log in
      # build/ predates the suspension and carries a shortfall, so each one now takes the
      # refusal above instead. This string was rendered against one of them before that
      # refusal landed, which proves the formatting and not the reachability. The run this
      # branch exists for is the era-founding one, and that log will not reach it either until
      # a BASELINE verdict line can be parsed: those lines carry no scaling clause, so this
      # program refuses the whole log, which is the blocker on regenerating the README as
      # medians over this era (#6). Found 2026-08-22 by driving this branch, not by reading it.
      printf "NONE of the %d routine-host pairs those %d routine rows form was judged: %s (%s; %s), so every number above is %s and the absence of a shortfall below is not a pass.%s%s\n", nr, nrow, (elem == "" ? "the one bar scripts/gate-p5.sh would enforce is suspended for re-derivation from this era" : "era " era " has typed no fraction for scripts/gate-p5.sh to enforce"), jb, tb, (elem == "" ? "REPORTED" : "a measurement and not a pass,"), (elem == "" ? "" : bc), rt > "/dev/stderr"
    } else if (ns == 0 && nr - nb - nu - nn == 0) {
      # NOTHING WAS JUDGED, yet bars are in force in this tree -- so the branch above cannot
      # fire and the "N of M clear" branches would headline "0 of the 12 pairs clear the bars",
      # which reads as total failure where in truth nothing was tested. A zero numerator over
      # an untested population is not a result, and printing it as one is the same false
      # attribution this commit removes, one branch over. Reachable with the founding run as
      # sole input, which is exactly how it was found.
      printf "NONE of the %d routine-host pairs those %d routine rows form was judged against the bars scripts/gate-p5.sh now enforces (%s; %s), so no number above is a pass and the absence of a shortfall is not one either.%s%s\n", nr, nrow, jb, tb, bc, rt > "/dev/stderr"
    } else if (ns == 0 && nb == 0 && nu == 0 && nn == 0) {
      printf "Every one of the %d routine-host pairs those %d routine rows form clears the bars scripts/gate-p5.sh enforces, net of confidence intervals: %s, and %s.%s\n", nr, nrow, jb, tb, rt > "/dev/stderr"
    } else if (ns == 0) {
      # EVERY JUDGED PAIR CLEARED, and some pairs were not judged at all. "Every one of the
      # N pairs clears the bars" over a population containing BASELINE rows is the vacuous
      # pass §5 rule 8 forbids -- it would read as 12 verdicts where the gate rendered 9.
      # So the judged count is the subject and the recorded count is named beside it, in
      # the SAME words the shortfall branch below uses, because two spellings of one
      # disclosure is the drift this whole script exists to end.
      printf "%d of the %d routine-host pairs those %d routine rows form clear the bars scripts/gate-p5.sh enforces, net of confidence intervals: %s, and %s.%s%s\n", nr - nb - nu - nn, nr, nrow, jb, tb, bc, rt > "/dev/stderr"
    } else {
      # nr, not nr - nb: "the N pairs those M routine rows form" is a structural claim about the
      # table -- 24 routine rows form 12 pairs however many of them anything judged -- so subtracting
      # the baselines here would make the phrase false while the branch above kept it true,
      # which is one caption reading two denominators out of the same six words.
      printf "%d of the %d routine-host pairs those %d routine rows form %s not clear the bar scripts/gate-p5.sh enforces (%s; %s; judged net of confidence intervals).%s ", ns, nr, nrow, (ns == 1 ? "does" : "do"), jb, tb, bc > "/dev/stderr"
      if (ns > 0) {
        s = ""; for (k = 1; k <= ns; k++) s = s (k > 1 ? "; " : "") short[k]
        printf "%d of the judged routines %s short of %s own host'"'"'s ceiling: %s. ", ns, (ns == 1 ? "falls" : "fall"), (ns == 1 ? "its" : "their"), s > "/dev/stderr"
      }
      print "These are published shortfalls against bars checked on every gate run, not regressions against an earlier reading." > "/dev/stderr"
    }
    # #203: the registry as it stands, read from it -- a founding run log predates its own rows landing.
    if (elem != "") {
      rs = ""; nreg = 0; nro = 0; res = ""
      for (i = 1; i <= nh; i++) {
        h = order[i]; rc = 0; e = (her[h] != "" ? her[h] : era0)  # each host in the era its own judging log names (#210)
        while ((getline L < reg) > 0) { split(L, F, "\t"); for (j = 1; j <= n; j++) if (F[1] == model[h] && F[3] == e && F[2] ~ ("^share/.*/" R[j] "$")) rc++ }
        close(reg); nreg += rc; rs = rs (i == 1 ? "" : "; ") sprintf("%s %d of %d", model[h], rc, n); if (rc > 0 && !(e in rce)) ro[++nro] = e; rce[e] += rc
      }
      for (k = 1; k <= nro; k++) res = res (k == 1 ? "" : (k == nro ? " and " : ", ")) (nro == 1 ? ro[k] : sprintf("%s (%d)", ro[k], rce[ro[k]])); printf "\nAs of this caption, `%s` registers a share baseline in era %s for %d of those %d pairs (%s) and none for the other %d.\n", reg, (nro ? res : era0), nreg, nr, rs, nr - nreg > "/dev/stderr"  # registry counts, not the log'"'"'s BASELINE counts era carries
    }
  }
' "${LOGS[@]}" 2>build/.readme-numbers.cap)" || { cat build/.readme-numbers.cap >&2; die "the logs did not yield a complete block; README.md is untouched"; }

CAPTION="$(awk 'f {print} /^CAPTION:$/ {f=1}' build/.readme-numbers.cap)"
[[ -n "$CAPTION" ]] || die "no caption was derived, and a block without its disclosure is the drift this script exists to end"

# A HOST LEAVES THE BLOCK WITHOUT ANY ROW FAILING. Rows are medians over one era's
# archives, so a host with no archive in that era is not thin -- it is absent, and
# absence is the one change 24 green rows cannot report. Derived against the LAST
# PUBLISHED block, not the working copy: comparing to README.md on disk would print
# this on the first run and drop it on the second, which is the silent loss it guards.
# Fails closed -- an unreadable HEAD says so rather than saying nobody left.
models() { awk -F' *\\| *' '/^\| .* \| [0-9]+ \| /{print $2}' | sort -u; }
if OLD_README="$(git show HEAD:README.md 2>/dev/null)" && [[ -n "$OLD_README" ]]; then
  GONE="$(comm -23 <(printf '%s\n' "$OLD_README" | awk -v b="$NUM_BEGIN" -v e="$NUM_END" 'index($0, e) {f = 0} f; index($0, b) {f = 1}' | models) <(printf '%s\n' "$BLOCK" | models) \
    | awk '{s = s (NR > 1 ? "; " : "") $0} END {printf "%s", s}')"
  [[ -z "$GONE" ]] || CAPTION="$CAPTION"$'\n\n'"In the previously published block and not in this one: $GONE. A host with no archive in an era cannot be a median over it, so it leaves the table rather than being marked inside it; the era's stated exclusions are in \`scripts/measurement-eras$S.tsv\`."
else
  CAPTION="$CAPTION"$'\n\n'"Whether a host left the block since the last published one is undetermined here: \`git show HEAD:README.md\` was unreadable."
fi

if [[ "$DRY" == "-n" ]]; then
  printf '%s\n%s\n%s\n\n%s\n%s\n%s\n' "$NUM_BEGIN" "$BLOCK" "$NUM_END" "$CAP_BEGIN" "$CAPTION" "$CAP_END"
  exit 0
fi

for m in "$NUM_BEGIN" "$NUM_END" "$CAP_BEGIN" "$CAP_END"; do
  grep -qF "$m" README.md || die "README.md has no \`$m\` marker, so there is nothing to replace and a blind append would publish a second table"
done

splice() { # splice BEGIN END BODY-FILE
  # The body arrives as a FILE, not as -v: this awk rejects a literal newline in a -v
  # assignment ("awk: newline in string"), so the -n path printed a 24-row block while
  # the in-place path could not write one. The `||` cleanup matters for the same reason
  # the `&&` does -- a half-written README.md.new left beside README.md is the next
  # reader's ambiguity, and truncating the published table is the one outcome here
  # worse than failing.
  awk -v b="$1" -v e="$2" -v f="$3" '
    index($0, b) { print; while ((getline l < f) > 0) print l; close(f); inb = 1; next }
    index($0, e) { inb = 0 }
    !inb { print }' README.md > README.md.new && mv README.md.new README.md \
    || { rm -f README.md.new; die "splicing $1 failed; README.md is unchanged"; }
}
printf '%s\n' "$BLOCK"   > build/.readme-numbers.block
printf '%s\n' "$CAPTION" > build/.readme-numbers.caption
splice "$NUM_BEGIN" "$NUM_END" build/.readme-numbers.block
splice "$CAP_BEGIN" "$CAP_END" build/.readme-numbers.caption
# Counted on the threads column, not on a leading "| [A-Z]", which also matches the
# "| CPU | benchmark |" header and reported 25 rows for 24.
echo "readme-numbers: README.md rewritten from ${#LOGS[@]} log(s) — ${LOGS[*]} ($(printf '%s\n' "$BLOCK" | grep -cE '^\| .* \| [0-9]+ \| ') rows)"
