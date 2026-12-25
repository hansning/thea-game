#!/bin/bash
# Finds slow spots: walks Thea all over the farm or the area map and guesses the
# R36's frame times along the way (estimate.sh stands still, so it misses them).
#   bash tools/r36/walk.sh [farm|map|village] [game folder, default: this one]
# STEP = pixels a frame, GAP = tiles between rows, AT = "cols,rows" from the farm (map only),
# NOJIT=1 = without LuaJIT's compiler, as the R36's own logs suggest it runs.
# PROF=3 lists which functions the frames over 3 ms here were in. Needs love and xvfb-run.
export WHERE="${1:-farm}"
HERE="$(cd "$(dirname "$0")" && pwd)"
SRC="${2:-$HERE/../..}"
W="$(mktemp -d)"
cp -r "$SRC"/{main.lua,conf.lua,src,data,assets} "$W"/ && cat "$HERE/walk.lua" >> "$W/main.lua"
export XDG_DATA_HOME="$W/save" OUT="${OUT:-$W/walk.csv}" STEP="${STEP:-2.6}" GAP="${GAP:-16}"
timeout 100 xvfb-run -a -s "-screen 0 800x800x24" love "$W" 2>/dev/null | grep -vE '^(SLOW|SPEED|ALSA|Could not open)'
python3 - "$OUT" <<'PY'
import csv,sys
for f in sys.argv[1:]:
    R=[r for r in csv.DictReader(open(f)) if r.get('busy')][100:]
    T=[(float(r['up'])+float(r['draw']))*15.7+int(r['calls'])*.0252+2 for r in R]
    n=len(T); w=sorted((sum(T[i:i+20])/20,int(float(R[i]['x'])/24),int(float(R[i]['y'])/24),sum(int(r['calls']) for r in R[i:i+20])//20) for i in range(0,n-20,20))
    print(f,n,'est ms med %.0f mean %.0f; >50ms %.2f%%; >80ms %.2f%%; max %.0f'%(sorted(T)[n//2],sum(T)/n,100*sum(t>50 for t in T)/n,100*sum(t>80 for t in T)/n,max(T)),'worst runs',[(round(1000/x[0]),)+x[1:] for x in w[-6:]])
    by={}
    for t,r in zip(T,R): by.setdefault(r['busy'] or 'nothing special',[]).append(t)
    for b,L in sorted(by.items()): L.sort(); print('  %s: %d frames, mean %.0f ms, one in 20 over %.0f, max %.0f'%(b,len(L),sum(L)/len(L),L[int(len(L)*.95)],L[-1]))
    for lap in sorted({r['lap'] for r in R}):           # LAPS=2: new ground, then the same ground again
        L=[t for t,r in zip(T,R) if r['lap']==lap]; print('  lap',lap,'mean %.0f ms; >50ms %.2f%%; >80ms %.2f%%'%(sum(L)/len(L),100*sum(t>50 for t in L)/len(L),100*sum(t>80 for t in L)/len(L)))
PY
rm -rf "$W"
