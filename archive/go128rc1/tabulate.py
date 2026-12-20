# python3 tabulate.py janus-rows-7c2e177.txt
import sys,collections,statistics as st
ns=collections.defaultdict(list); per=collections.defaultdict(lambda: collections.defaultdict(list))
for l in open(sys.argv[1]):
    p=l.split(); ps,a,name=p[0],p[1],p[2]
    v=float(p[p.index('ns/op')-1]); ns[(a,name)].append(v); per[(a,name)][ps].append(v)
med=lambda a,n: st.median(ns[(a,n)])
def pr(a,n): return [st.median(per[(a,n)][p]) for p in ('p1','p2','p3')]
print("== PackAfterKernel: (kernel+pack - kernel)/pack, medians of 9")
for k in ('2x32','4x32'):
    b=f"BenchmarkPackAfterKernel/{k}/avx512/"
    for a in ('A0','A1','A2'):
        r=(med(a,b+'kernel+pack')-med(a,b+'kernel'))/med(a,b+'pack')
        rc=(med(a,b+'kernel+copy+pack')-med(a,b+'kernel+copy'))/med(a,b+'pack')
        pp=[(x-y)/z for x,y,z in zip(pr(a,b+'kernel+pack'),pr(a,b+'kernel'),pr(a,b+'pack'))]
        print(f"  {k} {a}: {r:.2f}x  (per-pass {min(pp):.2f}-{max(pp):.2f}); via copy {rc:.2f}x; pack {med(a,b+'pack'):.0f} ns, kernel {med(a,b+'kernel'):.1f} ns")
print("== ns/op medians of 9, and A0 vs A2 / A1 vs A2 (+ = slower than A2), per-pass range of the A0/A2 ratio")
names=sorted({n for (_,n) in ns if not n.startswith('BenchmarkPackAfterKernel')})
for n in names:
    a0,a1,a2=med('A0',n),med('A1',n),med('A2',n)
    rr=[x/y-1 for x,y in zip(pr('A0',n),pr('A2',n))]
    print(f"  {n:52s} A0 {a0:10.1f}  A1 {a1:10.1f}  A2 {a2:10.1f}   A0/A2 {100*(a0/a2-1):+6.2f}% [{100*min(rr):+.2f},{100*max(rr):+.2f}]  A1/A2 {100*(a1/a2-1):+6.2f}%  A0-A2 {a0-a2:+.2f} ns")
