# The apparatus ledger

<!-- Copyright 2026 Scott Friedman -->
<!-- SPDX-License-Identifier: Apache-2.0 -->

One running total, itemized per session with commit hashes. Ruled 2026-08-31: *"'Booked
separately' would create a second ledger, and two ledgers is how a number gets to be true in
each and wrong in sum."* This file is that one total. Before 2026-08-31 the running total
lived only in [#131](https://github.com/scttfrdmn/keel/issues/131)'s comment thread, which is
itself the mechanism by which a second one could arise — a thread has no single current value,
only a series of claims about one.

The debt is measured in **net lines under the shell term**, which `gate-docs.sh` prints on every
push as the numerator of the apparatus ratio. The cap it discharges is CLAUDE.md's: *a session may
not add net lines to `scripts/` unless it also lands a routine, a kernel, or a library fix.*

**Shell is shell by content, not by name** — ruled 2026-08-31, and the term is now
`gate-docs.sh`'s `shell_files`: the `'*.sh'` glob unioned with every tracked-or-untracked file
whose shebang names a shell. It was the glob alone until then, which *"counts a 189-line test
while its 97-line subject is invisible… measuring by file extension, which is rule 22's
surface-form error turned on the ledger's own definition."* The whole tree was swept in the same
pass so the restatement happens once: `scripts/fakessh` is the only extensionless shell file in
it, and the other three non-`.sh` files under `scripts/` are TSV data. The correction is booked
as its own row below, at **+97**, and it is a definition correction rather than a spend — no line
was written for it. Controls, because an enumeration that finds one thing must be shown capable of
finding a second: a planted `#!/bin/bash -eu` is counted, a `#!/usr/bin/env python3` is not, a
file with no shebang is not, and the new list loses no member the glob held.

## How to read the ratio, and how not to

**The absolute shell count is the session-delta reading; the ratio is the headline disclosure
only.** Ratified 2026-08-31 as a standing rule, and it exists because both terms are five
digits: `+78` lines across three commits moved the historical ratio 1.77x → 1.78x, and the
next `+137` moved it 1.78x → 1.79x. **Both spends read as the same 0.01**, though one is 1.76×
the other — and the `+25` after them read as **0.00**, leaving 1.79x untouched. The library term
is measured constant at 8964 across every one of those revisions, so nothing in the denominator is
doing this. Two printed decimals cannot separate two spends that differ by 59 lines, and cannot see
a third at all. A number that advances by one hundredth per session cannot resolve a
session, and reading a *flat* ratio as a flat ledger is the specific error the rule forbids. Ask the shell term what a session cost. Ask the ratio only whether the project is
still growing apparatus faster than substance.

The same insensitivity has already been exploited once in the other direction: a commit spent
494 apparatus lines against zero library lines while the ratio it was judged by improved by
0.07, because its denominator moved too. When a ratio and its numerator disagree about the
sign of a session, the numerator is the one that cannot be flattered.

## Running total

Every delta below is **measured from the commit**, not quoted from a comment —
`git show --numstat --format= <rev> -- '*.sh'`, added minus removed. Re-derivable at any time,
which is the property a thread does not have. Rows through `5e4557e` were measured 2026-08-31 at
`48f9ed9`; from `3087301` the pathspec gains every file `shell_files` finds by shebang, which today
is `scripts/fakessh` — so a future edit to it is a row like any other.

A commit that changes the shell term cannot name its own hash, so **its row is filled in by the
next commit that touches this file** — which is why the last row may briefly read `PENDING`. That
follow-up costs no shell lines, so it needs no row of its own; if it ever does, the two are one
entry. Amending the hash in would be the alternative and it is not one: the amend changes the
hash, so the row would be wrong again and wrong in a way that reads as right.

| Date | Commit | Δ shell | Total | What it was |
|---|---|---:|---:|---|
| 2026-08-30 | *(opening balance)* | +11 | 11 | The stated overage #131 was opened to discharge. Not a commit delta; the balance carried in. |
| 2026-08-30 | `4b27e92` | +21 | 32 | A lower bound rounded to nearest is not a bound. |
| 2026-08-30 | `75aae82` | +292 | 324 | Rule 17 binds the ratio criterion too, and the two lists. The single largest entry in the ledger. |
| 2026-08-30 | `891db4d` | +0 | 324 | The exclusion is per criterion. Listed at zero deliberately: the reconstruction from #131's thread had folded this into the `75aae82` figure, and measurement separates them. |
| 2026-08-30 | `a30db79` | +43 | 367 | The share criterion's rule-19 hatch and its guard. |
| 2026-08-31 | `667a06b` | +8 | 375 | `STRSM_FLOOR` becomes its formula's output. |
| 2026-08-31 | `25e8a86` | **−68** | 307 | Two A/B drivers were one harness. The first real paydown: a lift, not a deletion of comments. |
| 2026-08-31 | `ba6f286` | **−12** | 295 | Three lifts pay for the lines the denominator row cost. |
| 2026-08-31 | `8970a70` | +7 | 302 | The peak that leaked across hosts, hoisted to host scope. |
| 2026-08-31 | `5f345ee` | +53 | 355 | #100 arm B: the README denominator column is checked, not just non-empty. |
| 2026-08-31 | `2b09f6d` | +18 | 373 | #122: two words for two facts in `detach.sh stat`. |
| 2026-08-31 | `48f9ed9` | +137 | 510 | `detach-test.sh`. Authorised at ~90 by ruling; 137 disclosed, 23 of them the header stating the scope. |
| 2026-08-31 | `66706c2` | +1 | 511 | This file, plus the reading rule printed beside the ratio in `gate-docs.sh`. The ledger costs the ledger one line. |
| 2026-08-31 | `5e4557e` | +24 | 535 | `detach-test.sh` moves onto a private tmux server, with the isolation asserted and driven red. Perturbing the shared server is how the incident it tests was born. |
| 2026-08-31 | `3087301` | **+97** | **632** | **Definition correction, not a spend.** Shell counted by content: `scripts/fakessh`, 97 lines of bash the `'*.sh'` glob never saw. The lines are as old as the file; only the counter changed. Its own `+16` of new shell in `gate-docs.sh` is the next row. |
| 2026-08-31 | `3087301` | +16 | **648** | `shell_files` and the comment recording why the glob was wrong. Same commit as the row above, listed separately because one is a re-reading of lines that already existed and the other is lines that did not. |
| 2026-08-31 | `a65d39e` | +102 | **750** | **#146, ruled**: the sentinel rule (`.keel-sentinel` retired as a selection input, `sentinel_hosts`/`sentinel_declaration` lifted into `remote.sh` and a second copy in `exercise-dead-host.sh` deleted) plus the `.cmd` input-closure enumeration and its fail-first arm. Authorised debt: *"Land the sentinel rule and the closure enumeration."* Of the +102, measured per file: `remote.sh` +54 (the resolver, the declaration printer and the ruling recorded at the site), `detach.sh` +27, `detach-test.sh` +26 (the fail-first arm), `gate-p3.sh` **−9** and `exercise-dead-host.sh` +4 — the lift removed 29 lines and cost 13 back. |
| 2026-08-31 | `afb108e` | +4 | **754** | `detach.sh`: the file-channel copy is labelled AS OF LAUNCH, because a driver can rewrite a decision file inside the run it launched (`aws-fleet.sh up` writes `.keel-hosts`). Four lines of comment, caught before the fleet pass read the record and booked in the same session that spent them — the row exists because the +102 above was measured at `a65d39e` and the ratio reading taken there could not see a commit that came after it. |
| 2026-09-01 | `774c02a` | +36 | **790** | **The three-caller merge, and it did not come out neutral.** `ab-bench.sh` +151 against `l1-bench.sh` −43 and `edge-bench.sh` −75 is +33, plus +3 in `ab.sh` for the collision fix's comment. Ruled in advance: *"one parametrized caller replacing both is net-zero-or-better… if the parametrization turns out not to be net-neutral, run it anyway with the debt stated."* Stated. A counterfactual reading exists — a third thin caller would have cost ~163 against this file's 151 — and it is **not** booked, because the ledger measures the tree and the tree moved +36. What was refused as paydown: thinning the two deleted headers, which carry T19's instruction counts, the four cache-resident sizes and the three between-binary layout floors. |
| 2026-09-01 | `774c02a` | +5 | **795** | **EXEMPT, not owed** — see the section below. `gate-p3.sh` prints both terms of the sentinel's percent-of-peak on the line above the verdict that divides them. Same commit as the row above, listed separately because one is owed and one is not. |
| 2026-09-01 | `9862637` | +71 | **866** | **The planted-delta control, authorised as debt and over its estimate.** Scott: *"authorised as debt, and it was never optional… ~30 lines, its own ledger row, landed with the control shown to catch the plant."* Authorised at ~30; **+71 disclosed**, measured per hunk: `ab_control` and its doc block +47, `ab_control_samples` +8, `ab_arm_file` +6, the call site in `ab_run` +4, and +9/−5 converting `ab_host` to the shared namer. Half of it is the doc block, and it is what makes the row honest rather than shorter: the control exists because #141's checklist asked for it *before* the harness was written and it was skipped, and the block names that, the exact-×1.1 construction, and what the control cannot see (§5 rule 12). The `ab_arm_file` lift is the load-bearing part — the control drives the run's own two SHAs through the same namer `ab_host` uses, so the collision it was written for is covered by construction rather than by a second assertion. |
| 2026-09-01 | `9862637` | +58 | **924** | **The build-flags line, ruled as an instrument change.** Scott: *"the declaration row grows a **build-flags line** (the deeper fix: flags are part of the binary's provenance and belong in every log's self-description)."* `remote.sh` +32 (`build_settings`, plus `builder_toolchain` restated to carry the flags and the measured `set -e` fact behind its two-guard form) and `ab.sh` +26 (`ab_arm_provenance` and its two call sites). **Not exempt**, and the exemption was checked rather than assumed: it covers a criterion's own terms *on the signing path*, and `ab.sh`'s own header says its callers certify nothing. Booked in full. |
| 2026-09-01 | `065608d` | +9 | **933** | **`-trimpath` in `remote_build_test`, ruled as an instrument change.** Scott: *"`-trimpath`: yes, now… the null-A/B-builds-two-binaries class dies at the root or it recurs forever."* `remote.sh` +10/−1, of which **one line is the flag** and nine are the comment that says why a build flag is a measurement decision — the measured 4-digests-from-4-paths fact, the `1.71/0.99/1.32%` layout floor it sits beside, and that the flag is readable back out of the artifact. Deliberately not shortened: this is the rule's own example of a fix whose honest form is a comment, and the cap permits that at the cost of budget rather than by exemption. Booked in full; **not** exempt, on the same reading as the row above. |
| 2026-09-01 | `5cdcbc3` | **−14** | **919** | **`hosts_lines`, the third real paydown and the first negative row since `ba6f286`.** One function in `remote.sh` (+16, of which 11 are the comment recording *why* the 22 copies existed) against 22 iteration sites converted to `done < <(hosts_lines)`, 22 `[[ -n "$host" ]] || continue` guards deleted and four redundant `if [[ -n "$HOSTS" ]]` wrappers removed across nine scripts. Per file: `gate-p1.sh` −6, `gate-p3.sh` −6, `gate-p2.sh` −5, `gate-p4.sh` −5, `gate-p5.sh` −4, `ab.sh` −1, `gate-p0.sh` −1, `provision-openblas.sh` −1, `retention.sh` −1, `remote.sh` **+16**. It is a lift by the definition above and not a comment deletion: what the 22 guards worked around is one property of `<<<` — a here-string of the empty string is one empty *line*, not zero lines, so an unconfigured fleet ran every loop body once with `host=""`. Both readings agree: `git diff --numstat` gives −14, and `gate-docs.sh`'s counter moved 16480 → 16466. Three wrappers were **kept** (`gate-p1.sh:295`, `gate-p3.sh:903`, `gate-p5.sh:384`) because they guard more than a loop. |
| 2026-09-02 | `4b8ee5f` | +99 | **1018** | **Archived provenance, booked as owed because inventing an exemption for it is not mine to do.** `archive/addr147/driver-addr147.sh`, the launcher of the two-arm run `docs/issue147-addr-537661a.md` reports. It is **not** in `scripts/`, so the cap's literal object does not reach it, but the shell term counts shell by content tree-wide (`3087301`'s ruling) and the counter has been seeing these 99 lines untracked all along: 16466 → 16565, exactly +99, and the delta is entirely this file. This session lands no routine, kernel or library fix, so under the strict reading it is an unpaid spend. Booked in full at +99 rather than argued down. **Two definition holes found while measuring it, both disclosed rather than banked** (`#131`): (a) the shell term is blind to the 466 lines of *Python* instruments in the same directory — `shell_files`'s shebang sweep matches `#!…sh`, and `#!/usr/bin/env python3` is not shell, so 466 lines of apparatus by any honest reading cost the ratio nothing; (b) the **library** term counts `archive/addr147/prettycheck/main.go`'s 29 lines as shipped substance, because `git ls-files '*.go'` matches at any depth — 29 lines of denominator this commit did not ship, moving the apparatus ratio the *flattering* way. (b) is the smaller number and the worse kind: it is the denominator absorbing a spend. The clean structural answer is to exclude `archive/` from **both** terms, since it holds evidence rather than apparatus or library — but that is a criterion amendment and it is Scott's call, so the row stands as measured until he rules. |

| 2026-09-02 | `d3c1e82` | +158 | **1176** | **Archived driver, booked in full under the definition still in force at this commit.** `archive/width148/driver-width148.sh`, the launcher of `#148`'s eight-arm width sweep (`docs/issue148-width-d3c1e82.md`). Same class as `4b8ee5f`'s row above and measured the same way: 16565 → 16723, exactly +158, the delta entirely this file. Scott has since **ruled** the structural fix that row asked for — *exclude `archive/` from both terms, dated, both readings printed once at the changeover, and `archive/` stays fully inside every other check* — so under the amended definition this row and `4b8ee5f`'s +99 are both zero. The code change is **not in this commit**: it edits `scripts/gate-docs.sh`, this session lands no routine, kernel or library fix, and the cap does not suspend itself for a change that improves the cap's own metric. So the row is booked at +158 under the definition this commit was measured with, and the changeover — with both readings printed once, as the ruling requires — is owed to the first paying session. Hole (a) from `4b8ee5f`'s row grew rather than closed: `analyze-width148.py` is another **205** lines of Python instrument that the shell term cannot see, bringing the archived-Python total the counter is blind to from 466 to 671. |

| 2026-09-02 | `be6cca9` | **−257** | **919** | **Definition correction, not a paydown, and the changeover the two rows above were waiting for.** Scott ruled `archive/` out of **both** ratio terms; this is the commit that makes the counter agree. `gate-docs.sh` prints both readings once here and only here, as the ruling requires: **16725 / 8993 / 1.86x** under the old definition against **16468 / 8964 / 1.84x** under this one. The −257 is `4b8ee5f`'s +99 and `d3c1e82`'s +158 exactly, and the library term drops 29 for `archive/addr147/prettycheck/main.go` — hole (b) of `4b8ee5f`'s row, the denominator absorbing a spend, now closed. **Why an archived driver is neither term:** it is evidence. It is frozen at the hash that produced its data by the same rule that freezes the tree for a run, it is never edited again, and it accrues once per campaign forever — so counting it made the ratio drift on *accumulation* rather than on code, which is the one thing a maintenance-burden metric may not do. Exercised in both directions rather than inferred from the delta: a `.sh`, a shebang-only file and a `.go` planted under `archive/` move neither term, and **the same three at the repo root move both** (+4 shell, +1 library), so the exclusion is scoped and the counter is still live. `archive/` remains inside every other check — citation-lint still reads 437 sites over 33 items, unchanged. |
| 2026-09-02 | `be6cca9` | +2 | **921** | **EXEMPT, not owed.** The two lines in `gate-docs.sh` that compute the `archive/` subtotals so the changeover reading above is *measured* rather than quoted. Scott's ruling grants it: *"a ruled disclosure amendment doesn't wait on the cap it corrects; deferring my own amendment to satisfy my own cap would be the rules deadlocking against their shared purpose."* The no-net-lines path was checked first, as instructed, and reaches most of the change — the `archive/*` exclusion folded into `shell_files`'s existing `case`, and `^archive/` folded into the library term's existing `grep -v`, both zero net — but the changeover cannot print two readings without computing the second one, and the `#131` restatement form requires it computed. The explanation itself costs nothing: it went into the existing `info` string beside the two prior RESTATED clauses, which is where this counter's definition history already lives. |
| 2026-09-02 | `4dd6334` | +113 | **1034** | **EXEMPT, not owed** — the `KEEL_PIN_CPUS` discriminator for `#148`'s test 2. Scott's grant, verbatim: *"Test 2's lines are exempt under the decisive-discriminator precedent — the same ruling that bought the janus repeat: a single blocking discriminator on a published finding does not wait on ledger optics. Narrow scope (only what the discriminator needs), exempt row stated."* This row is that statement. **What the scope buys and why nothing smaller does:** `keel_pin_mask` derives its mask from a *width*, so the only width-1 mask it can produce is cpu0 — which is exactly why test 1's published 3.36–4.31x collapse cannot be attributed between one-core confinement and cpu0 specifically. Naming the cpus is the whole discriminator. Per file: `remote.sh` **+61/−6** (`keel_pin_explicit`, plus the `pin_pre` block restructured around a `pin_sel` variable so the taskset probe and `PIN=` stay shared and only the selector branches), `remote-exec-test.sh` **+58** (section 9a2's `xpin_case` fixtures: the one-core-two-cpus case `0,36 → cores=0,0`, the two-core case `0,1 → cores=0,1`, cross-socket recorded rather than refused, five refusals, the range-spelled `0-1` sibling form, and two `rb_case` calls proving the parser claim below), `gate-p5.sh` **1/1, zero net**. Both readings agree on +113: `git diff --numstat` and the counter (16468 → 16581). **The fail-closed property is by construction, not by an added check**: the line the explicit path writes leads with `explicit=1`, and `bench_pin` is anchored on `^keel-pin: mask=` (`scripts/bench.sh:141`), so it yields no width and gate-p5 reports such an arm `unmeasured` rather than scoping it to an era. The driver and analyzer are under `archive/core148/` and cost the ratio nothing under `be6cca9`'s amendment — evidence, not apparatus. |
| 2026-09-02 | `97a21f4` | **+0** | **1034** | **A result, a mislabel fixed at zero net, and hole (a) nearly doubling.** `#148`'s test 2 read out (`docs/issue148-core-97a21f4.md`, evidence `archive/core148/`); the shell term is **16581** before and after, so the campaign that needed the `+113` exemption spends nothing further. One `scripts/` change, **1/1 zero net**: `gate-docs.sh`'s changeover clause asserted it was *"printed once and only in the commit that makes it"* while **computing** the old-definition figure as `shell + archive` every run — which drifts upward with each campaign archived, so by this rev it printed **17093** against the **16725** this ledger's `be6cca9` row and `CHANGELOG.md` both pin. A reader diffing those would have read an archived driver as a 368-line shell regression. The pair is now pinned to `be6cca9` with the drift named in the line itself; the fail-safe design was never the excuse, since the next session reads the label, not the classifier. **Hole (a) grows from 671 to 1294** — `archive/core148/` adds `analyze-core148.py` 303, `test-analyze-core148.py` 182 and `predictions-core148.py` 138, all Python instrument the shell term cannot see, and this campaign alone is 623 of the 1294. Disclosed, not booked: the `be6cca9` ruling puts `archive/` outside both terms *by kind*, and an archived analyzer is evidence on the same argument as an archived driver — frozen at the hash that produced its data, never edited again. What is worth noting is the **shape**: the exclusion is doing the work it was ruled for, and the quantity it hides is now 1294 lines and growing faster than the drivers it was ruled about. |

| 2026-09-03 | `e53bc25` | +33 | **1067** | **`scripts/labrun`, the fleet's pueue submit-wait-propagate helper, under Scott's explicit directive to onboard the lab queue.** Not `scripts/`-optional: every measured run on shared lab hardware now serializes through pueue, and `labrun` is the primitive that submits, waits, and propagates the real exit code (`pueue wait` alone always exits 0). Copied **byte-identical** from `~/src/pueue-local/PUEUE.md`, not reimplemented — its exit-code parse and two levels of `%q` quoting are deliberate pueue workarounds, each of which silently reports Success on failure if altered. Booked in full at +33: this session lands no routine, kernel or library fix, so under the strict reading it is an unpaid spend, and a fleet directive is authorization to add it, not an exemption from counting it. The measured-path rewrite it enables (rerouting `remote_exec` off `#62`'s remote-tmux onto pueue) is a separate, larger change owed a decision; when it lands it will move `remote.sh`, which is where that row's spend will be measured. `CLAUDE.md` (+286, the verbatim Part 1 block) and `CONTRIBUTING.md` (+27) are docs, in neither ratio term. |

| 2026-09-03 | `c2e4586` | +155 | **1222** | **`remote_exec` routed through pueue, so measured runs on shared lab hosts serialize instead of fouling each other — Scott's fleet directive, continued from `e53bc25`.** `scripts/remote.sh` **+84** (the pueue submit/wait/vanished branch, the `measured`/`build` group selection, the `keel-queue:` provenance line, and the header block rewritten to document two mechanisms) and `scripts/remote-exec-test.sh` **+71** (section 10: a guarded positive control that drives the pueue branch on a live queue host — both groups, exit-code recovery, killed→vanished — and UNRUNs off-fleet, because the localhost cases never enter that branch). Both readings agree on +155: `git diff --numstat` and the counter, 16614 → 16769. Booked in full as an unpaid spend: this session lands no routine, kernel or library fix, and a fleet directive authorizes the lines rather than exempting them from the count. **Not** retiring `#62`: its remote-tmux path stays as the fallback for the judged AWS fleet, which has no pueue and one tenant. The exit code stays sourced from the runner's own status file, never pueue's result — a design fact the row records because getting it wrong would report Success on a failed benchmark. |
| 2026-10-05 | the `ceil8` amendment (#177) | **−57** | **not continued — see below** | **A credit, and the running total is left UNCONTINUED rather than carried, because the rows between `c2e4586` and this one were never booked.** Retiring a criterion deletes its constants, its derivation set, its margin, its width cap, its two caption sentences and its fixture: `gate-p5.sh` **+136/−199**, `exercise-baseline.sh` **−7**, `readme-numbers.sh` **−13**, `baseline-test.sh` **+23** — the one file that grows, and it grows because the controls that replace the retired fixture are the ones `gate-p5` actually runs. Both readings agree on −57: `git diff --numstat` per file and the counter (**18756 → 18699**, library constant at 10731, ratio 1.75x → 1.74x). **THIS ROW WAS PUBLISHED AS −60 AND IS CORRECTED, which is the row's own second finding.** The −60 was measured from a staged tree and then three more lines landed in `gate-p5.sh` — the fix scoping the `8x8/neon` claim to the eight arm64 rows it is true of — and the figure was never re-read. The defect is not the arithmetic: it is a count published with no as-of, against a tree that kept moving. Re-measured from git objects at both revs rather than from the working tree, so the pair is a property of the two commits and not of whatever was staged when someone looked. **The second term this ledger asks for is present**: it is not a paydown that only removes lines. It removes a *defect class* — a baseline keyed without the microkernel it was measured on, which carried a bar across two dispatch changes — and it removes the two-criteria seam that made every reader of this class ask which of two margins, two derivation sets and two units it was in. **What is NOT claimed:** the −257 of `be6cca9` was a definition correction and this is a real deletion, so they are not the same kind of row; and the running-total column stays empty because filling it would assert a month of unbooked spends as zero (an unqueried cell is not a zero). Re-founding that column is its own session's work. |
| 2026-10-06 | typing `CEIL_FRACTION = 42.8` (#177) | **+61** | **not continued — see the row above** | **A spend, booked in full, and the session it belongs to is net +13 against a shipped kernel.** §5 rule 17(d) requires the typing commit to PRINT its derivation, so the lines are the deliverable rather than overhead: the gate's five `DERIVATION` / `WHAT THE SET CANNOT SEE` / `PRE-REGISTERED` lines replace four that described 44.2, and the constants carry the argmin's N=3 recomputation and the refused stricter alternative. Per file, MEASURED from git objects at both revs rather than estimated: `gate-p5.sh` **+31**, `baseline-test.sh` **+16** (two single-ISA controls and the comment correcting case 37's now-false claim that every arm64 host is outside the derivation set), `readme-numbers.sh` **+14**; **18699 → 18760**. A first draft of this row published **+57 / +14 / −10** — a correct total over two invented components, written before the per-file read and caught by doing it. One commit after a row in this same ledger was corrected for publishing a count with no as-of, which is the whole reason the measurement is now part of writing the row rather than a check on it. **THE BUDGET IS SATISFIED AT THE SESSION LEVEL, which is the level the cap is written at.** `CLAUDE.md`'s rule is that a session may not add net `scripts/` lines unless it also lands a routine, a kernel or a library fix — and this session landed `3x24 u=2` as the arm64 microkernel (`4374c4f`) plus the `MemOpsPerFMA` divisor, the arm64 `isArith` scalar-FP gap and the class-evidence build tag. Session arc, measured: **18747 → 18756** (+9, the kernel's own registry and gate wiring) → **18699** (−57, the `ceil8` amendment) → **18760** (+61, this typing) = **+13 net across the whole session**. Stated this way rather than as a bare +61 because a per-commit reading of a cap written per-session is the wrong denominator, and because the honest figure is the one that includes the credit. |
| 2026-10-07 | the `#178` witness fix, the `gate-p3` proposal, and TWO ROWS THAT WERE NEVER BOOKED | **+152** | **not continued — see the `ceil8` row above** | **Three commits in one row because two of them went unbooked at the time, which this row exists to say out loud.** Measured from git objects, not the working tree: `5e769f7` **18760** → `39c9d98` **18760** (+0, an archive-only commit, correctly free) → `8aef404` **18850** (**+90**, UNBOOKED) → `6d690f7` **18858** (**+8**, UNBOOKED) → `0b6b649` **18858** (+0, rows and docs only) → this commit **18912** (**+54**). `8aef404` is `#178`'s witness fix: `witness_once` plus the runtime self-check that a BASELINE host proposed its row, which is permanent instrument work on the mechanism that issues certificates, and the kind this ledger's own closing note says not to stall. `6d690f7`'s +8 is the `gate-p3` wording that stopped claiming "RECORDED" when nothing was recorded. This commit's +54 is the proposal that makes the word true — `gate-p3.sh` **+30** (the four pieces of state and the emission), `baseline-test.sh` **+19** (four controls, each driven red), `gate-p4.sh` **+5** (exporting the delegated log path only it knows). **HOW THE OMISSION HAPPENED, since a ledger that hides its own gaps is worse than none:** a sweep across the recent revs skipped `8aef404` entirely and so attributed its +90 to the next commit, which made a wording fix look like a 98-line spend. Caught by asking what a +98 wording fix could possibly contain. That is the **third** ledger-accuracy correction today — a −60 that was −57, a per-file triple that was invented, and now two unbooked rows — and all three were found by re-measuring rather than by a check, which is the standing gap (§5 rule 12). **Session arc, for the denominator:** `9b0bf6a` **18747** → **18912**, **+165 net**, against a shipped arm64 microkernel (`3x24 u=2`), the `MemOpsPerFMA` divisor fix, the arm64 `isArith` scalar-FP gap, the class-evidence build tag, two retired criteria and the project's first arm64 replay corpus. |

**Current debt: +1222 net shell lines** as of 2026-09-03 (sixth reading, at `c2e4586`, which adds the
+155 pueue conversion over `e53bc25`'s +33; `97a21f4`
adds no shell, and the commit that adds the STANDING line below touches no `scripts/` file at
all, so neither moves it), of which
**+97 is a re-reading**, **−257 is a definition correction**, and **+120 is exempt** (`774c02a`'s +5,
`be6cca9`'s +2 and the +113 above) — leaving **1005 owed** (`e53bc25`'s +33 for `labrun` and this
commit's +155 for the pueue conversion are both spends and add to owed; 817 was unchanged through
`97a21f4`).

**That total does not compose from a single signed correction bucket, and the trap is worth naming**,
because a future session will try to re-derive it and land on 1074. The two corrections are opposite
*kinds*. `+97` added counter-lines that were **never a spend** (`fakessh` was as old as the file), so
it is subtracted from owed. `−257` removes counter-lines that **were** a spend and were booked as owed
— so it is subtracted from owed as well. Both adjustments push the same direction while carrying
opposite signs in the total column, which is why `total − re-readings − exempt` gives the wrong
answer here. The derivation that holds is term by term: **1074 owed at `d3c1e82`, minus the 257 of
`archive/` drivers the ruling moved out of the definition, is 817.** That is the same **817** the
2026-09-01 ruling below addresses, and it is not a coincidence: the two archive drivers are the whole
of what carried the owed total above it, so the amendment returns the figure to exactly the one the
standing ruling was made about. It is a useful arithmetic check that the −257 is those two files and
nothing else.

Shell term **16581**, library term **8964**, ratio **1.85x**. The `archive/core148/` driver and
predictions module are in neither term — `be6cca9`'s amendment, working as ruled on the very next
campaign. A near-collision to disarm while it is still legible: at `be6cca9`, one commit ago, the
shell term read **16468**, and the composition section below reports **16466** for 2026-09-01 under a
*different definition* — four lines apart and unrelated. Two of those three figures are now behind us
and the pair that could be confused no longer sits in the same paragraph, which is the disarming;
what makes it durable is that each figure below carries its own date and definition. That section's
"all 31 files, every one of them under `scripts/`" is true **by construction** rather than by
observation.

**STANDING — archived instrument outside the ratio, by ruling: 2493 lines.** Measured 2026-09-02,
and this line is updated whenever it grows. Scott's ruling, verbatim:
*"the ratio stays apparatus-code over library-code; per-experiment archived analyzers are
evidence-reproduction code — but a hole that has grown to 1294 lines and now hides more analyzer
than driver must be visible… Disclosed-not-ratioed."* The derivation is
`git ls-files -co --exclude-standard -- archive/ | grep -E '\.(py|sh|go)$' | xargs wc -l`, tracked
and untracked both, in three languages:

- **Python, 1503** across ten files: `addr147/` 465 (`analyze147` 219, `control147` 78,
  `sensitivity147` 78, `prettycheck147` 60, `crossarm147` 31), `width148/analyze-width148` 205,
  `core148/` 623 (`analyze-core148` 303, `test-analyze-core148` 182, `predictions-core148` 138),
  `mech148/predictions-mech148` 209.
- **Shell, 961** across five files: `mech148/` 449 (`driver-mech148` 319,
  `test-driver-mech148` 130), `core148/driver-core148` 255, `width148/driver-width148` 158,
  `addr147/driver-addr147` 99.
- **Go, 29**: `addr147/prettycheck/main.go`.

**The headline is the full reach and not the Python subtotal**, and this session is why the
distinction had to be settled rather than left implicit. The line read **1294** at `b2c8606`,
then **1503** when `predictions-mech148.py` added 209 — but the growth booked here now is
`mech148/`'s **+449 of shell**, which a Python-only headline would not have moved at all. A
disclosure whose number stays still while the thing disclosed grows by 449 lines is the same
defect as a cap metric its denominator absorbs, one level up: the figure would have read honest
and stayed wrong. So the object of this line is the **hole**, in whatever language it is written.
The shell and Go parts are what `be6cca9`'s amendment named out loud — its `−257` is `addr147`'s
99 plus `width148`'s 158, `core148`'s 255 was never booked because the amendment was already in
force when it landed, and the Go 29 is the hole-(b) denominator the same row closed. So what that
row **enumerated by name** is 99 + 158 + 29 = **286**, and a reader of it alone would under-read
this exclusion by **88.5%** (2207 of 2493).
**That corrects a figure published in this file yesterday**, which put the under-read at 73.5% by
treating the whole shell term as named — including `core148`'s 255, which the very next sentence
of the same paragraph said was never booked. The two statements could not both be true; 73.5% is
VOID, the same convention gives **86.0%** at yesterday's 2044-line total, and the reason to state
it as an enumeration rather than a language split is that the language split is what let an
inconsistency sit next to its own refutation.
Growing this number is not a spend and does not touch the cap; **hiding** its growth is what the
ruling forbids.

The paragraph below is the **2026-09-02 (second)** reading and the two after it the **2026-09-02
(first)** and **2026-09-01** readings, kept as written because each is the cross-check for its own
session's rows and not a claim about today's tree.

**Second reading, `d3c1e82`: +1176 net shell lines**, unpaid by a
routine, a kernel or a library fix, of which **+97 is a re-reading rather than a spend** — the tree
did not grow, the counter stopped measuring by file extension — and **+5 is exempt**, so **+1074 is
owed** once both are set aside. Shell term 16723, library term 8993, historical ratio 1.86x, measured
`d3c1e82` with the `archive/width148` row above staged. **+257 of the owed total is `archive/`
drivers** (`4b8ee5f` +99, `d3c1e82` +158) that Scott's ruling has since moved out of the definition;
they stay booked until the changeover lands, because a ledger that anticipates its own amendment
stops being a record of what the counter said. The two paragraphs below are the **2026-09-02 (first)**
and **2026-09-01** readings and are kept as written, because each is the cross-check for its own
session's rows and not a claim about today's tree.

**2026-09-02, first reading (`4b8ee5f`):** +1018 net, +916 owed, shell term 16565, library term 8993,
historical ratio 1.84x. The +99 does not move the printed ratio at two decimals, which is the reading
rule at the top of this file firing in the *spending* direction — 16466 → 16565 is a 0.6% numerator
move and prints as nothing. The +158 above finally does move it, 1.84x → 1.86x, which is the same
rule's other face: it took two archived drivers in two days to reach one printed hundredth.

Shell term 16466, library term 8964, historical ratio 1.84x (measured 2026-09-01 with the `hosts_lines` row
above staged; the ratio is unchanged at two decimals by a 14-line paydown, which is the reading rule
at the top of this file demonstrating itself in the paying direction for the first time). Both readings of `9862637`'s `+129` agree — `git show --numstat --format= 9862637 -- '*.sh'`
gives 102 + 36 added against 5 + 4 removed, and `gate-docs.sh`'s own counter moved 16342 → 16471 —
which is the cross-check that makes the figure a measurement rather than a subtraction. The
`-trimpath` commit adds `+9` on the same two readings (`10 − 1` in `remote.sh`; the counter 16471 →
16480), for a **session total of +138** across two commits.

**And the ratio moved this time, 1.82x → 1.84x, which does not retire the reading rule above; it
illustrates the second half of it, and the arithmetic is the opposite of what the printed jump
suggests.** The library term is measured constant at 8964 across both readings, and the *unrounded*
increment this session is **smaller** than the one that printed as a single hundredth: +129 lines
moved 1.82307 → 1.83746, a delta of **0.01439**, while +137 lines one session earlier moved 1.77599
→ 1.79128, a delta of **0.01528**. The larger spend printed less. What decided the visible jump was
where each pair fell against a rounding boundary, not how much was spent — so a printed increment
cannot be read backwards into a line count in either direction, and nothing here asks it to: the
+129 came from the diff.

The two rows are separate on purpose. Reported as one `+113` the entry would assert that a session
wrote 113 lines of apparatus, which is false by 97; folded into the definition note and left out of
the total it would be the second ledger the ruling above forbids. What a reader needs is the total
the cap is measured against **and** which part of it any session could have avoided writing.

Before this correction the historical series read: 15842 → 1.7673, 15920 → 1.7760, 16057 → 1.7913,
16082 → 1.7940 — three spends in one session of +78, +137 and +25, the first two printing as the
same 0.01 despite differing by 59 lines and the third printing as nothing at all. That is the
evidence for the reading rule above, and it is preserved here at the old definition because a
series measured under two definitions is not a series.

## What is owed against it, and what is not

Three entries above are authorised debt rather than overage: `48f9ed9` was ruled *"spend the ~90
lines… booked as debt"* on the grounds that the budget rule *"was never meant to starve the one
piece of apparatus whose failures are denominated in dollars rather than lines,"* and the
opening +11 predates the cap's current definition. Authorised is still owed; a ruling changes
who agreed to the debt, not whether it exists. The +102 for #146 is the third: Scott ruled option (b) with the file channel retired *"plus (c) which is owed regardless"*, and a fix that removes a gitignored file's power to select a judged host is apparatus by every definition here — it ships no routine and no kernel. It is booked at its measured size, including the 26 lines of test that make the enumeration fail first. The `afb108e` row after it is the same authorisation reaching four more lines of comment, so the authorised total for #146 is **+106**, not +102 — which is the whole reason that row exists rather than being folded backwards into a figure already published.

The fourth, fifth and sixth are this session's, all three authorised in the #141 ruling of
2026-09-01. The control was authorised at *"~30 lines"* and cost **+71**; the build-flags line was
authorised without a figure and cost **+58**; `-trimpath` was authorised without a figure
(*"yes, now"*) and cost **+9**. None is exempt and none is paid for: this session shipped no routine,
no kernel and no library fix, so **+138 of the total above is authorised overage on the cap's own
terms** and is stated that way rather than argued down. The estimate is not the authorisation's
operative part — *"it was never optional"* is — but the gap between 30 and 71 belongs in the record,
because the next estimate is calibrated from this one. The `-trimpath` row is the counter-example
worth keeping beside it: one line of flag, nine of comment, and the ruling's *"prefer deleting a line
to explaining one"* loses here to the cap's own carve-out that a fix whose honest form is a comment is
still allowed and simply spends budget.

**The disclosure exemption** (standing since CEIL8CI, invoked 2026-09-01 for the `+5` above). A line
whose job is to print the terms a criterion on the signing path divides does not wait for a session
that ships a routine. The grounds are that its absence has a measured cost and the cap does not: the
sentinel published a ratio with neither term in any log, and #141 had to reconstruct both from
archived samples to check a published verdict. Reconstruction is what happens when disclosure fails.
The exemption is narrow on purpose — a criterion's *own* terms, on the signing path, one line — and
it is not a licence for gate apparatus generally, which is what most of the total above is.

Two things are **not** paydown, stated so they cannot be attempted:

- **Deleting a comment that records a measured cost.** The comment is the record; removing it
  buys a line by destroying the reason the line was spent.
- **Manufacturing a library fix to balance the ledger.** The cap asks for substance shipped, and
  a fix written to move a counter is apparatus wearing the other term's name.

The honest forms are a **lift** (two implementations become one, as in `25e8a86` and `ba6f286`)
and shipping a routine or kernel that the apparatus already exists to measure.

## How much of the total a lift can still reach: measured, 2026-09-01

Before the `hosts_lines` row above was cut, the tree was measured for what else a lift could take.
The answer bounds the remaining paydown, so it belongs beside the total rather than in a comment:

- **Composition.** The 16466 lines under the shell term — all 31 files, every one of them under
  `scripts/` — are **8116 code / 7580 comment / 770 blank**, i.e. **46.0% comment**. Counted by
  whole line, so a trailing `# …` on a command counts as code and the comment share is a lower
  bound. The *code* in `scripts/` (8116) is smaller than the library term (8964); the
  ratio is above 1 because of the prose. That prose is what the cap's own carve-out authorises
  (*"a fix whose honest form is a comment is still allowed; it just spends budget"*), and the two
  non-paydowns above forbid reclaiming it.
- **Dead code: zero.** No function in `scripts/` is uncalled. The first pass reported two in
  `detach.sh` and both were false positives — the caller was `run) [[ $# -ge 1 ]] || die "…";
  cmd_run "$@" ;;`, and a comment-stripper that split on `#` truncated the line at `$#`.
- **Duplicate functions: one, six lines** (`field` in `gate-lib.sh` against `fieldof` in
  `provision-openblas.sh`, which does not source it).
- **Repeated blocks of six lines or more: ~141 code lines** in total, upper bound, counting every
  occurrence beyond the first.

So the outstanding total is **spent apparatus, not redundancy**, and it cannot be paid down to zero
by lifting: the reachable ceiling is on the order of 150 lines against 817 owed. The trend reverses
by shipping substance or by removing a capability, and the second is not the ledger's call to make.

## Ruled 2026-09-01: the 817 stands, and no capability gets cut

The decision the measurement above asked for, answered the same day, and it changes what this
whole file means:

> *"No capability gets cut… The debt is **spent apparatus, not redundancy** — every line bought a
> defect found or a verdict made honest. Cutting a working, measured capability to move a ratio
> would be rule 22's letter-over-mechanism error committed against our own tooling: the ratio's
> *mechanism* is 'apparatus proportionate to substance,' and the correct payment is the
> denominator — **the ratio reverses by shipping v0.2.0 and v0.3.0**, whose refactor, NEON kernels,
> and f64 add library lines by the thousand… A ledger's job is honesty, not thinness."*

Three consequences, and they bind:

1. **The 817 is a recorded figure with no deletion mandate attached.** It stays measured, itemized
   and re-derivable; it is no longer a queue of work. A future session that opens this file looking
   for lines to remove is looking for the wrong thing — see the two non-paydowns above, of which
   this ruling is now effectively the third and largest.
2. **The binding discipline is unchanged**: apparatus grows only in a session that also lands a
   routine, a kernel or a library fix. What was retired is the *deletion* obligation, not the cap.
3. **The ratio is re-read at each milestone**, against a denominator that will have moved. `#131`
   is not closed by paying 817 down; it is closed by v0.2.0's library term.

The reasoning is DESIGN.md §5 rule 22 applied to this ledger's own criterion: the shorthand is a
line count against a directory, the mechanism it stands for is proportion between apparatus and
shipped substance, and a criterion is applied by the mechanism it names. Deleting a gate criterion
to move the numerator satisfies the wording while inverting the mechanism — the tree would measure
better and see less. `hosts_lines` (`5cdcbc3`) is the shape that is still wanted, and the reason is
that it *removed a defect class while shrinking*: 22 sites where an unconfigured fleet ran a loop
body once with `host=""`. A paydown that only removes lines has no such second term.
| 2026-10-11 | `9a5e2f5`…this commit (#165's re-basing) | **+224** | **not continued — see the `ceil8` row above** | **Five commits in one row, four of which went unbooked, and A DEFINITION ERROR THAT MADE MY FIRST READING 61 LINES TOO HIGH.** Measured with the counter in a clean worktree at every rev in the span, not from the working tree: `9ebf34a` **18912** (the last booked figure) → `9a5e2f5` **18941** (**+29**) → `838a223` **18959** (**+18**) → `d59f8b2` **18959** (**+0**) → `6a29865` **18959** (+0) → `d0496df` **19002** (**+43**) → `09dc3a2` **19002** (+0) → this commit **19136** (**+134**). **THE DEFINITION ERROR, because it would have made this row wrong by a quantity larger than two of its commits:** I first swept the span with `git diff --numstat -- scripts/` and read **+151** against the counter's **+90**. A `scripts/` *directory* diff is not this ledger's shell term — `scripts/` holds the TSV data this phase keeps adding (`readme-archives.tsv`'s 19 provenance rows, `host-baselines.tsv`'s 12 landed share baselines), and the term counts shell BY CONTENT since `#131`. The 61-line gap is exactly those data rows: 43 at `9a5e2f5`, 6 at `838a223`, 12 at `d59f8b2` — the commit whose entire content is registry rows and which correctly costs the ratio **nothing**. Localized by measuring every rev rather than by arguing about the total, which is the only reason it is a located discrepancy and not an unexplained one. **This commit's +134, agreed by two instruments:** the counter (19002 → 19136) and `git diff --numstat` over the three files, which here are all shell so the two definitions coincide — `readme-pooled.sh` **+50** (new: pools each host's canonical archives through `benchci`, emitting median/lo/hi/N per row), `readme-numbers.sh` **+47/−14** net **+33** after a comment trim that is output-neutral by construction, `baseline-test.sh` **+37** (five controls, eight mutations, each driven red; 120 → 125 ok). **WHAT THE SPEND BOUGHT, since the second term is what this ledger asks for:** 45 of 45 published points now lie inside their own printed CI, against 36 of 40 before with 5 rows carrying no interval at all — and the deletion of `est()`, `an`, `bn8`, `cn`, `c8` and `p8` means no published figure in the generator is log-derived any more. **THE CAP IS NOT SATISFIED AT THE SESSION LEVEL AND I AM NOT GRANTING MYSELF THE EXEMPTION.** `CLAUDE.md`'s rule is per-session and conditions net `scripts/` growth on also landing a routine, a kernel or a library fix; this span landed none — it is provenance, a published-artifact correction and their controls, with `internal/` untouched throughout. The closing note above says permanent instrument work is what the numbers rest on and should not stall for ledger optics, and `be6cca9`/`4dd6334` are the precedent for a ruled exemption, but both of those were *granted*, not assumed. **RULED 2026-10-11, the call delegated to me: NO exemption, because the cap was never engaged** (`docs/rulings.md`, "The apparatus cap and a defect in the published evidence"). 177 of the 224 are disclosure amendments under `be6cca9`'s existing precedent — `d0496df`'s **+43** fixed a criterion that printed a false statement about its own method, and this commit's **+134** fixed a published table in which 5 rows carried no interval and 4 of the other 40 put their point outside their own bracket. The remaining **47** are the manifest and regeneration those two presuppose and are not severable from them. **The spend stays booked at +224 regardless** — an exemption changes what is owed, never what was spent, and this column is the spend. **What binds the ruling narrow:** it is keyed to a defect in PUBLISHED output with a measured witness (the 4-of-40 count; the `ref CI [, ]` line in every judged arm64 log), so a later span without one inherits nothing. **AND THE CAP'S TEXT IS AMENDED, so no later session re-litigates this:** flagged for Scott, delegated back, and taken the same day — `CLAUDE.md` now credits published-evidence correctness as a fourth credit beside a routine, a kernel and a library fix, gated on the measured witness above and on the claim being recorded in `docs/rulings.md`. The same edit fixed the cap's **unit**: it read `scripts/` while the counter that enforces it measures shell by content, which is exactly the +151-vs-+90 error this row is about — the rule and its instrument disagreed about what they were counting, and the rule was the wrong one. |
| 2026-10-21 | #179's judged tier | **+28** | **not continued — see the `ceil8` row above** | Measured with the counter: **19177 → 19205**. `gate-p5.sh` gains the per-arch `P5_L1_JUDGED` tier, the skip before `baseline_state`, and the REPORTED line. `baseline-test.sh` gains four controls, each driven red. `remote.sh` +1 so `reported()`'s comment names its second use rather than mislabelling it. **No credit claimed.** It's not a published-evidence fix (no published row was wrong), and no library change rides with it. The gate change is booked as owed against this session's earlier library work on #37, which is the same-session reading the cap is written at, and that reading is disclosed rather than assumed. |
| 2026-10-21 | the L1 bar takes criterion 9's whole rule | **+40** | **not continued — see the `ceil8` row above** | Measured with the counter: **19205 → 19245**. `gate-lib.sh` gains `l1_bucket`, the decision factored out so the suite can drive it (the `peak_bucket` precedent). `gate-p5.sh` routes the registered L1 arm through it and replaces a bar comment that had become false. `baseline-test.sh` gains seven controls, each driven red, plus a positive control on the probe. **No credit claimed.** Arguably this is a correction to published evidence, since the gate was printing regressions that weren't, but the credit needs a *published* claim and a gate verdict isn't one, so I'm not reading it in. Booked as owed against this session's #37 library work. The registry and witness rows land as data and cost the term nothing. |
| 2026-10-29 | the README caption states the bar its judging logs state (#199) | **+19** | **not continued — see the `ceil8` row above** | Measured with the counter: **19459 → 19478**. `readme-numbers.sh` takes the fleet bar from the judging logs (`(>= X%, the fleet bar`), names the registered-baseline bar where a host was judged by one, classifies the NOISE-LIMITED REPORTED form, and aborts on any verdict it cannot classify. **Published-evidence credit**, witness in `docs/rulings.md` (2026-10-29): since `1d5b568` the caption attributed **20 of 20** published pairs to a 42.8% bar that judged **none** of them. |
| 2026-10-29 | the caption names each recorded pair's own era, and pooling per era (#196) | **+4** | **not continued — see the `ceil8` row above** | Measured with the counter: **19478 → 19482**. `readme-numbers.sh` reads each BASELINE pair's era off its own verdict line, where it read the first log's, and the pooling sentence no longer says the runs are "of one era". **Published-evidence credit**, witness in `docs/rulings.md` (2026-10-29, second entry). |
| 2026-10-29 | the KEEL_ELEM=f64 arms of gate-p3/p4/p5 (#193, Stage B) | **+111** | **not continued — see the `ceil8` row above** | Measured with the counter: **19482 → 19593**. Spent in the session that landed #192's float64 library (Level 1, 2, 3 and the blas.Float64 adapter), so within the cap. One element block per gate (the gate-p2 pattern); gate-lib's `reg_file`/`kern_key`, the D arms of `flops_expect`/`flops_formula`, `audit_ipf_tile` and the BCE package list; the `-f64.tsv` registries are data, not shell. float32 paths are unchanged when `KEEL_ELEM` is unset; shellcheck counts are unchanged in all four files. |
| 2026-10-29 | four gate workloads routed through the hosts' pueue queues (#193) | **+31** | **not continued — see the `ceil8` row above** | Measured with the counter: **19593 → 19624**. `remote_run` (remote.sh) wraps a host-side command for `remote_exec`'s supervision, and `KEEL_REMOTE_GROUP` names the group. It routes the gate-p3 OpenBLAS coretype sweep and reference run (measured), the native OpenBLAS harness build (build) and gate-p5's `-race` run (build), all of which went over bare ssh, outside pueue (Scott, 2026-10-29). A fix to how measurements are taken on shared hosts, not new apparatus. |
| 2026-10-31 | float64 README rows published; criterion 9 lifted at f64 and made to read the README figure (#203) | **+59** | **not continued — see the `ceil8` row above** | Measured with the counter: **19624 → 19683** (+1 at merge review: the float64 caption's log list in argument order). `readme-numbers.sh`/`readme-pooled.sh` go element-aware from `KEEL_ELEM` (markers, routines, row families, `-f64` registries), with verdicts in argument order, not hash order. gate-p5 reads the element's block, its stray scan accepts both blocks, and a row must sit in its own reference CI. docs-gen renders both blocks, with gate-docs fixtures for the second. `readme-archives-f64.tsv`'s 12 rows are data. **Published-evidence credit**, witness in `docs/rulings.md` (2026-10-31): the float32 caption called 6 of 6 per-host share ranges table-derived, and 2 of them joined two runs. |
| 2026-11-03 | the README generator lets a NOISE-LIMITED reading yield to the owning log's verdict, naming the split (#142) | **+9** | **not continued — see the `ceil8` row above** | Measured with the counter: **19683 → 19692**. Ruled in session, recorded in `docs/rulings.md` (2026-11-03). Not a credit claim: nothing published was wrong. Paid by `7b6f612`, which widened KCDeep to every AVX-512 host. |
| 2026-11-05 | era famax's fleet bar retired for per-host baselines on V1/V2 (#206, ruled) | **+6** | **not continued — see the `ceil8` row above** | Measured with the counter: **19692 → 19698**. The famax case empties `CEIL_FRACTION`/`CEIL_DERIVED_FROM` and names why in the criterion's preamble. Permanent gate correctness, paid by `64073d7` (the balanced partition, a library change) in the same campaign. |
| 2026-12-20 | the arm64 ceiling raced per process between fo and fo2 (#210, ruled (d)) | **+9** | **not continued — see the `ceil8` row above** | Measured with the counter: **19698 → 19707**. `ceiling_race` (gate-lib.sh) echoes the race winner from `require_bench` and gate-p2; gate-p2's maximality loop reads `FAMILY_MEMBERS` (arm64 adds `fo2`); +1 baseline-test assertion that `fomax` is provisional. Claimed under the published-evidence credit (`docs/rulings.md`): 18 V1 README rows divide by a ceiling 4.0% under `fo2`'s. Paid alongside the `fo2` member (`internal/vec`). |
| 2026-12-21 | the race keeps fo unless fo2 wins by more than 1%; arm B's own 1% band (#210, ruled) | **+1** | **not continued — see the `ceil8` row above** | Measured with the counter: **19707 → 19708**. gate-p5 gains `README_PEAK_TOL=0.01` (+3), and the arm-B comment it replaces shrinks by 2. The margin itself is in `bench/` (Go). Booked as part of the 2026-12-20 correction (`docs/rulings.md`): arm B is the check that should have caught the 18 V1 rows. No second credit is claimed for that witness. |
| 2026-12-21 | eras fomax/fomax64 land; a suspended bar takes its derivation set; the README caption reads only what its logs state; detach-test unsets TMUX (#210) | **+2** | **not continued — see the `ceil8` row above** | Measured with the counter: **19708 → 19710**. gate-p5's `*)` era arm empties `CEIL_DERIVED_FROM` with `CEIL_FRACTION` (+2 comment). readme-numbers (fleet bar from the logs only, the NONE branch needs no registry verdict, per-host era for the registry count), baseline-test (fomax closed; float64 rows read the f64 era ledger) and detach-test (`unset TMUX`) are each net 0. Paid by the 54 re-derived arm64 README rows (`docs/rulings.md`, 2026-12-21); no second credit claimed. |
