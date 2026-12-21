// Copyright 2026 Scott Friedman
// SPDX-License-Identifier: Apache-2.0

//go:build goexperiment.simd && arm64

package bench

import (
	"fmt"
	"reflect"
	"sync"
	"testing"
	"time"

	"github.com/scttfrdmn/keel/internal/vec"
)

// THE ARM64 CEILING IS RACED, NOT FIXED (#210, ruling (d), 2026-12-20; margin 2026-12-21).
//
// Which loop runs. The "neon" rows of BenchmarkPeak, BenchmarkCeiling/compute,
// BenchmarkFMARoof64 and BenchmarkWideRoof64 run one of the family's two FMA-only loop
// shapes:
//   - fo is neonPeakTile, and runs unless fo2 wins the race by more than raceMargin;
//   - fo2 is the same loop unrolled twice, neonPeakTileU2.
//
// The choice is made once per process by the race below. Neither shape is a ceiling
// everywhere. archive/fo-unroll/ measured:
//   - Neoverse V1: fo2 is flat at 81.3 GFLOP/s. fo reads 78.2 or 80.7, set by its loop's
//     32-byte phase.
//   - Neoverse V3: fo is flat at 103.2. fo2 reads 99.5 in 12 of 13 layouts.
//
// Across 13 layouts, the per-layout max of the two shapes stayed within 0.22% on all three
// hosts, at both elements.
//
// The one exception to peak_test.go's rule. This choice is made in-process and carries no
// confidence interval, which is the only place the denominator's process decides anything.
//   - Why there is a margin: a strict max lost once on V3 (archive/p5-arm64-fomax/, r1
//     ee89bec). There fo2 is bistable, and its fast mode ties fo. A race caught it fast
//     (51.69 against 51.60) and picked it, and the row then measured its slow mode, 49.81:
//     3.5% low. The first version of this comment said the race "cannot lose" on V3; that
//     claim is VOID.
//   - Why 1%: it is gate-p2's maximality tolerance (DESIGN.md P2, 2026-10-27). A member
//     within 1% of the neon row already counts as not beating it, so fo is the max on any
//     host where fo2 cannot beat it by more.
//   - What each host picks: V1 fo2, which won all 22 of its r1 races by 3.9–4.2%. V2 fo, since
//     fo2 is at most 0.43% ahead, inside that tolerance. V3 fo, since fo2's fast mode only
//     ties it.
//   - The margin should also make every process on a host pick the same loop. The r1 re-run
//     tests that (archive/p5-arm64-fomax/prereg.md).
//
// What is printed. The winner and both race rates go out as a keel-ceiling-race line, which
// the gates echo per host (require_bench). The line has no colon after its first word, so it
// is not a benchfmt configuration line and cannot split a benchstat table.
var ceilingRaceLoops = [2]string{"fo", "fo2"}

const (
	raceRounds = 5    // measured rounds; one warm-up round before them is discarded
	raceOps    = 64   // peakItersPerOp ops per loop per round, ~7 ms at 81 GFLOP/s
	raceMargin = 0.01 // fo2 must beat fo by more than this, gate-p2's maximality tolerance
)

// raceBest returns each candidate's best rate over raceRounds rounds, in GFLOP/s.
//
// Each round runs every candidate raceOps ops, and the order reverses each round, so a
// drift during the race cannot favour one candidate by position. Best-of rather than a
// mean, because a ceiling is the fastest a loop runs, and an interruption only ever slows
// a round down.
func raceBest(runs []func(iters int), flopsPerIter []int) []float64 {
	best := make([]float64, len(runs))
	for r := 0; r <= raceRounds; r++ {
		for j := range runs {
			i := j
			if r%2 == 1 {
				i = len(runs) - 1 - j
			}
			t := time.Now()
			for o := 0; o < raceOps; o++ {
				runs[i](peakItersPerOp)
			}
			rate := float64(flopsPerIter[i]) * peakItersPerOp * raceOps / time.Since(t).Seconds() / 1e9
			if r > 0 && rate > best[i] {
				best[i] = rate
			}
		}
	}
	return best
}

// racePick returns 1 only if candidate 1's rate beats candidate 0's by more than
// raceMargin, and 0 otherwise.
func racePick(best []float64) int {
	if best[1] > best[0]*(1+raceMargin) {
		return 1
	}
	return 0
}

// raceWinner races the candidates and returns racePick's index with the keel-ceiling-race
// line.
func raceWinner(elem string, runs []func(iters int), flopsPerIter []int) (int, string) {
	best := raceBest(runs, flopsPerIter)
	w := racePick(best)
	return w, fmt.Sprintf("keel-ceiling-race %s winner=%s %s=%.2f %s=%.2f gflops best-of-%d margin=%g",
		elem, ceilingRaceLoops[w], ceilingRaceLoops[0], best[0], ceilingRaceLoops[1], best[1], raceRounds, raceMargin)
}

// member returns the family member with that name, by index. It panics on an absent
// member: that is a build in which the race has nothing to choose between, and a ceiling
// that quietly kept one loop would be the unraced instrument wearing the raced one's name.
func member[K any](fam []K, name func(K) string, want string) int {
	for i, k := range fam {
		if name(k) == want {
			return i
		}
	}
	panic("bench: ceiling race member " + want + " is not in the NEON family (#210)")
}

var (
	race32, race64 sync.Once
	won32          vec.PeakKernel
	won64          vec.PeakKernel64
)

func init() {
	ceilingPick = func(ks []vec.PeakKernel) []vec.PeakKernel {
		race32.Do(func() {
			fam := vec.PeakFamilyNEON()
			nm := func(k vec.PeakKernel) string { return k.Name }
			var runs []func(int)
			var fpi []int
			var idx []int
			for _, n := range ceilingRaceLoops {
				i := member(fam, nm, n)
				k := fam[i]
				runs = append(runs, func(it int) { peakSink = k.Run(it) })
				fpi = append(fpi, k.FlopsPerIter)
				idx = append(idx, i)
			}
			w, line := raceWinner("f32", runs, fpi)
			won32 = fam[idx[w]]
			fmt.Println(line)
		})
		out := append([]vec.PeakKernel(nil), ks...)
		for i := range out {
			if out[i].Name == vec.BackendNEON {
				out[i] = won32
				out[i].Name = vec.BackendNEON
			}
		}
		return out
	}
	ceilingPick64 = func(ks []vec.PeakKernel64) []vec.PeakKernel64 {
		race64.Do(func() {
			fam := vec.PeakFamilyNEON64()
			nm := func(k vec.PeakKernel64) string { return k.Name }
			var runs []func(int)
			var fpi []int
			var idx []int
			for _, n := range ceilingRaceLoops {
				i := member(fam, nm, n)
				k := fam[i]
				runs = append(runs, func(it int) { peakSink64 = k.Run(it) })
				fpi = append(fpi, k.FlopsPerIter)
				idx = append(idx, i)
			}
			w, line := raceWinner("f64", runs, fpi)
			won64 = fam[idx[w]]
			fmt.Println(line)
		})
		out := append([]vec.PeakKernel64(nil), ks...)
		for i := range out {
			if out[i].Name == vec.BackendNEON {
				out[i] = won64
				out[i].Name = vec.BackendNEON
			}
		}
		return out
	}
}

// TestRaceWinnerPicksTheFasterLoop drives raceWinner with two loops of known relative
// cost, in both orders. A selection that always kept index 0, or kept the slower loop,
// fails one of the two.
func TestRaceWinnerPicksTheFasterLoop(t *testing.T) {
	spin := func(scale int) func(int) {
		return func(n int) {
			s := float32(0)
			for i := 0; i < n*scale; i++ {
				s += 1
			}
			peakSink = s
		}
	}
	fast, slow := spin(1), spin(3)
	if w, line := raceWinner("t", []func(int){slow, fast}, []int{1, 1}); w != 1 {
		t.Errorf("slow, fast: winner %d, want 1 (%s)", w, line)
	}
	if w, line := raceWinner("t", []func(int){fast, slow}, []int{1, 1}); w != 0 {
		t.Errorf("fast, slow: winner %d, want 0 (%s)", w, line)
	}
}

// TestRacePickNeedsTheMargin pins the decision on exact rates, so timing noise cannot flake
// it. The rows are r1's V3 mis-pick (fo2 0.17% ahead, in its fast mode), V2's widest fo2
// lead so far (0.43%), and V1's narrowest (3.9%). A strict max picks fo2 on the first two.
func TestRacePickNeedsTheMargin(t *testing.T) {
	for _, c := range []struct {
		fo, fo2 float64
		want    int
	}{
		{51.60, 51.69, 0},
		{84.20, 84.56, 0},
		{78.20, 81.25, 1},
		{81.25, 78.20, 0},
	} {
		if got := racePick([]float64{c.fo, c.fo2}); got != c.want {
			t.Errorf("fo=%.2f fo2=%.2f: picked %d, want %d (margin %g)", c.fo, c.fo2, got, c.want, raceMargin)
		}
	}
}

// TestCeilingRowsRunARacedMember checks what every ceiling row reads. Each element's
// "neon" row must be a raced member that is still named "neon" and still passes its exact
// witness, and the scalar row must be untouched.
func TestCeilingRowsRunARacedMember(t *testing.T) {
	ks, ks64 := ceilingKernels(), ceilingKernels64()
	if len(ks) != len(vec.PeakKernels()) || len(ks64) != len(vec.PeakKernels64()) {
		t.Fatalf("the race changed the number of ceiling rows: %d/%d, %d/%d", len(ks), len(vec.PeakKernels()), len(ks64), len(vec.PeakKernels64()))
	}
	if ks[0].Name != vec.BackendNEON || ks64[0].Name != vec.BackendNEON {
		t.Fatalf("the raced rows are named %q and %q, want %q", ks[0].Name, ks64[0].Name, vec.BackendNEON)
	}
	if won32.Name != ceilingRaceLoops[0] && won32.Name != ceilingRaceLoops[1] {
		t.Errorf("f32 winner %q is not a raced loop", won32.Name)
	}
	if won64.Name != ceilingRaceLoops[0] && won64.Name != ceilingRaceLoops[1] {
		t.Errorf("f64 winner %q is not a raced loop", won64.Name)
	}
	// A func value has no ==, so the code pointer is what identifies the loop a row runs.
	if reflect.ValueOf(ks[0].Run).Pointer() != reflect.ValueOf(won32.Run).Pointer() ||
		reflect.ValueOf(ks64[0].Run).Pointer() != reflect.ValueOf(won64.Run).Pointer() {
		t.Errorf("a ceiling row does not run its element's race winner (%s, %s)", won32.Name, won64.Name)
	}
	if got, want := ks[0].Run(1001), ks[0].Witness(1001); got != want {
		t.Errorf("f32 raced row: Run(1001) = %v, want %v", got, want)
	}
	if got, want := ks64[0].Run(1001), ks64[0].Witness(1001); got != want {
		t.Errorf("f64 raced row: Run(1001) = %v, want %v", got, want)
	}
	if last := ks[len(ks)-1]; last.Name != vec.BackendScalar || last.Fused {
		t.Errorf("the scalar row changed: %+v", last)
	}
}
