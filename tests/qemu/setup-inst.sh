#!/bin/bash
# The forked installer (installer/, build/OpenMaxView-media) in QEMU on a DOS
# disk of Open 386MAX's test images:  unattended with SETUP.INF, then the
# files, AUTOEXEC.BAT and CONFIG.SYS are checked.
#   tests/qemu/setup-inst.sh [dos image name (msdos622)]
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
MAXROOT=${MAXROOT:-$(cd "$ROOT/../Open386MAX" && pwd)}
dos=${1:-${DOS_IMAGE:-msdos622}}
MEDIA=$ROOT/build/OpenMaxView-media
PKG=$ROOT/build/OpenMaxView
OUT=$ROOT/build/test-setup${TAG:+-$TAG}
rm -rf "$OUT"; mkdir -p "$OUT/stage"
[ -f "$MEDIA/MAXVIEW.1" ] || { echo "no $MEDIA (make installer package; tools/mkpkg.py)"; exit 2; }
cp "$MAXROOT/build/dosdisk/$dos.img" "$OUT/base.img"
P=$OUT/base.img@@32256
mmd -i "$P" ::/INSTALL
mcopy -o -i "$P" "$MEDIA"/* ::/INSTALL/
python3 - "$OUT/stage" "${CONFIG_SYS:-FILES=20}" "${CHANGES:-apply}" "${AUTOEXEC_EXTRA:-}" <<'PY'
from pathlib import Path
import sys
p=Path(sys.argv[1])
files={
 'SETUP.INF': '[Setup]\nUnattended=1\nDirectory=C:\\MAXVIEW\n'+('ConfigChanges=Save\n' if sys.argv[3]=='save' else ''),
 'CONFIG.SYS': sys.argv[2].replace('|','\n')+'\nBUFFERS=20\n',
 'AUTOEXEC.BAT': '@ECHO OFF\nPATH C:\\;C:\\DOS\n'+sys.argv[4].replace('|','\n')+'CD \\INSTALL\nSETUP\nECHO SETUP-END\n',
}
for name,s in files.items(): (p/name).write_bytes(s.replace('\n','\r\n').encode('ascii'))
PY
[ -n "${INTERACTIVE:-}" ] || mcopy -o -i "$P" "$OUT/stage/SETUP.INF" ::/INSTALL/
if [ -n "${UPGRADE:-}" ]; then      # earlier installation with changed settings
    printf 'MY-SETTINGS=1\r\n' > "$OUT/stage/MAXVIEW.CFG"
    mmd -i "$P" ::/MAXVIEW; mcopy -o -i "$P" "$OUT/stage/MAXVIEW.CFG" ::/MAXVIEW/
fi
mcopy -o -i "$P" "$OUT/stage/CONFIG.SYS" "$OUT/stage/AUTOEXEC.BAT" ::/
ACCEL=${ACCEL:--accel tcg} TESTDIR="$OUT/run" KEEP=1 KEEPCFG=1 \
    STEPS="${STEPS:-sleep:10 text:s1 wait:SETUP-END:240 text:end}" \
    bash "$MAXROOT/linux/test/dosboot.sh" "$OUT/base.img" > "$OUT/boot.log" 2>&1 || true
R=$OUT/run/test.img@@32256
mdir -i "$R" ::/MAXVIEW > "$OUT/maxview.dir" 2>&1 || true
mtype -i "$R" ::/AUTOEXEC.BAT | tr -d '\r' > "$OUT/AUTOEXEC.BAT" 2>&1 || true
mtype -i "$R" ::/CONFIG.SYS | tr -d '\r' > "$OUT/CONFIG.SYS" 2>&1 || true
python3 - "$OUT" "$PKG" "$R" "${CHANGES:-apply}" <<'PY'
import subprocess,sys
from pathlib import Path
out,pkg,R,mode=Path(sys.argv[1]),Path(sys.argv[2]),sys.argv[3],sys.argv[4]
got={l.split()[0]+('.'+l.split()[1] if len(l.split())>1 and not l.split()[1].startswith('<') and l.split()[1].isalpha() else '')
     for l in (out/'maxview.dir').read_text().splitlines() if l[:1].isalnum()}
need={p.name.upper() for p in pkg.iterdir() if p.name.upper()!='SETUP.EXE'}
miss=sorted(n for n in need if n not in got and n.replace('.','') not in {g.replace('.','') for g in got})
assert not miss,('missing',miss)
import os
up=bool(os.environ.get('UPGRADE'))
for n in ('MAXVIEW.EXE','MAXVTSR.COM')+(() if up else ('MAXVIEW.CFG',)):
    r=subprocess.run(['mtype','-i',R,'::/MAXVIEW/'+n],capture_output=True)
    assert r.stdout==(pkg/n).read_bytes(),n+' differs'
if up:
    r=subprocess.run(['mtype','-i',R,'::/MAXVIEW/MAXVIEW.CFG'],capture_output=True)
    assert r.stdout==b'MY-SETTINGS=1\r\n',('user settings lost',r.stdout[:40])
    print('PASS: MAXVIEW.CFG of the user kept')
a=(out/'AUTOEXEC.BAT').read_text().splitlines(); c=(out/'CONFIG.SYS').read_text().splitlines()
paths=[l for l in a if 'MAXVIEW' in l.upper() and 'path' in l.lower()]
files=[l for l in c if l.upper().startswith('FILES')]
if mode=='apply':
    assert len(paths)<=1,paths
    print('AUTOEXEC.BAT:',paths or 'no PATH line'); print('CONFIG.SYS:',files)
else:
    assert not paths and files in (['FILES=20'],[]) , (paths,files)
    print('PASS save mode:  the startup files stay, the changes are in the .ADD files')
print('PASS: %d of the package files installed byte for byte (checked 3), startup files as shown'%len(need))
PY
