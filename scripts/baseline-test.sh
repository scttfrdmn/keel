#!/usr/bin/env bash
# Copyright 2026 The keel Authors
# SPDX-License-Identifier: Apache-2.0
#
# baseline-test.sh — fixtures for the BASELINE-REGISTERED class's readers (#6, ruled
# 2026-08-21). scripts/host-baselines.tsv, judged-runs.tsv and measurement-eras.tsv
# carry the design; this file is where every branch of them is driven.
#
# WHY THIS FILE IS NOT OPTIONAL. The registry ships with zero data rows, so on a
# healthy run `registered` is unreachable, `owing` fires on one host and `new` on
# none. A green gate-p5 therefore says almost nothing about the branch that will
# decide skx's bar the day its row lands — and a readable constant certifies
# nothing: the way to trust a reading is to make the quantity move. Every case
# below moves it on purpose, in a temporary tree, against the shipped functions.
#
# The three states are decided from two TRACKED facts and nothing else — a registry
# row, and a witness row saying this silicon was judged in this era before. So the
# lattice is that product, times the era each fact is scoped to, plus the ways each
# can be malformed. The era readers get their own group because the loophole guard
# lives in them: an era with no cited amendment must yield NOTHING rather than
# falling back to whichever era last parsed.
set -u
# A cd that failed would run the boundary cases against whatever tree the caller
# happened to be in, and those are the ones asserting the tracked files were not written.
cd "$(dirname "$0")/.." || exit 1
. scripts/remote.sh
. scripts/bench.sh
. scripts/gate-lib.sh

OK=0; BAD=0
ok()  { printf '  ok %s\n' "$1"; OK=$((OK + 1)); }
no()  { printf '  NOT OK %s\n' "$1"; BAD=$((BAD + 1)); }
is()  { if [[ "$2" == "$3" ]]; then ok "$1"; else no "$1 (got '$2', want '$3')"; fi; }

# Snapshotted HERE, before the first fixture, for case 30: the property is that nothing
# in this file touches the tracked artifacts, so the reference has to predate every case.
# `cksum` over the bytes rather than the text: a whole-file comparison makes the failure
# message a two-screen diff of the registry, and command substitution would strip the
# trailing newlines a write could consist entirely of. Only compared against itself, on
# one machine, in one run, so which CRC it is does not matter.
REG_BEFORE="$(cksum <scripts/host-baselines.tsv)"
WIT_BEFORE="$(cksum <scripts/judged-runs.tsv)"

T="$(mktemp -d)"; trap 'rm -rf "$T"' EXIT
CPU='Intel(R) Xeon(R) Platinum 8124M CPU @ 3.00GHz'
ERA=pinned8
OLD=free-placement
REG="$T/reg.tsv"
{
  printf '# a comment line, which is not a row\n'
  printf 'cpu_model\tcriterion\tera\tbaseline\testimator\tsource\tas_of\tgrounds\n'
  printf '%s\tshare/Sgemm\t%s\t39.4\tmedian of 3 pinned runs (a,b,c)\tbuild/x.txt\t2026-08-21\tadmitted after the derivation set\n' "$CPU" "$ERA"
  printf '%s\tshare/Ssyrk\t%s\t39.7\tmedian of 3 pinned runs (a,b,c)\tbuild/x.txt\t2026-08-21\tadmitted after the derivation set\n' "$CPU" "$ERA"
  printf '%s\tshare/Strsm\t%s\t7.1\tmedian of 3 free runs (d,e,f)\tbuild/w.txt\t2026-08-01\ta row from the era before this one\n' "$CPU" "$OLD"
  printf 'AMD EPYC 9R14\tshare/Sgemm\t%s\t61.0\tsingle run\tbuild/y.txt\t2026-08-21\tdisagrees with CEIL_DERIVED_FROM on purpose\n' "$ERA"
  printf '%s\tshare/Ssymm\t%s\t38.9\tshort row missing its grounds\n' "$CPU" "$ERA"
  # A SHAPE-KEYED ROW (#177, 2026-10-05), beside the shape-blind `share/Sgemm` above it for
  # the same CPU and the same era. The pair is the whole fixture for defect 2: the two keys
  # name different criteria and must resolve independently, or a baseline measured on one
  # microkernel governs a reading taken on another. Without BOTH rows present the property is
  # untestable -- a lookup that ignored the shape would find the other one and pass.
  printf '%s\tshare/2x32/avx512/Sgemm\t%s\t44.5\tmedian of 2 archived judged runs\tbuild/z.txt\t2026-10-05\ta shape-keyed row, the form every judged baseline takes since #177\n' "$CPU" "$ERA"
  # A full-width row whose ERA COLUMN IS EMPTY. It exists for case 11 and nothing else:
  # without it, `era=""` matches no row by accident (every other row has an era), the
  # empty-era guard is untestable, and a mutant that deletes the guard survives. Which is
  # what happened on the first pass — the guard was right and the fixture was blind.
  printf '%s\tshare/Sgemm2\t\t40.0\tan era-less row\tbuild/v.txt\t2026-08-21\tno era, therefore no scope\n' "$CPU"
  # Exactly SEVEN fields — one short of the full width, i.e. the off-by-one a reader
  # inherits when a column is added. The 5-field row above does not catch it: NF >= 7 and
  # NF >= 8 both reject 5. Mutating the width check survived until this row existed.
  printf '%s\tshare/Sgemm3\t%s\t41.0\tan estimator\tbuild/u.txt\t2026-08-21\n' "$CPU" "$ERA"
} >"$REG"

echo "-- era_current: the loophole guard, which is a reader and not a paragraph --"
LED="$T/eras.tsv"
# 1. No ledger at all is no era. gate-p5 renders this FAIL, because a reading with no
#    scope may not be judged against a baseline that has one.
is 'a missing ledger resolves no era' "$(era_current "$T/nope.tsv")" ''
is 'an empty ledger resolves no era' "$(: >"$LED"; era_current "$LED")" ''
# 2. Comments and the header are data-shaped and must not answer, or the current era
#    would be named "era" and every registry row would fall out of scope at once.
{
  printf '# a comment\n'
  printf 'era\topened\tamendment\ttransition_archive\tgrounds\n'
} >"$LED"
is 'a ledger of only comments and a header resolves no era' "$(era_current "$LED")" ''
# 3. The last data row wins, which is what makes opening an era a one-line append.
printf '%s\tretroactive\tDESIGN.md §5 rule 17\tn/a\tthe era before eras\n' "$OLD" >>"$LED"
is 'the sole era is the current one' "$(era_current "$LED")" "$OLD"
printf '%s\t2026-08-21\tDESIGN.md §5 rule 5 + §5 rule 17\t—\tplacement pinned\n' "$ERA" >>"$LED"
is 'the last data row is the current era' "$(era_current "$LED")" "$ERA"
# 4. THE GUARD. A final row citing no amendment is not an era, and resolution yields
#    NOTHING — it does not skip back to the valid row above it. Falling back is the
#    whole failure mode: it would judge new-instrument readings against old-instrument
#    baselines, i.e. book the methodology delta as host drift, silently, on every host.
cp "$LED" "$T/led-bad.tsv"
printf 'convenient\t2026-08-22\t\t—\topened because a run went red\n' >>"$T/led-bad.tsv"
is 'an era citing no amendment resolves nothing, and does not fall back' \
   "$(era_current "$T/led-bad.tsv")" ''
cp "$LED" "$T/led-dash.tsv"
printf 'convenient\t2026-08-22\t—\t—\tan em-dash is not a citation\n' >>"$T/led-dash.tsv"
is 'an em-dash in the amendment column is not an amendment' \
   "$(era_current "$T/led-dash.tsv")" ''
cp "$LED" "$T/led-short.tsv"
printf 'convenient\t2026-08-22\tDESIGN.md §5 rule 17\n' >>"$T/led-short.tsv"
is 'a short era row resolves nothing' "$(era_current "$T/led-short.tsv")" ''
# One column short of the full width, which the 3-field row above cannot catch: an era row
# with no grounds is an era with no stated instrument change, and the amendment column
# alone is a citation without a claim. Same off-by-one the registry's 7-field row covers.
cp "$LED" "$T/led-nogrounds.tsv"
printf 'convenient\t2026-08-22\tDESIGN.md §5 rule 17\t—\n' >>"$T/led-nogrounds.tsv"
is 'an era row one column short of the full width resolves nothing' \
   "$(era_current "$T/led-nogrounds.tsv")" ''
# An unnamed era. This asserts the OUTCOME — nothing resolves — and not a branch: the
# reader has no name check, because an empty name prints an empty line and every caller
# reads that as no era. Kept because the outcome is what gate-p5 depends on.
cp "$LED" "$T/led-unnamed.tsv"
printf '\t2026-08-22\tDESIGN.md §5 rule 17\t—\tan era with no name\n' >>"$T/led-unnamed.tsv"
is 'an unnamed era resolves nothing' "$(era_current "$T/led-unnamed.tsv")" ''
# 5. A trailing blank line is formatting, not a malformed era. Without this the guard
#    would fire on every ledger a text editor had saved.
is 'a trailing blank line does not unresolve the era' \
   "$(printf '\n' >>"$LED"; era_current "$LED")" "$ERA"

echo "-- era_current scope: an era opens for the hosts whose instrument changed (#200) --"
# 5a. An arm64-scoped era is arm64's current era and NOT amd64's. The amd64 half is the one
#     the ruling exists for: opening arm64's era must not hand every amd64 host a BASELINE.
SC="$T/led-scope.tsv"
cp "$LED" "$SC"
printf 'armera\t2026-10-28\tDESIGN.md §5 rule 17\t—\tarm64 instrument changed\tarm64\n' >>"$SC"
is 'an arm64-scoped era is arm64'"'"'s current era' "$(era_current "$SC" arm64)" armera
is 'an arm64-scoped era is not amd64'"'"'s: amd64 keeps the era before it' "$(era_current "$SC" amd64)" "$ERA"
is 'an unscoped row is every arch'"'"'s era' "$(era_current "$LED" arm64)" "$ERA"
# 5b. A caller that forgets ARCH resolves nothing once any row is scoped.
is 'an empty ARCH resolves nothing beside a scoped row' "$(era_current "$SC")" ''
# 5c. The guard holds per scope: a malformed arm64 row unresolves arm64 without falling
#     back, and leaves amd64 untouched.
cp "$SC" "$T/led-scope-bad.tsv"
printf 'armbad\t2026-10-28\t\t—\tno amendment\tarm64\n' >>"$T/led-scope-bad.tsv"
is 'a malformed arm64 era resolves nothing for arm64, and does not fall back' "$(era_current "$T/led-scope-bad.tsv" arm64)" ''
is 'a malformed arm64 era leaves amd64'"'"'s era alone' "$(era_current "$T/led-scope-bad.tsv" amd64)" "$ERA"
# 5d. A scope this reader does not know is everyone'"'"'s row and nobody'"'"'s era: a typo can
#     neither drop out of every scope nor open an era fleet-wide.
cp "$SC" "$T/led-scope-typo.tsv"
printf 'typoera\t2026-10-28\tDESIGN.md §5 rule 17\t—\ta typo in the scope\tarm\n' >>"$T/led-scope-typo.tsv"
is 'an unknown scope resolves nothing for arm64' "$(era_current "$T/led-scope-typo.tsv" arm64)" ''
is 'an unknown scope resolves nothing for amd64' "$(era_current "$T/led-scope-typo.tsv" amd64)" ''
# 5e. The shipped ledger, read as the gates read it.
is 'the shipped ledger: amd64 is in famaxx86' "$(era_current scripts/measurement-eras.tsv amd64)" famaxx86
is 'the shipped ledger: arm64 is in fomax' "$(era_current scripts/measurement-eras.tsv arm64)" fomax
era_provisional scripts/measurement-eras.tsv famax && no 'famax read provisional after its transition archive landed' || ok 'famax is closed: its both-arms transition archive landed with its registrations'
era_provisional scripts/measurement-eras.tsv fomax && no 'fomax still reads provisional after its founding pair landed' || ok 'fomax is closed: its founding pair r1b + r2 landed 2026-12-21 (#210)'
era_provisional scripts/measurement-eras.tsv famaxx86 && no 'famaxx86 read provisional after its transition archive landed' || ok 'famaxx86 is closed: its both-arms transition archive landed with its registrations'
# 5f. float64's own ledger (#193, Scott 2026-10-29): separate files, so neither element's
#     state can reach the other.
is 'the float64 ledger: amd64 is in f64init' "$(era_current scripts/measurement-eras-f64.tsv amd64)" f64init
is 'the float64 ledger: arm64 is in fomax64' "$(era_current scripts/measurement-eras-f64.tsv arm64)" fomax64
era_provisional scripts/measurement-eras-f64.tsv f64init && no 'f64init read provisional after its founding pair landed' || ok 'f64init is closed: its founding pair landed with its registry rows (#193, archive/p5-f64/)'
is 'reg_file at float32 names the float32 registry' "$(KEEL_ELEM=f32 reg_file judged-runs)" judged-runs.tsv
is 'reg_file unset is float32' "$(unset KEEL_ELEM; reg_file judged-runs)" judged-runs.tsv
is 'reg_file at float64 names the float64 registry' "$(KEEL_ELEM=f64 reg_file judged-runs)" judged-runs-f64.tsv
is 'every float64 registry row is in a float64 era (measurement-eras-f64.tsv), none in a float32 era' "$(awk -F'\t' 'FILENAME ~ /eras/ { if (!/^#/ && NF) e[$1]; next } FNR == 1 { c = (FILENAME ~ /judged/) ? 2 : 3 } !/^#/ && NF && !($c in e)' scripts/measurement-eras-f64.tsv scripts/judged-runs-f64.tsv scripts/host-baselines-f64.tsv | wc -l | tr -d ' ')" 0

echo "-- era_provisional: a disclosure about the archive, never a permission --"
# 6. `—` and empty both mean the both-arms transition archive has not landed. The empty
#    case gets its own ledger because it is a separate branch of the reader, and testing
#    only the em-dash let a mutant that dropped the empty check survive: `—` is a
#    convention and a blank cell is what a hand-edited tsv actually produces.
era_provisional "$LED" "$ERA" && ok 'an em-dash archive column reads provisional' || no 'provisional was missed'
era_provisional "$LED" "$OLD" && no 'a landed archive read provisional' || ok 'a landed archive is not provisional'
cp "$LED" "$T/led-blank.tsv"
printf 'blankarch\t2026-08-22\tDESIGN.md §5 rule 17\t\tan empty cell, not an em-dash\n' >>"$T/led-blank.tsv"
era_provisional "$T/led-blank.tsv" blankarch && ok 'an empty archive column reads provisional too' || no 'an empty archive column read as landed'
# 7. An era the ledger does not carry is not reported provisional. That is not a claim
#    it is closed: era_current is what decides whether an era exists, and gate-p5 calls
#    these two in that order. Recorded because the pair reads like one question.
era_provisional "$LED" nosucherathing && no 'an unknown era read provisional' || ok 'an unknown era is not reported provisional (era_current decides existence)'

echo "-- baseline_lookup: a row, the wrong row, the wrong ERA, and every way there is none --"
# 8. The registered case, which a healthy gate-p5 run cannot reach at all.
is 'a registered host x criterion x era returns its row' \
   "$(baseline_lookup "$REG" "$CPU" share/Sgemm "$ERA" | cut -f4)" '39.4'
# 9. Keyed on all three columns: one host's registration must not answer for another's
#    criterion, or a bar derived for Sgemm would silently govern Strsm.
is 'the same host, an unregistered criterion, is not registered' \
   "$(baseline_lookup "$REG" "$CPU" share/Ssymm2 "$ERA")" ''
is 'a different host, a registered criterion, is not registered' \
   "$(baseline_lookup "$REG" 'AMD EPYC 9R45' share/Sgemm "$ERA")" ''
# 10. THE ERA SCOPING, which is the whole of the 2026-08-21 amendment. This host HAS a
#     Strsm baseline — measured under free placement. Under the pinned instrument it must
#     not be found, because applying it would compare a pinned reading against a free
#     reference and book the difference as this host's drift.
is "a baseline from another era does not govern this era's reading" \
   "$(baseline_lookup "$REG" "$CPU" share/Strsm "$ERA")" ''
is 'and it is still findable in its own era, so the row was not merely unreadable' \
   "$(baseline_lookup "$REG" "$CPU" share/Strsm "$OLD" | cut -f4)" '7.1'
# 11. An unresolved era registers nobody. Fail-closed, matching gate-p5's own FAIL: with
#     no era there is no scope, and a bar applied out of scope is worse than no bar. The
#     second assertion is the one with teeth: an era-less registry row is exactly what an
#     unresolved era would otherwise MATCH, so the guard is what stops "" from being a
#     scope of its own. Verified by mutation — deleting the guard survived until this row
#     existed (§5 rule 12: an unkillable mutant is stated inside the number).
is 'an empty era argument registers nobody' \
   "$(baseline_lookup "$REG" "$CPU" share/Sgemm '')" ''
is 'an empty era does not match an era-less registry row either' \
   "$(baseline_lookup "$REG" "$CPU" share/Sgemm2 '')" ''
# 12. The header is data-shaped and must never answer. It has eight fields and would
#     otherwise register a host called "cpu_model" — harmless, until someone greps the
#     candidate file for a row count and gets one more than was landed.
is 'the header row is not a registration' \
   "$(baseline_lookup "$REG" cpu_model criterion era)" ''
is 'a comment line is not a registration' \
   "$(baseline_lookup "$REG" '# a comment line, which is not a row' share/Sgemm "$ERA")" ''
# 13. A short row is NOT a registration. This is the fail-closed direction on purpose:
#     a row missing its grounds is missing its provenance, and provenance is the row.
#     Registering it would put a bar in force with no recorded reason for existing.
is 'a row short of its provenance columns does not register' \
   "$(baseline_lookup "$REG" "$CPU" share/Ssymm "$ERA")" ''
is 'a row one column short of the full width does not register either' \
   "$(baseline_lookup "$REG" "$CPU" share/Sgemm3 "$ERA")" ''
# 14. An absent registry and an absent row are one answer by design (see the function).
is 'a missing registry file registers nobody' \
   "$(baseline_lookup "$T/nope.tsv" "$CPU" share/Sgemm "$ERA")" ''
is 'an empty registry registers nobody' \
   "$(: >"$T/empty.tsv"; baseline_lookup "$T/empty.tsv" "$CPU" share/Sgemm "$ERA")" ''
# 15. Exact key, not substring: gate-p5 matches README rows by substring because those
#     are abbreviated by hand, but the registry key is the probe string verbatim. A
#     prefix answering for the whole would let one CPU generation inherit another's bar.
is 'a prefix of a registered model does not inherit its bar' \
   "$(baseline_lookup "$REG" 'Intel(R) Xeon(R) Platinum 8124M' share/Sgemm "$ERA")" ''

echo "-- baseline_spent: newness against an unmet obligation, from TRACKED state --"
WIT="$T/judged.tsv"
{
  printf '# a comment line, which is not a row\n'
  printf 'cpu_model\tera\trev\tas_of\thost\tarchive\n'
} >"$WIT"
# 16. Nothing witnessed at all: the genuinely-new case, the only one BASELINE is for.
baseline_spent "$WIT" "$CPU" "$ERA" && no 'an empty index claims a prior judgment' || ok 'an empty index is newness'
baseline_spent "$T/nope.tsv" "$CPU" "$ERA" && no 'a missing index claims a prior judgment' || ok 'a missing index is newness'
# 17. A landed row IS a prior judgment. This is the line that spends the exemption, and
#     unlike its predecessor it says so in tracked state rather than in gitignored
#     build/ output, which read right only on the operator's machine (#114).
printf '%s\t%s\t5ec5fea\t2026-08-21\tkeel-skx\tbuild/bench-gate-p5-5ec5fea-keel-skx-3.txt\n' "$CPU" "$ERA" >>"$WIT"
baseline_spent "$WIT" "$CPU" "$ERA" && ok 'a witness row spends BASELINE' || no 'a witness row was missed'
# 18. PER ERA. The same silicon judged in the previous era has NOT spent this era's
#     BASELINE — that is what makes an instrument change render BASELINE fleet-wide once
#     instead of convicting every host of an unmet registration it could not have met.
baseline_spent "$WIT" "$CPU" "$OLD" && no "an era's witness spent another era's BASELINE" || ok 'the witness is per era'
# 18b. PER CRITERION'S BIRTHDAY (#169). The witness row above is dated 2026-08-21. A criterion
#     introduced AFTER that date cannot have been registered by it, so it must not read as an
#     unmet obligation: without this, adding any new registry-governed criterion to a live era
#     resolved `owing` -> FAIL on every already-registered host in the fleet. Four directions,
#     because three of them are the ways the guard could be wrong rather than absent.
baseline_spent "$WIT" "$CPU" "$ERA" '2026-10-01' && no 'a witness predating the criterion spent its BASELINE' || ok 'a criterion newer than the witness is not owed'
baseline_spent "$WIT" "$CPU" "$ERA" '2026-08-01' && ok 'a witness LATER than the criterion still spends it' || no 'the birthday guard excused a genuine obligation'
baseline_spent "$WIT" "$CPU" "$ERA" '2026-08-21' && ok 'same-day registration spends it (the bound is strict)' || no 'an equal date was treated as older'
baseline_spent "$WIT" "$CPU" "$ERA" && ok 'omitting the date is byte-identical to the old behaviour' || no 'the optional argument changed the default'
#     FAIL-CLOSED on a date this cannot read: the loose direction would be a permanent
#     exemption from registration, and `new` is green-compatible where `owing` is a FAIL.
printf '%s\t%s\tdeadbee\tnot-a-date\tkeel-skx\tbuild/x.txt\n' 'Malformed-Date-CPU' "$ERA" >>"$WIT"
baseline_spent "$WIT" 'Malformed-Date-CPU' "$ERA" '2026-10-01' && ok 'a malformed as_of still spends BASELINE (fail-closed)' || no 'an unreadable date bought an exemption'
# 19. THE RENAME LOOPHOLE, closed by keying on the CPU model rather than the hostname —
#     the one deviation from the ruling's wording, recorded in judged-runs.tsv. Driven by
#     MOVING THE HOST COLUMN and showing the answer does not move: the row above was
#     witnessed by keel-skx, and a fleet that has renamed that machine still finds its
#     silicon spent. What this proves is that column 5 is provenance and not a key; it
#     cannot prove more than that, because the hostname is not an argument to the function
#     at all — which is the point, and is why re-asserting case 17 under a new label (the
#     first version of this case) proved nothing.
sed 's/keel-skx/keel-skx-renamed/' "$WIT" >"$T/judged-renamed.tsv"
is 'the witnessed hostname really did change in the fixture' \
   "$(awk -F'\t' '$1 != "cpu_model" && !/^#/ {print $5; exit}' "$T/judged-renamed.tsv")" 'keel-skx-renamed'
baseline_spent "$T/judged-renamed.tsv" "$CPU" "$ERA" && ok 'the same silicon under a renamed host is still spent (the key is the model)' || no 'a rename reopened the exemption'
# 20. Per silicon, not per fleet: one model's history must not spend another's exemption.
baseline_spent "$WIT" 'AMD EPYC 9R45' "$ERA" && no "another model's witness counted as this one's" || ok 'the witness is per CPU model'
# 21. Exact key here too, for the reason case 15 gives.
baseline_spent "$WIT" 'Intel(R) Xeon(R) Platinum 8124M' "$ERA" && no 'a model prefix spent a witness' || ok 'a model prefix does not spend a witness'
# 22. A short witness row does not spend. Same fail-closed direction as case 13: a row
#     missing its provenance is missing the archive the judgment is recomputable from,
#     and convicting a host on an unverifiable witness is the worse of the two errors.
printf 'AMD EPYC 9R14\t%s\tdeadbee\n' "$ERA" >>"$WIT"
baseline_spent "$WIT" 'AMD EPYC 9R14' "$ERA" && no 'a short witness row spent BASELINE' || ok 'a short witness row does not spend'
# 23. The header must not answer, or a host called "cpu_model" would arrive pre-spent.
baseline_spent "$WIT" cpu_model era && no 'the header row spent BASELINE' || ok 'the header row is not a witness'
# 24. An unreadable CPU model spends nothing. gate-p5 renders that host `unmeasured`
#     before it reaches here (no key, so no bar); this is the accessor agreeing rather
#     than guessing. An unresolved era likewise. Both are tested against an index that
#     CONTAINS the row an empty key would otherwise match — a full-width witness row with
#     an empty cpu_model, and another with an empty era. Without those two rows the empty
#     keys match nothing by luck, the guard is untestable, and deleting it survives; which
#     is what the first pass measured.
printf '\t%s\tdeadbee\t2026-08-21\tkeel-nameless\tbuild/b.txt\n' "$ERA" >>"$WIT"
printf 'AMD EPYC 9R45\t\tdeadbee\t2026-08-21\tkeel-eraless\tbuild/c.txt\n' >>"$WIT"
baseline_spent "$WIT" '' "$ERA" && no 'an empty CPU model spent BASELINE' || ok 'an empty CPU model spends nothing, even against an empty-keyed row'
baseline_spent "$WIT" 'AMD EPYC 9R45' '' && no 'an empty era spent BASELINE' || ok 'an empty era spends nothing, even against an era-less row'

echo "-- baseline_candidate: what the gate proposes, and what it must never write --"
CAND="$T/out/cand.tsv"
baseline_candidate "$CAND" "$CPU" share/Sgemm "$ERA" 39.4 'SINGLE DRAW' build/z.txt 2026-08-21 'grounds'
baseline_candidate "$CAND" "$CPU" share/Ssyrk "$ERA" 39.7 'SINGLE DRAW' build/z.txt 2026-08-21 'grounds'
# 25. Created with its parent directory, since build/ may not exist on a first run.
is 'the candidate file is created under a directory that did not exist' \
   "$([[ -s "$CAND" ]] && echo yes)" 'yes'
# 26. Appends rather than truncates: a fleet proposes one row per host x criterion, and
#     a candidate file holding only the last of them would send a reviewer to re-derive
#     the rest — which is precisely the re-derivation a fully formed row exists to avoid.
is 'two proposals both survive' "$(grep -c "^$CPU" "$CAND")" '2'
# 27. Exactly eight tab-separated fields, so a landed row is a paste and not a repair.
is "a candidate row has the registry's eight columns" \
   "$(awk -F'\t' '!/^#/ {print NF; exit}' "$CAND")" '8'
# 28. And it round-trips through the reader that will judge it, which is the only
#     definition of "fully formed" that matters: paste it in, and the bar exists.
is 'a proposed row reads back as a registration' \
   "$(baseline_lookup "$CAND" "$CPU" share/Ssyrk "$ERA" | cut -f4)" '39.7'
# 29. The SECOND row a BASELINE rendering proposes, into a second file: the witness that
#     spends it. Variadic on purpose — the two rows have different widths, and the pair
#     is what a reviewed commit lands. It round-trips through baseline_spent for the same
#     reason the baseline round-trips through baseline_lookup.
WCAND="$T/out/wit.tsv"
baseline_candidate "$WCAND" "$CPU" "$ERA" deadbee 2026-08-21 keel-skx build/a.txt
is "a candidate witness row has the index's six columns" \
   "$(awk -F'\t' '!/^#/ {print NF; exit}' "$WCAND")" '6'
baseline_spent "$WCAND" "$CPU" "$ERA" && ok 'a proposed witness row reads back as a witness' || no 'the proposed witness does not round-trip'
# 30. THE BOUNDARY, checked and not merely asserted: nothing above touched the tracked
#     files. An instrument that mints the reference it will judge against has certified
#     itself, so this is the one property whose violation is not a wrong number but a
#     wrong constitution. Both tracked artifacts, because the witness is now half of the
#     decision and a gate that could write it could spend its own exemption.
#
#     UNCHANGED, NOT EMPTY (repaired 2026-08-28). This case used to assert that both
#     tracked files hold zero data rows, using emptiness as a proxy for not-written. The
#     proxy held only while the registry was unpopulated. f0e9e0b landed three reviewed
#     baseline rows and one witness row — the registration this whole class exists to
#     serve — the control failed, and gate-p5 fail-closed on every bar, so the first
#     BASELINE-REGISTERED verdicts were never computed. A legitimate registration read
#     exactly like this script writing to the tree. The property was always *unchanged*,
#     and only a before/after comparison can state it; the same shape, for the same
#     reason, as exercise-baseline.sh's P4BEFORE.
is 'the tracked registry was not written' "$(cksum <scripts/host-baselines.tsv)" "$REG_BEFORE"
is 'the tracked witness index was not written' "$(cksum <scripts/judged-runs.tsv)" "$WIT_BEFORE"
# 31. And the shipped ledger resolves, which is the one case above that is about THIS
#     tree rather than a fixture: gate-p5 FAILs when it does not, so a malformed ledger
#     should be caught by `make lint` on every push and not by a $24/hr fleet.
is 'the shipped era ledger resolves an era' \
   "$([[ -n "$(era_current scripts/measurement-eras.tsv amd64)" && -n "$(era_current scripts/measurement-eras.tsv arm64)" ]] && echo yes)" 'yes'

echo "-- baseline_state: the classifier both criteria of the class now share (#119) --"
# The six states in one place, because #119 gave the RATIO criteria the per-host admission
# only the share criterion had, and the way two criteria stay one class is one classifier.
# ARM is the `new` fixture on purpose: arm64 is what #119 blocks, and every c7g is outside
# every current bar's derivation set by construction.
CEILD='AMD EPYC 9R14|AMD EPYC 9R45'
ARM='ARM Neoverse-V2'
# 32. Fail-closed first: no key, no bar. Argued at the call site as unreachable (a host
#     that cannot answer a probe produced no rows), so it is driven here instead.
is 'an unreadable CPU model resolves to nokey' \
   "$(baseline_state "$REG" "$WIT" '' share/Sgemm "$ERA" "$CEILD")" 'nokey'
# 33. In the derivation list: the artifact does not predate this host, so the fleet bar
#     stands. Substring, and the suffix case is the one that must not flip governance.
is 'a model in the derivation set is fleet-governed' \
   "$(baseline_state "$REG" "$WIT" 'AMD EPYC 9R45' share/Ssyrk "$ERA" "$CEILD")" 'fleet'
is 'a probe string with a suffix stays in the derivation set' \
   "$(baseline_state "$REG" "$WIT" 'AMD EPYC 9R45 96-Core Processor' share/Ssyrk "$ERA" "$CEILD")" 'fleet'
# 34. Both artifacts claiming one host is reported, never resolved by precedence. The
#     registry fixture carries a 9R14 row for exactly this.
is 'a host claimed by both the derivation set and the registry is a conflict' \
   "$(baseline_state "$REG" "$WIT" 'AMD EPYC 9R14' share/Sgemm "$ERA" "$CEILD")" 'conflict'
# 35. THE #177 FINDING, as a fixture rather than a claim: one host, one era, one routine, two
#     keys that differ ONLY in the microkernel, and they must resolve independently. The
#     registered `share/2x32/avx512/Sgemm` row governs a reading dispatched on 2x32/avx512 and
#     must NOT govern one dispatched on 3x24/neon. Driven in both directions, because a lookup
#     with the shape dropped would pass the first arm and fail only the second, and a lookup
#     matching on a PREFIX would pass both while still carrying a bar across kernels.
#
#     IT REPLACES THE #119 FINDING, which was the same shape of defect one criterion over: two
#     derivation lists differing by one model, driven on both criterion keys because a shared
#     list would have handed keel-skx a BASELINE for a bar it helped set. That criterion is
#     retired (#177), so its fixture is retired with it rather than kept passing over a key no
#     gate forms -- a grandfathered example does not prove a rule works.
#
#     THE MUTANT THESE ARMS KILL, driven rather than reasoned (2026-10-05): baseline_lookup's
#     `$2 == k` weakened to compare only the text after the last slash finds the 2x32/avx512
#     row for a 3x24/neon reading, and arm 2 goes red. What they do NOT kill, stated inside the
#     number (§5 rule 12): weakening `==` to `index($2, k)` survives, and not because the
#     property is unwatched -- a shaped key is LONGER than a shape-blind row, so it can never
#     be that row's substring, and the mutant is inert on these inputs rather than undetected.
#     The gate-side half of the same property is case 36's first arm.
is 'a shape-keyed row governs a reading on that shape' \
   "$(baseline_state "$REG" "$WIT" "$CPU" share/2x32/avx512/Sgemm "$ERA" "$CEILD")" 'registered'
is 'and the SAME routine on a DIFFERENT microkernel does not find it' \
   "$(baseline_state "$REG" "$WIT" "$CPU" share/3x24/neon/Sgemm "$ERA" "$CEILD")" 'owing'
# 35b. The superseded shape-blind key still resolves to its OWN row, which is what makes the
#      two key spaces disjoint rather than one key with an optional suffix. No live run can mix
#      them, and the era is why: every shape-blind row sits in an era that has closed (#177).
is 'the superseded shape-blind key resolves to its own row and not to the shaped one' \
   "$(baseline_state "$REG" "$WIT" "$CPU" share/Sgemm "$ERA" "$CEILD")" 'registered'
# 36. And the shipped gate really does hand it the shaped key -- a check about THIS tree, like
#     case 31, because the fixture above proves the classifier and says nothing about what
#     gate-p5 passes in. Three structural facts and no values: a control that has to be edited
#     the day a bar is typed is a trap, so nothing here reads CEIL_FRACTION.
is 'the shipped gate keys its judged criterion on the dispatched microkernel' \
   "$(/usr/bin/grep -c 'BCRIT="share/\$HOST_KERN/\$r"' scripts/gate-p5.sh)" '1'
is 'the retired ratio criterion is gone from the shipped gate, not emptied' \
   "$(/usr/bin/grep -c '^SCALE_DERIVED_FROM=\|^STRSM_FLOOR=\|^STRSM_MARGIN=\|^P5_MEASURED=' scripts/gate-p5.sh)" '0'
is 'and Strsm is in the judged class it was moved into' \
   "$(/usr/bin/grep -c '^P5_JUDGED=.*Strsm' scripts/gate-p5.sh)" '1'
# 36b. THE DERIVATION SET IS SINGLE-ISA, which is the fact #155 ruling 2 now rests on here: 42.8
#      was typed from eight NEON rows, so an amd64 model left in CEIL_DERIVED_FROM would hand
#      AVX-512 silicon a threshold no AVX-512 row set. Asserted as "names no amd64 model" rather
#      than as the arm64 string, so it keeps meaning the same thing when a third Graviton part
#      joins -- and it reads the VALUE, not the constant's name, because the hazard is a model
#      slipping back in beside the two that belong.
is 'the shipped share derivation set names no amd64 model' \
   "$(/usr/bin/sed -n 's/^CEIL_DERIVED_FROM="\(.*\)"$/\1/p' scripts/gate-p5.sh | /usr/bin/grep -cE 'EPYC|Xeon|AMD|Intel')" '0'
is 'and it does name both Graviton models the bar was derived on' \
   "$(/usr/bin/sed -n 's/^CEIL_DERIVED_FROM="\(.*\)"$/\1/p' scripts/gate-p5.sh | /usr/bin/grep -cE '^Neoverse-V1\|Neoverse-V2$')" '1'
# 36c. #178's STRUCTURAL GUARANTEE: witness_once is the ONLY writer of HOST_BASE, so a host
#      that rendered BASELINE cannot have failed to propose its witness row. Asserted this way
#      rather than as a count of BASELINE-rendering arms, deliberately: the arm count is a
#      maintenance trap that reddens when a fourth arm is added CORRECTLY, whereas single-writer
#      holds for any number of arms and is exactly the property the invariant rests on. Comment
#      lines are excluded, because one of them quotes the old code it replaced.
is 'witness_once is the single writer of HOST_BASE (#178)' \
   "$(/usr/bin/grep -c '^[^#]*HOST_BASE=1' scripts/gate-p5.sh)" '1'
is 'and that one assignment is inside witness_once' \
   "$(/usr/bin/awk '/^witness_once\(\) \{/,/^\}/' scripts/gate-p5.sh | /usr/bin/grep -c '^[^#]*HOST_BASE=1')" '1'
# 36d. And the runtime self-check that observes the EMITTED file is still wired. It is the half
#      of #178 that catches an arm which calls witness_once after something already set the
#      guard -- a thing no grep over call sites can see. Keyed to the function it calls, not to
#      its message, so rewording the sentence does not silently disarm it.
is 'the gate self-checks that a BASELINE host proposed its witness (#178)' \
   "$(/usr/bin/grep -c 'baseline_spent "\$WITNESS_CANDIDATES"' scripts/gate-p5.sh)" '1'
# 36e. #178's SECOND half: gate-p3 now PROPOSES a candidate row. It printed "RECORDED as its
#      candidate baseline" with zero baseline_candidate calls until 2026-10-07, so both eras'
#      peak/* rows were hand-read -- the shortcut §5 rule 17(b) forbids an instrument from
#      taking. Three facts, each about THIS tree, because the emission itself is exercised under
#      KEEL_REPLAY against archive/witness/p3-arm64-corpus-0b6b649.tar.gz and that is a session
#      act with no standing harness; what a standing control CAN hold is that the call and the
#      state it needs did not quietly disappear.
is 'gate-p3 proposes exactly one candidate row (#178)' \
   "$(/usr/bin/grep -c 'baseline_candidate "\$P3_BASELINE_CANDIDATES"' scripts/gate-p3.sh)" '1'
is 'and it declares the candidates path that call writes to' \
   "$(/usr/bin/grep -c '^P3_BASELINE_CANDIDATES=' scripts/gate-p3.sh)" '1'
# 36f. The source column needs a path only gate-p4 knows (it names the delegated log), so the
#      export is load-bearing: without it gate-p3 cites a temp path or invents one, and a
#      "fully formed candidate row" stops handing a reviewer the evidence. Checked at BOTH ends,
#      because either half alone is silent -- an export nobody reads, or a read nobody exports.
is 'gate-p4 exports the delegated log path (#178)' \
   "$(/usr/bin/grep -c '^export KEEL_P3_LOG=' scripts/gate-p4.sh)" '1'
is 'and gate-p3 reads it with a fallback, so set -u cannot abort a judged chain' \
   "$(/usr/bin/grep -c '^P3_SELF_LOG="\${KEEL_P3_LOG:-' scripts/gate-p3.sh)" '1'
echo "-- readme-archives.tsv: the README's sample provenance (#165) --"
# 36g. THE MANIFEST ROTS SILENTLY OR NOT AT ALL. Its whole purpose is that a reader can resolve a
#      published cell to the file it was reduced from, so a path that stops existing or stops
#      being tracked turns the manifest into decoration. gate-docs already checks host-baselines'
#      source paths; this is the same check for the artifact added by #165, driven here because
#      gate-p5 runs this file and nothing runs a docs-only sweep on every push.
MAN=scripts/readme-archives.tsv
is 'every manifest path exists and is tracked, float64 manifest included (#203)' \
   "$(awk -F'\t' '!/^#/ && $1!="cpu_model" && NF>=5 {print $4"\n"$5}' "$MAN" scripts/readme-archives-f64.tsv | sort -u \
      | while read -r f; do git ls-files --error-unmatch "$f" >/dev/null 2>&1 || echo BAD; done | grep -c BAD)" '0'
# 36h. A (cpu, era) whose only rows are `superseded` would publish nothing while looking
#      provisioned. Asserted as a count of offending keys so the message names the real failure
#      rather than the first one found.
is 'no (cpu, era) is left with only superseded takes' \
   "$(awk -F'\t' '!/^#/ && $1!="cpu_model" && NF>=6 { k=$1"|"$2; n[k]++; if ($6=="canonical") c[k]++ }
                  END { bad=0; for (k in n) if (!(k in c)) bad++; print bad }' "$MAN")" '0'
# 36h-bis. AND THE KEY ITSELF MUST NOT VANISH. 36h counts keys that HAVE rows but none canonical,
#      which cannot see a (cpu, era) that disappeared from the manifest altogether -- the quiet
#      direction. Found by driving 36h with the wrong mutation: deleting both Neoverse-V1/ceil8
#      rows left 36h GREEN, because a key with no rows is in neither tally. A count of distinct
#      canonical keys closes it, and 5 is the published fleet: 3 amd64 at pinned8 plus 2 arm64 at
#      ceil8. It moves when a host is added or an era regenerates, which is a reviewed act.
#
#      RE-KEYED TO THE PUBLISHED ERA, 2026-10-10. It first asserted a bare count of distinct
#      canonical keys, which was 5 while ceil8 held arm64 only. The amd64 ceil8 campaign took it
#      to 8 -- five published keys plus three HISTORICAL pinned8 amd64 keys -- so a total would
#      conflate "what the README publishes" with "what the manifest remembers", and would drift
#      upward on every era boundary forever. The published era is the invariant worth holding:
#      all five hosts in the block must have a canonical row in the era the caption names.
is 'every host the README publishes has a canonical row in the published era' \
   "$(awk -F'\t' '!/^#/ && $1!="cpu_model" && NF>=6 && $6=="canonical" && $2=="ceil8" {print $1}' "$MAN" | sort -u | grep -c .)" '5'
# 36i. And the superseded takes must stay NAMED. Dropping those rows would restore exactly the
#      ambiguity the manifest closes -- era pinned8 archived two sample sets per host at 6ba6566
#      differing only in a timestamp, and the wrong one was reached for on 2026-10-09.
is 'the superseded pinned8 take is still listed rather than deleted' \
   "$(awk -F'\t' '!/^#/ && $2=="pinned8" && $6=="superseded"' "$MAN" | grep -c .)" '3'
# 36j. #165's REFERENCE INTERVAL is manifest-driven, and all five published hosts resolve. It was
#      a hardcoded `case` with three amd64 arms naming era pinned8 -- so Neoverse matched nothing,
#      REFCSV stayed empty, and every arm64 row fell back to the README_TOL centre band while
#      criterion 9's own message claimed to overlap two estimators. Visible in the judged logs as
#      `ref CI [, ]`. Asserted as a COUNT OF HOSTS THAT RESOLVE rather than by calling the gate's
#      function, because this file does not source gate-p5; the predicate is the manifest query
#      and that is what is checked.
is 'all five published hosts resolve a reference-interval corpus' \
   "$(awk -F'\t' -v e=ceil8 '!/^#/ && $1!="cpu_model" && NF>=6 && $2==e && $6=="canonical" {print $1}' \
      scripts/readme-archives.tsv | sort -u | grep -c .)" '5'
is 'and the six float64 hosts resolve two canonical f64init archives each (#203)' \
   "$(awk -F'\t' '!/^#/ && NF>=6 && $2=="f64init" && $6=="canonical" {n[$1]++} END {for (k in n) if (n[k]==2) g++; print g+0}' \
      scripts/readme-archives-f64.tsv)" '6'
is 'and each resolves exactly two canonical archives' \
   "$(awk -F'\t' -v e=ceil8 '!/^#/ && $1!="cpu_model" && NF>=6 && $2==e && $6=="canonical" {n[$1]++}
       END {bad=0; for (k in n) if (n[k]!=2) bad++; print bad}' scripts/readme-archives.tsv)" '0'
# 36k. And the gate reads the manifest rather than a list. Keyed to the awk field test, not to the
#      comment above it, so rewording does not disarm it.
is 'gate-p5 sources the reference corpus from the manifest (#165)' \
   "$(/usr/bin/grep -c '^README_ARCHIVES="scripts/$(reg_file readme-archives)"$' scripts/gate-p5.sh)" '1'
is 'and no hardcoded pinned8 archive list survives in readme_ref_archives' \
   "$(/usr/bin/awk '/^readme_ref_archives\(\)/,/^}/' scripts/gate-p5.sh | /usr/bin/grep -c 'archive/pinned8/bench-gate-p5')" '0'
# 36l. THE PUBLISHED ARTIFACT, not the generator: every rate row carries an interval and its point
#      lies inside it. This is the property #165 existed for, and it is asserted on README.md
#      because that is what a reader checks -- a generator that is correct and a block that was
#      last written by an older generator are the same defect to them. RED before 2026-10-11: the
#      point was a median of per-run medians and the interval was absent, so 5 rows printed no CI
#      at all and 4 of the other 40 published a point outside the pooled bracket.
is 'every published rate row carries a CI and its point lies inside it (#165)' \
   "$(/usr/bin/awk -F'|' '/^\|/ {
        for (i = 2; i <= 6; i++) gsub(/^ +| +$/, "", $i)
        if ($2 == "CPU" || $2 ~ /^-+$/) next
        if (match($6, /CI \[[0-9.]+, [0-9.]+\]/) == 0) { noci++; next }
        t = substr($6, RSTART + 4, RLENGTH - 4); gsub(/\[|\]/, "", t); split(t, b, ", ")
        if ($5 + 0 < b[1] + 0 || $5 + 0 > b[2] + 0) out++ }
      END {printf "%d outside, %d uninterval", out+0, noci+0}' README.md)" '0 outside, 0 uninterval'
# 36m. And the estimator feeding it is self-consistent at the source. Not a row count: a new
#      archive legitimately changes that, and a census that reds on honest growth gets weakened
#      the first time it fires. The invariants are that the bracket contains its own median and
#      that nothing published as `pooled` is in fact a single draw.
is 'the pooled estimator brackets its own median, and no row is a lone draw' \
   "$({ bash scripts/readme-pooled.sh; KEEL_ELEM=f64 bash scripts/readme-pooled.sh; } | /usr/bin/awk -F'\t' '
        {n++; if ($3+0 < $4+0 || $3+0 > $5+0) bad++; if ($6+0 < 2) few++}
        END {printf "%s, %d unbracketed, %d singletons", (n > 0 ? "rows" : "EMPTY"), bad+0, few+0}')" \
   'rows, 0 unbracketed, 0 singletons'
# 36n. The two fail-closed guards, keyed to their mechanism rather than their wording. Without
#      these the generator would publish a log-derived table when the manifest went unreadable --
#      i.e. would silently revert the re-basing while the caption still claimed a pooled estimator.
is 'an unbuildable pooled table aborts the generation' \
   "$(/usr/bin/awk '/^POOLED=/,/^fi$/' scripts/readme-numbers.sh | /usr/bin/grep -c 'die ')" '1'
is 'and a cell the manifest does not cover aborts rather than defaulting' \
   "$(/usr/bin/awk '/^  function pget\(/,/^  }/' scripts/readme-numbers.sh | /usr/bin/grep -c 'exit 4')" '1'
# 36o. No published figure may be log-derived any more. med() is retained as a presence predicate
#      (does this host appear in these logs at all), so the test is that its result reaches no
#      printf -- the dead stores est()/an/bn8/cn/c8/p8 were deleted for exactly this reason, and
#      a future edit that re-wires one into a row is what this catches.
is 'the deleted log-derived stores stay deleted' \
   "$(/usr/bin/sed 's/#.*$//' scripts/readme-numbers.sh \
      | /usr/bin/grep -cE '(^|[^A-Za-z0-9_])(est\(|an = MEDN|bn8|cn = MEDN|c8 =|p8 =)')" '0'
# 36p. The judged L1 tier: n=1048576 only on both arches (#179 amd64, 2026-10-21; #202 arm64,
#      2026-10-31). The smaller tiers spread up to 70.7% (amd64) and 15.14% (Neoverse-V3) between runs.
#      Keyed to each arch branch's own assignment, so moving the line between branches reds it.
is 'arm64 judges n=1048576 only, as amd64 does (#202, ruled 2026-10-31)' \
   "$(/usr/bin/awk '/^  arm64\)/,/;;/' scripts/gate-p5.sh | /usr/bin/grep -c 'P5_L1_JUDGED="1048576"')" '1'
is 'amd64 judges n=1048576 only (#179)' \
   "$(/usr/bin/awk '/^  \*\)/,/^esac/' scripts/gate-p5.sh | /usr/bin/grep -c 'P5_L1_JUDGED="1048576"')" '1'
# 36q. A reported-tier row must never reach baseline_state: if it did, it would propose a
#      candidate for a tier nothing judges, or resolve `owing` and red the host. The skip has to
#      sit BEFORE the call, inside the size loop.
is 'a reported-tier row is skipped before baseline_state is consulted (#179)' \
   "$(/usr/bin/awk '/for ln in \$P5_L1_SIZES/,/baseline_state/' scripts/gate-p5.sh | /usr/bin/grep -c '\$P5_L1_JUDGED " == \*" \$ln "\* \]\] || continue')" '1'
is 'and the reported rows are rendered as REPORTED, not dropped silently (#179)' \
   "$(/usr/bin/grep -c 'reported "\[\$host\] L1 rows below the judged tier' scripts/gate-p5.sh)" '1'
# 36r. l1_bucket, the L1 regression decision (#179/#180, ruled 2026-10-21). Real archived values,
#      not invented ones: zen5 Sdot refresh-r2 (hi 30.20, lo 29.96) against the 30.59 its own
#      founding pair yields -- the row the zero-margin bar failed on its own founding data.
is 'l1_bucket: a reading above its baseline is held' \
   "$(l1_bucket 31.38 31.23 30.59 0.05)" 'held'
is 'l1_bucket: disjoint but inside the same-claim band is drift, not a regression' \
   "$(l1_bucket 30.20 29.96 30.59 0.05)" 'drift'
is 'l1_bucket: a planted 10% drop on that row is a regression' \
   "$(l1_bucket 27.18 26.96 30.59 0.05)" 'regressed'
is 'l1_bucket: exactly at the band edge is drift (the band is inclusive)' \
   "$(l1_bucket 28.9 28.5 30.0 0.05)" 'drift'
is 'l1_bucket: e-notation is read, so Isamax in B/s is judged rather than unresolved' \
   "$(l1_bucket 8.809e+08 8.665e+08 8.667e+08 0.05)" 'held'
is 'l1_bucket: an unreadable input is unresolved, never held' \
   "$(l1_bucket '' 1 2 0.05)" 'unresolved'
# And the gate consults it rather than an inline comparison that could drift away from this.
is 'gate-p5 routes the registered L1 arm through l1_bucket' \
   "$(/usr/bin/grep -c 'case "$(l1_bucket "$lhi" "$llo" "$lblo" "$README_TOL")" in' scripts/gate-p5.sh)" '1'
# 37. Newness against an unmet obligation, the distinction the witness exists for, driven on a
#     host outside the derivation set. $CEILD is this FILE'S set (the two AMD models that
#     derived 44.2), deliberately not the shipped one: these arms test the classifier, and
#     pinning them to whatever CEIL_DERIVED_FROM happens to say would make them change meaning
#     every time a bar is re-typed. The comment here used to add "which every arm64 host will
#     be" -- true of the shipped set until 2026-10-06 and false after it, since 42.8's
#     derivation set IS the two Graviton models and the amd64 fleet is the registry-governed
#     one now. Case 36b is where the shipped value is checked.
is 'a model with no row and no witness is new' \
   "$(baseline_state "$REG" "$WIT" "$ARM" share/3x24/neon/Strsm "$ERA" "$CEILD")" 'new'
is 'a witnessed model with no row for this criterion is owing' \
   "$(baseline_state "$REG" "$WIT" "$CPU" share/3x24/neon/Strsm "$ERA" "$CEILD")" 'owing'
# 38. Era scoping survives the lift. The registry holds a share/Strsm row for this CPU in
#     the PREVIOUS era; asking in this era must not find it, or an instrument change would
#     be booked as host drift through the classifier instead of through the registry.
is "a row from another era does not register (it resolves to that era's absence)" \
   "$(baseline_state "$REG" "$WIT" "$CPU" share/Strsm "$ERA" "$CEILD")" 'owing'
is 'and the same row IS found when asked for in its own era' \
   "$(baseline_state "$REG" "$WIT" "$CPU" share/Strsm "$OLD" "$CEILD")" 'registered'
# 39. An empty derivation list makes every host registry-governed rather than every host
#     fleet-governed. Fail-closed direction: a criterion that has not named its derivation
#     set must not silently apply its bar to silicon that did not set it. 9R45 has no row and
#     no witness in this era, so `new` IS the registry route — and it is asserted as the
#     value the fixtures make true rather than the one the sentence suggests: reading `owing`
#     off the prose here is what the first pass of this case did, and it failed.
is 'an empty derivation set leaves a host to the registry rather than to the fleet bar' \
   "$(baseline_state "$REG" "$WIT" 'AMD EPYC 9R45' share/Ssyrk "$ERA" '')" 'new'
# 40. Case 30's property, re-asserted after the group above, because a boundary check that
#     runs in the middle of a file only covers the half above it.
is 'the tracked registry was still not written' "$(cksum <scripts/host-baselines.tsv)" "$REG_BEFORE"
is 'the tracked witness index was still not written' "$(cksum <scripts/judged-runs.tsv)" "$WIT_BEFORE"

echo "-- peak_bucket: gate-p3's arm64 percent-of-peak decision (#167) --"
# WHY THESE EXIST AT ALL. The decision was inline in gate-p3, so the only way to exercise it was
# to run a gate against an arm64 corpus — and gate-p5's "readers pass their controls" count had
# to EXCLUDE this reader by name because of it. Extracting it on scale_bucket's precedent is what
# makes it drivable here, which is the difference between a control and an unread one:
# scripts/exercise-baseline.sh is run by no gate and no CI job, so an arm added there would have
# closed nothing.
is 'a reading above its bar holds'              "$(peak_bucket registered 78.8 78.8 2.6)"  'holds'
# ON THE BAR, with operands chosen so the bar is EXACT in binary -- 55.3-2.6 is
# 52.699999999999996, so a `52.7 vs 55.3/2.6` fixture never touches the boundary and a
# `>=`-to-`>` mutant survives it. Measured, then written: 50.0-2.5 is exactly 47.5.
is 'a reading exactly ON the bar holds'         "$(peak_bucket registered 47.5 50.0 2.5)"  'holds'
is 'a reading below the bar is below'           "$(peak_bucket registered 52.6 55.3 2.6)"  'below'
# THE ROUNDING CASE, and the reason this function computes the bar itself. gate-p3 used to render
# the bar with printf "%.1f" and feed that STRING to the comparison, so 55.25 - 2.6 = 52.65 was
# compared as 52.7 — a bar 0.05 points stricter than the registry says. A reading of 52.66 clears
# the real bar and missed the rendered one, which is #143 arriving through a format string.
# and these operands are chosen the same way: 55.051-2.6 = 52.451, which %.1f lifts to 52.5,
# so a reading AT the true bar clears it and misses the rendered one. The first attempt used
# 55.25-2.6 = 52.649999..., which %.1f rounds DOWN to 52.6 -- a fixture that could not see the
# bug it was written for, and the mutant proved it before this one replaced it.
is 'the bar is not rounded before comparing'    "$(peak_bucket registered 52.451 55.051 2.6)" 'holds'
is 'first sight is not a judgement'             "$(peak_bucket new 78.8 '' 2.6)"           'first-sight'
is 'an unmet registration is its own bucket'    "$(peak_bucket owing 78.8 '' 2.6)"         'owed'
is 'two artifacts claiming one host conflict'   "$(peak_bucket conflict 78.8 55.3 2.6)"    'conflict'
is 'an unkeyable host resolves nothing'         "$(peak_bucket nokey 78.8 '' 2.6)"         'unresolved'
# FAIL-CLOSED, and each input separately: awk coerces "" to 0, so an empty baseline would make
# every reading clear a bar of -2.6. Driven per input because one guard covering three inputs is
# one witness, and the three are read from three different places (registry, gate-p5.sh, this run).
is 'an empty baseline cannot clear a bar'       "$(peak_bucket registered 78.8 '' 2.6)"    'unresolved'
is 'an empty margin cannot clear a bar'         "$(peak_bucket registered 78.8 55.3 '')"   'unresolved'
is 'an empty reading cannot clear a bar'        "$(peak_bucket registered '' 55.3 2.6)"    'unresolved'
is 'a non-numeric baseline cannot clear a bar'  "$(peak_bucket registered 78.8 'n/a' 2.6)" 'unresolved'
is 'a state this does not know is unresolved'   "$(peak_bucket wat 78.8 55.3 2.6)"         'unresolved'

echo "-- scale_bucket: the scaling aggregate's buckets must PARTITION the fleet (#90, #119) --"
# Each host lands in exactly ONE bucket, by strict precedence. The case that minted this:
# a host noise-limited on scale AND BASELINE on README (vesta, #119 live exercise) set both
# HOST_NOISY and HOST_BASE, and the old independent increments counted it twice — NOISY and
# BASEONLY — so the conservation residual went negative and the aggregate over-counted (#90).
is 'a clean clear is cleared'                         "$(scale_bucket 1 0 0 0 0)" 'cleared'
is 'a missed bar outranks even a baseline elsewhere'  "$(scale_bucket 0 1 0 0 1)" 'missed'
is 'unadmitted outranks noise and baseline'           "$(scale_bucket 0 0 1 0 1)" 'unadmitted'
is 'noise+baseline is noise-limited (the vesta bug)'  "$(scale_bucket 0 0 0 1 1)" 'noise-limited'
is 'baseline-only when baseline is the whole verdict' "$(scale_bucket 0 0 0 0 1)" 'baseline-only'
is 'no verdict at all is nocover'                     "$(scale_bucket 0 0 0 0 0)" 'nocover'
# Conservation, the property the runtime residual check exists to enforce: the #119 fleet
# (antares baseline-only, vesta noise-limited+baseline) must sum to its host count, not over
# it. Under the old logic this sum was 3 over 2 hosts — this fixture fails before, passes after.
declare -A B=()
for flags in "0 0 0 0 1" "0 0 0 1 1"; do b="$(scale_bucket $flags)"; B[$b]=$(( ${B[$b]:-0} + 1 )); done
sum=0; for k in "${!B[@]}"; do sum=$(( sum + ${B[$k]} )); done
is 'the #119 fleet sums to its host count, not over it' "$sum" '2'
is 'vesta counted noise-limited, exactly once'          "${B[noise-limited]:-0}" '1'
is 'antares counted baseline-only, exactly once'        "${B[baseline-only]:-0}" '1'

echo
echo "-- peak_ipf_verdicts: the percent-of-peak DENOMINATOR's instruction count (#145) --"

# A real audit listing, in the exact shape spill-audit emits, so these controls
# exercise the parse as well as the comparison. The three amd64 figures are the
# tree's own audited readings at this revision (27/12, 23/10, 23/20); the fourth
# line is arm64 scalarPeak as it read BEFORE #173, when the audit's arith rule was
# vector-only and scalar functions counted zero arith.
IPFTMP="$(mktemp)"
trap 'rm -f "$IPFTMP"' EXIT
cat >"$IPFTMP" <<'FIXTURE'
github.com/scttfrdmn/keel/internal/vec.avx512Peak: steady-state loop [264,355] 27 insns for 12 arith (2.25 per arith): 0 vector stack refs, 0 reg copies, 0 broadcasts, 12 anchor nops, 0 calls, 0 bounds-check exits, 0 other mem refs
github.com/scttfrdmn/keel/internal/vec.avx2Peak: steady-state loop [220,291] 23 insns for 10 arith (2.30 per arith): 0 vector stack refs, 0 reg copies, 0 broadcasts, 10 anchor nops, 0 calls, 0 bounds-check exits, 0 other mem refs
github.com/scttfrdmn/keel/internal/vec.scalarPeak: steady-state loop [136,235] 23 insns for 20 arith (1.15 per arith): 0 vector stack refs, 0 reg copies, 0 broadcasts, 0 anchor nops, 0 calls, 0 bounds-check exits, 0 other mem refs
github.com/scttfrdmn/keel/internal/vec.blindPeak: steady-state loop [96,144] 13 insns for 0 arith (n/a per arith): 0 vector stack refs, 0 reg copies, 0 broadcasts, 0 anchor nops, 0 calls, 0 bounds-check exits, 0 other mem refs
FIXTURE

# Exactly at the recorded ceiling holds. This is the live case on every healthy
# run, so if it did not pass the criterion would red the gate it ships on.
is 'a reading exactly ON its ceiling passes'   "$(peak_ipf_verdicts 'avx512Peak:2.25' "$IPFTMP")"   'pass avx512Peak 2.250000 2.25'
is 'a leaner loop passes (strictness, not breach)' "$(peak_ipf_verdicts 'avx512Peak:3.00' "$IPFTMP")" 'pass avx512Peak 2.250000 3.00'

# #145's own documented regression: 2.25 -> 4.42 on avx512Peak with both existing
# tests green. The ceiling is what turns that into a red.
is "#145's 4.42 regression is refused"         "$(peak_ipf_verdicts 'avx512Peak:2.25' <(sed 's/27 insns for 12 arith (2.25/53 insns for 12 arith (4.42/' "$IPFTMP"))" 'fail avx512Peak 4.416667 2.25'

# One instruction added to a 12-FMA loop is 0.0833 insns/FMA, which must not slip
# through: the criterion is a ceiling, not a band.
is 'one extra instruction is refused'          "$(peak_ipf_verdicts 'avx512Peak:2.25' <(sed 's/27 insns for 12 arith/28 insns for 12 arith/' "$IPFTMP"))" 'fail avx512Peak 2.333333 2.25'

# 2.30 and 1.15 are not exactly representable in binary; both sides parse the same
# decimal, so equality must hold rather than drift into a false fail.
is 'a non-dyadic ceiling compares equal'       "$(peak_ipf_verdicts 'avx2Peak:2.30' "$IPFTMP")"     'pass avx2Peak 2.300000 2.30'
is 'the scalar ceiling compares equal'         "$(peak_ipf_verdicts 'scalarPeak:1.15' "$IPFTMP")"   'pass scalarPeak 1.150000 1.15'

# An unreadable count is UNMEASURED and never a pass -- the state arm64 was in
# until #173. The caller's unmeasured() sets FAIL, so this blocks green.
is 'a zero-arith audit is unmeasured, not pass' "$(peak_ipf_verdicts 'blindPeak:2.00' "$IPFTMP")"   'unmeasured blindPeak - 2.00'

# A function absent from the listing is the same absence, reported the same way,
# rather than passing because nothing contradicted it.
is 'an absent function is unmeasured'          "$(peak_ipf_verdicts 'ghostPeak:2.00' "$IPFTMP")"    'unmeasured ghostPeak - 2.00'

# Every kernel is judged, not just the first: a multi-entry spec reports per entry.
is 'all entries are judged'                    "$(peak_ipf_verdicts 'avx512Peak:2.25 blindPeak:2.00' "$IPFTMP" | cut -d' ' -f1 | tr '\n' ',')" 'pass,unmeasured,'

printf '\n%d ok, %d not ok\n' "$OK" "$BAD"
[[ "$BAD" -eq 0 ]]
