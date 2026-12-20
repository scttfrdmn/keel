# python3 tabulate.py run-7186e4f.log loop-phase.txt: per-binary medians (6 samples: 2 passes x 3), each
# member's loop phase (mod 32) beside it, and per-phase means. Phase is the tile the member's runner calls.
import sys,re,collections,statistics as st
rows=collections.defaultdict(list)
for l in open(sys.argv[1]):
    p=l.split()
    if not l.startswith("keel-") or "GFLOP/s" not in p: continue
    rows[(p[0],p[2],p[3])].append(float(p[p.index("GFLOP/s")-1]))
ph={}
for l in open(sys.argv[2]):
    b=l.split()[0]
    for f,m in re.findall(r"(neonPeakTile\w*): .*?loop%32=(\d+)",l): ph[(b,f)]=int(m)
bins="d0 d3 d4 d5 s1 s2 s3 s4 s5 s6 s7 s8 s9".split()
cols=[("peak","BenchmarkPeak/neon",None),("fo","BenchmarkFMAFamily/f32/fo","neonPeakTile"),
      ("fo2","BenchmarkFMAFamily/f32/fo2","neonPeakTileU2"),("x44","BenchmarkFMAFamily/f32/x44",None),
      ("shared","BenchmarkFMAFamily/f32/shared",None),("fo.d","BenchmarkFMAFamily/f64/fo","neonPeakTileD"),
      ("fo2.d","BenchmarkFMAFamily/f64/fo2","neonPeakTileU2D"),("x44.d","BenchmarkFMAFamily/f64/x44",None),
      ("shared.d","BenchmarkFMAFamily/f64/shared",None),("k5x16","BenchmarkKernel/5x16-pb/neon/kc=128",None)]
for h,cpu in [("keel-gvt3","V1"),("keel-gvt4","V2"),("keel-gvt5","V3")]:
    print(f"== {h} ({cpu}) median GFLOP/s over 6 samples [min-max], @phase where the member has one")
    print("bin "+"".join(f"{c:>22}" for c,_,_ in cols))
    for b in bins:
        cells=[]
        for c,n,f in cols:
            v=rows[(h,b,n)]
            s=f"{st.median(v):.2f}[{min(v):.1f}-{max(v):.1f}]" if len(v)==6 else f"n={len(v)}"
            cells.append(s+(f"@{ph[(b,f)]}" if f else ""))
        print(f"{b:3} "+"".join(f"{x:>22}" for x in cells))
    for c,n,f in cols:
        meds={b:st.median(rows[(h,b,n)]) for b in bins}
        lo,hi=min(meds.values()),max(meds.values())
        line=f"   {c:8} spread {100*(hi-lo)/lo:5.2f}%  min {lo:.2f} max {hi:.2f}"
        if f:
            for m in (4,20):
                g=[meds[b] for b in bins if ph[(b,f)]==m]
                line+=f"  | @{m}: n={len(g)} min {min(g):.2f} max {max(g):.2f}"
        print(line)
    for a,b2 in [("fo","fo2"),("fo.d","fo2.d")]:
        na=dict((c,n) for c,n,_ in cols)
        d=[100*(st.median(rows[(h,b,na[b2])])-st.median(rows[(h,b,na[a])]))/st.median(rows[(h,b,na[a])]) for b in bins]
        print(f"   {b2} vs {a} per binary: min {min(d):+.2f}% max {max(d):+.2f}%")
