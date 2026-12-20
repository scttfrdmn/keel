# python3 tabulate.py <rows>, where the rows are run-f9c66b0.log's 'keel-gvtN pP BIN Benchmark...' lines
import sys,collections,statistics as st
rows=collections.defaultdict(list)
for f in sys.argv[1:]:
    for l in open(f):
        p=l.split()
        h,ps,b,name=p[0],p[1],p[2],p[3]
        for i,t in enumerate(p):
            if t=='GFLOP/s': rows[(h,b,name)].append(float(p[i-1]))
bins="d0 d3 d4 d5 s1 s2 s3 s4 s5 s6 s7 s8 s9".split()
names=["BenchmarkPeak/neon","BenchmarkFMAFamily/f32/fo","BenchmarkFMAFamily/f32/x44","BenchmarkFMAFamily/f32/shared","BenchmarkKernel/5x16-pb/neon/kc=128","BenchmarkKernel/7x12-pb/neon/kc=128"]
short=["peak","fo","x44","shared","k5x16","k7x12"]
for h in ["keel-gvt3","keel-gvt4","keel-gvt5"]:
    print("==",h, "median GFLOP/s over 6 samples (2 passes x 3) [min-max]")
    print("bin  "+"  ".join(f"{s:>16}" for s in short))
    for b in bins:
        cells=[]
        for n in names:
            v=rows[(h,b,n)]
            cells.append(f"{st.median(v):7.2f}[{min(v):.1f}-{max(v):.1f}]" if v else "-")
        print(f"{b:4} "+"  ".join(f"{c:>16}" for c in cells))
    for n,s in zip(names,short):
        meds=[st.median(rows[(h,b,n)]) for b in bins]
        print(f"   {s}: across-binary spread {100*(max(meds)-min(meds))/min(meds):.2f}%  (min {min(meds):.2f} max {max(meds):.2f})")
