#!/bin/bash
# Copies every Pleuth film to the 1TB drive, in one folder per series, and checks each file.
# Safe to run again: it only fetches what is missing or changed. It never deletes anything.
set -u
ROOT="${1:-/Volumes/1TB HD}"; B=https://pleuth-robot.github.io/marketsengine-media-deck/pleuth/index/films.csv
[ -d "$ROOT/Pleuth-Studio" ] || { echo "Drive not found: $ROOT/Pleuth-Studio"; exit 1; }
D="$ROOT/Pleuth-Studio/Claude-Generated"; mkdir -p "$D"; curl -fsSL "$B" -o "$D/films.csv" || exit 1
python3 - "$ROOT" "$D" <<'P'
import csv,sys,os,hashlib,subprocess,datetime
root,d=sys.argv[1:];R=list(csv.DictReader(open(d+'/films.csv')));ok=bad=0
sha=lambda p:hashlib.sha256(open(p,'rb').read()).hexdigest()
for i,r in enumerate(R,1):
    p=os.path.join(root,r['drive'])
    if '..' in r['drive'] or not r['drive'].startswith('Pleuth-Studio/Claude-Generated/') or not r['watch'].startswith('https://pleuth-robot.github.io/'):continue
    os.makedirs(os.path.dirname(p),exist_ok=True)
    if not (os.path.exists(p) and sha(p)==r['sha256']):subprocess.run(['curl','-fsSL','--retry','3','-o',p,r['watch']])
    good=os.path.exists(p) and sha(p)==r['sha256'];r['on_drive']='yes' if good else 'not yet';r['checked']=datetime.date.today().isoformat();ok+=good;bad+=not good
    print(f"{i}/{len(R)} {'ok ' if good else 'FAILED '}{r['title']}",flush=True)
for r in R:r.setdefault('checked','')
w=csv.DictWriter(open(d+'/films.csv','w',newline=''),R[0].keys());w.writeheader();w.writerows(R);print(ok,'films stored and checked,',bad,'failed. List:',d+'/films.csv')
P
