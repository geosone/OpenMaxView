#!/bin/bash
# MaxView against DESQview 2.80:  the scenarios of tests/qemu/mvtest.sh in
# two DESQview windows (DESQview on Open 386MAX, as Open386MAX's
# linux/test/desqview.sh runs it) and in MaxView tasks; the measurements
# side by side.  MaxView must do at least what DESQview does.
#
#   tests/qemu/dvcompare.sh [two|dvapi|cwd|ems|gfx|rtc] [...]   (default: all)
#
#   two    TICK in the background, TICK in the foreground:  lines each
#          (a line a second while it runs)
#   dvapi  DVTASK B (counts) in window 1, DVTASK A (measures) in window 2:
#          BEGINC..ENDC holds the other task, PAUSE gives it more time
#   cwd    CWDPROBE \A and \B:  each window keeps its current directory
#   ems    EMSPROBE A and B:  each window keeps its EMS pages
#   gfx    GFXPROBE (VGA 13h) in window 1, KEYPROBE in window 2, back to
#          window 1:  the screens, the graphics task in the background
#   eof | recover | setpri | pgmint | stop | poswin | diserr
#          EOFPRB, RCVPRB, PRIPRB, PGMPRB (V and C in two windows) and POSWPRB
#          in DESQview windows against the MaxView runs (the results of
#          these API calls, handles masked)
#   kbm    (not in the default run, exploratory, about 5 min)  DVSETUP sets the
#          Keyboard Mouse key to Ctrl, DESQview restarted, KBMPRB in a window:
#          screens and pointer events in build/test-dvcmp/kbm/boot/
#   rtc    RTCPRB (IRQ8 hooked, 64 a second) in window 1, TICK in window 2:
#          the IRQ8s counted after 10 s and after 40 s
#
# DESQview is not free software:  its image stays local (DVIMG, default
# ~/mars/scratch-386max/dvbbs.img, the one of desqview.sh).  MAXROOT as in
# mvtest.sh.  Output:  build/test-dvcmp/<case>/ (DESQview runs), the
# MaxView runs in build/test-qemu/ (mvtest.sh).
set -u
ROOT=$(cd "$(dirname "$0")/../.." && pwd)
MAXROOT=${MAXROOT:-$(cd "$ROOT/../Open386MAX" && pwd)}
OUT=$ROOT/build/test-dvcmp
MVOUT=$ROOT/build/test-qemu
DVIMG=${DVIMG:-$HOME/mars/scratch-386max/dvbbs.img}
TICK=$MAXROOT/build/TESTS/TICK.EXE
export MTOOLS_SKIP_CHECK=1
CASES=${*:-two dvapi cwd ems gfx rtc eof readn lock mbq recover setpri pgmint stop poswin diserr}

[ -s "$DVIMG" ] || { echo "no DESQview image $DVIMG (DVIMG=)"; exit 2; }
[ -s "$TICK" ] || { echo "no $TICK (make -C $MAXROOT TESTS)"; exit 2; }
make -s -C "$ROOT" build/DVTASK.COM build/CWDPROBE.COM build/EMSPROBE.COM \
    build/GFXPROBE.COM build/KEYPROBE.COM build/RTCPRB.COM build/MAXVTSR.COM \
    build/EOFPRB.COM build/RCVPRB.COM build/RDNPRB.COM build/LCKPRB.COM build/MBQPRB.COM build/PRIPRB.COM build/PGMPRB.COM build/STOPPRB.COM build/POSWPRB.COM build/ERRPRB.COM || exit 2
mkdir -p "$OUT"
B=$ROOT/build

# DESQview loaded; open(keys, title):  a window through Open Window
READY='wait:Welcome_to:300 gone:Welcome_to:300 sleep:3'
open() { echo "key:alt wait:Open_Window:60 key:o wait:Big_DOS:60 key:$1 wait:$2:120 sleep:3"; }

dvrun() {   # case, steps, files:  boot DESQview, drive it
    local dir=$OUT/$1
    rm -rf "$dir"; mkdir -p "$dir"
    cp --sparse=always "$DVIMG" "$dir/dv.img"
    KEEP=1 KEEPCFG=1 AUTO='' ACCEL="-accel tcg" XFILES="$3" \
        QEMU_EXTRA="-serial file:$dir/com1.out" STEPS="$2" \
        TESTDIR="$dir/boot" "$MAXROOT/linux/test/dosboot.sh" "$dir/dv.img" \
        > "$dir/dosboot.log" 2>&1
    rm -f "$dir/dv.img"
}
dvfile() {  # case, file
    mtype -i "$OUT/$1/boot/test.img@@32256" ::/$2 2>/dev/null | tr -d '\r'
}
mvfile() {  # mvtest case, file
    mtype -i "$MVOUT/$1/test.img@@32256" ::/$2 2>/dev/null | tr -d '\r'
}
lastn() {   # word:  the number after its last line (stdin)
    awk -v w="$1" '$1 == w {n = $2 + 0} END {print n + 0}'
}
where() {   # word, text dump:  row,col of its first line holding it
    awk -v w="$1" '{i = index($0, w); if (i) {print NR - 1 "," i - 1; exit}}' "$2" 2>/dev/null
}
row() { printf '  %-34s %-22s %s\n' "$1" "$2" "$3"; }

# the DESQview runs, all at once
for c in $CASES; do
case $c in
two)
    dvrun two "$READY $(open d,1 _1__DOS) type:C:\\TICK_C:\\T1.TXT sleep:3 $(open d,1 _2__DOS) type:C:\\TICK_C:\\T2.TXT sleep:30 text:run" "$TICK" & ;;
dvapi)
    dvrun dvapi "$READY $(open d,1 _1__DOS) type:C:\\DVTASK_B_C:\\D2.TXT sleep:3 $(open d,1 _2__DOS) type:C:\\DVTASK_A_C:\\D1.TXT sleep:40 text:run" "$B/DVTASK.COM" & ;;
cwd)
    dvrun cwd "$READY $(open d,1 _1__DOS) type:MD_C:\\A type:MD_C:\\B type:C:\\CWDPROBE_\\A_C:\\W1.TXT sleep:2 $(open d,1 _2__DOS) type:C:\\CWDPROBE_\\B_C:\\W2.TXT sleep:30 text:run" "$B/CWDPROBE.COM" & ;;
ems)
    # (Big DOS windows:  the DOS window's DVP has no EMS)
    dvrun ems "$READY $(open b,d Version_6.22) type:C:\\EMSPROBE_C:\\E1.TXT_A sleep:2 $(open b,d Version_6.22) type:C:\\EMSPROBE_C:\\E2.TXT_B sleep:30 text:run" "$B/EMSPROBE.COM" & ;;
gfx)
    dvrun gfx "$READY $(open d,1 _1__DOS) type:C:\\GFXPROBE_C:\\G1.TXT sleep:6 shot:gfx1 $(open d,1 _2__DOS) type:C:\\KEYPROBE_C:\\K2.TXT_D wait:keyprobe_D_ready:30 text:fg2 sleep:6 key:alt sleep:2 key:s sleep:2 key:1 sleep:4 shot:gfx3 key:dot sleep:4 text:run" "$B/GFXPROBE.COM $B/KEYPROBE.COM" & ;;
rtc)
    dvrun rtc "$READY $(open d,1 _1__DOS) type:C:\\RTCPRB_C:\\R.TXT_40 wait:rtcprb_ready:30 sleep:2 $(open d,1 _2__DOS) type:C:\\TICK_C:\\T.TXT sleep:50 text:run" "$B/RTCPRB.COM $TICK" & ;;
kbm)
    dvrun kbm "$READY $(open d,1 _1__DOS) type:C:\\DV\\DVSETUP sleep:8 key:ret sleep:3 key:k sleep:3 key:tab,tab,tab,tab,tab,tab sleep:1 key:y sleep:2 key:tab,tab,tab,tab,tab,tab,tab,tab,tab,tab sleep:1 key:c sleep:1 text:u1 key:ret sleep:2 text:u2 key:ret sleep:2 text:u3 key:ret sleep:2 text:u4 key:ret sleep:2 text:u5 key:q sleep:2 key:y sleep:6 type:DV sleep:15 $(open d,1 _1__DOS) type:ECHO_HELLO sleep:1 type:C:\\KBMPRB_C:\\P1.TXT sleep:6 text:p0 key:ctrl sleep:2 key:right,right,right,right,right,down,down sleep:1 text:e0 key:shift sleep:2 text:e1 key:shift_r sleep:2 text:e2 key:alt sleep:2 text:e3 key:alt_r sleep:2 text:e4 key:ctrl_r sleep:2 text:e5 key:kp_enter sleep:2 text:e6 key:tab sleep:2 text:e7 key:esc sleep:2 text:e8" "$B/KBMPRB.COM" &
    ;;
eof)
    dvrun eof "$READY $(open d,1 _1__DOS) type:C:\\EOFPRB_C:\\E.TXT sleep:8 text:run" "$B/EOFPRB.COM" & ;;
readn)
    dvrun readn "$READY $(open d,1 _1__DOS) type:C:\\RDNPRB_C:\\N.TXT sleep:8 text:run" "$B/RDNPRB.COM" & ;;
recover)
    dvrun recover "$READY $(open d,1 _1__DOS) type:C:\\RCVPRB_C:\\R.TXT sleep:8 text:run" "$B/RCVPRB.COM" & ;;
setpri)
    dvrun setpri "$READY $(open d,1 _1__DOS) type:C:\\PRIPRB_C:\\P.TXT sleep:8 text:run" "$B/PRIPRB.COM" & ;;
pgmint)
    dvrun pgmint "$READY $(open d,1 _1__DOS) type:C:\\PGMPRB_V_C:\\V.TXT sleep:3 $(open d,1 _2__DOS) type:C:\\PGMPRB_C_C:\\C.TXT sleep:30 text:run" "$B/PGMPRB.COM" & ;;
stop)
    dvrun stop "$READY $(open d,1 _1__DOS) type:C:\\STOPPRB_V_C:\\V.TXT sleep:3 $(open d,1 _2__DOS) type:C:\\STOPPRB_C_C:\\C.TXT sleep:40 text:run" "$B/STOPPRB.COM" & ;;
mbq)
    dvrun mbq "$READY $(open d,1 _1__DOS) type:C:\\MBQPRB_C:\\M.TXT sleep:10 text:run" "$B/MBQPRB.COM" & ;;
lock)
    dvrun lock "$READY $(open d,1 _1__DOS) type:C:\\LCKPRB_V_C:\\V.TXT sleep:3 $(open d,1 _2__DOS) type:C:\\LCKPRB_C_C:\\C.TXT sleep:50 text:run" "$B/LCKPRB.COM" & ;;
poswin)
    dvrun poswin "$READY $(open d,1 _1__DOS) type:C:\\POSWPRB_C:\\P1.TXT wait:hello:60 sleep:1 text:pw0 sleep:5 text:pw1 shot:ps1 sleep:5 text:pw2 shot:ps2 sleep:3" "$B/POSWPRB.COM" &
    ;;
diserr)
    dvrun diserr "$READY $(open d,1 _1__DOS) type:C:\\ERRPRB_C:\\E.TXT wait:second_line:30 sleep:1 text:de1 shot:ds1 key:esc sleep:3 text:de2 type:C:\\ERRPRB_C:\\E2.TXT_S wait:Short:30 sleep:1 text:de3 shot:ds3 key:esc sleep:3 type:C:\\ERRPRB_C:\\E3.TXT_X wait:Explicit:30 sleep:1 text:de4 shot:ds4 key:esc sleep:3 text:de5" "$B/ERRPRB.COM" & ;;
*)  echo "unknown case $c"; exit 2 ;;
esac
done
wait
# the MaxView runs
"$ROOT/tests/qemu/mvtest.sh" $CASES > "$OUT/mvtest.log" 2>&1
mvres=$(tail -1 "$OUT/mvtest.log")

green() {   # share of colour 2 (0,170,0) in a screendump, percent
    python3 -c "
import sys
from PIL import Image
im=Image.open(sys.argv[1]).convert('RGB'); w,h=im.size
n=sum(c for c,(r,g,b) in im.getcolors(w*h) if r<40 and g>150 and b<40)
print(n*100//(w*h))" "$1" 2>/dev/null || echo 0
}

echo "== MaxView against DESQview 2.80 (both on Open 386MAX)"
row "" "DESQview" "MaxView"
for c in $CASES; do
case $c in
two)
    d1=$(dvfile two T1.TXT | lastn tick); d2=$(dvfile two T2.TXT | lastn tick)
    m1=$(mvfile two T1.TXT | lastn tick); m2=$(mvfile two T2.TXT | lastn tick)
    row "two:  lines bg / fg" "$d1 / $d2 (30 s)" "$m1 / $m2 (30 s)" ;;
dvapi)
    for s in dv mv; do
        if [ $s = dv ]; then a=$(dvfile dvapi D1.TXT); b=$(dvfile dvapi D2.TXT)
        else a=$(mvfile dvapi D1.TXT); b=$(mvfile dvapi D2.TXT); fi
        aa=$(echo "$a" | awk '$1 == "app" {print $2}'); ab=$(echo "$b" | awk '$1 == "app" {print $2}')
        # in start order:  DV opens B (window 1) before A, MVRUN starts A first
        if [ $s = dv ]; then app="$ab/$aa"; else app="$aa/$ab"; fi
        crit=$(echo "$a" | awk '$1 == "crit" {print ($2 == $3 ? "held" : "NOT held") ($4 > $3 ? ", runs after" : ", NOT after")}')
        pause=$(echo "$a" | awk '$1 == "pause" && $2 > 0 {printf "x%.1f", $3 / $2}')
        eval "app_$s=\$app crit_$s=\"\$crit\" pause_$s=\$pause"
    done
    row "dvapi:  APPNUM 1st/2nd started" "$app_dv" "$app_mv"
    row "dvapi:  BEGINC..ENDC" "${crit_dv:-?}" "${crit_mv:-?}"
    row "dvapi:  PAUSE (other task's share)" "${pause_dv:-?}" "${pause_mv:-?}"
    row "dvapi:  DV version (2B01h)" "$(dvfile dvapi D1.TXT | awk '$1 == "app" {print $4}')" "$(mvfile dvapi D1.TXT | awk '$1 == "app" {print $4}')"
    row "dvapi:  40:F0h" "$(dvfile dvapi D1.TXT | awk '$1 == "ica" {print $2}')" "$(mvfile dvapi D1.TXT | awk '$1 == "ica" {print $2}')"
    row "dvapi:  error policy (DE15h)" "$(dvfile dvapi D1.TXT | awk '$1 == "err" {print $2}')" "$(mvfile dvapi D1.TXT | awk '$1 == "err" {print $2}')" ;;
cwd)
    row "cwd:  window 1, 2" "$(dvfile cwd W1.TXT), $(dvfile cwd W2.TXT)" \
        "$(mvfile cwd W1.TXT), $(mvfile cwd W2.TXT)" ;;
ems)
    row "ems:  window 1, 2" "$(dvfile ems E1.TXT | tr -s ' '), $(dvfile ems E2.TXT | tr -s ' ')" \
        "$(mvfile ems E1.TXT | tr -s ' '), $(mvfile ems E2.TXT | tr -s ' ')" ;;
gfx)
    dk=no; grep -q 'keyprobe D ready' "$OUT/gfx/boot/fg2.txt" 2>/dev/null && dk=yes
    mk=no; grep -q 'keyprobe D ready' "$MVOUT/gfx/fg2.txt" 2>/dev/null && mk=yes
    row "gfx:  graphics shown (green %)" "$(green $OUT/gfx/boot/gfx1.png)" "$(green $MVOUT/gfx/gfx1.png)"
    row "gfx:  text window after it" "$dk" "$mk"
    row "gfx:  graphics back (green %)" "$(green $OUT/gfx/boot/gfx3.png)" "$(green $MVOUT/gfx/gfx3.png)"
    row "gfx:  GFXPROBE" "$(dvfile gfx G1.TXT)" "$(mvfile gfx G1.TXT)" ;;
rtc)
    rt() { awk '$1 == "rtc" {n++} n == 10 && $1 == "rtc" {a = $2} $1 == "end" {z = $2} END {print a " / " z}'; }
    row "rtc:  IRQ8s after 10 s / 40 s (bg)" "$(dvfile rtc R.TXT | rt)" "$(mvfile rtc R.TXT | rt)" ;;
kbm)
    echo "  kbm:  see build/test-dvcmp/kbm/boot/" ;;
eof)
    row "eof:  window 0/past end, mailbox empty/full" "$(dvfile eof E.TXT | tr '\n' ' ')" "$(mvfile eof E.TXT | tr '\n' ' ')" ;;
readn)
    row "readn:  length/address words, redraw AL" "$(dvfile readn N.TXT | tr '\n' ' ')" "$(mvfile readn N.TXT | tr '\n' ' ')" ;;
recover)
    row "recover:  AL after 81h, 88h, 08h" "$(dvfile recover R.TXT | tr '\n' ' ')" "$(mvfile recover R.TXT | tr '\n' ' ')" ;;
setpri)
    for s in dv mv; do
        if [ $s = dv ]; then t=$(dvfile setpri P.TXT | tr '\n' '|'); else t=$(mvfile setpri P.TXT | tr '\n' '|'); fi
        b=$(echo "$t" | sed -n 's/.*|B \([0-9A-F]*:[0-9A-F]*\)|.*/\1/p'); a=$(echo "$t" | sed -n 's/^A \([0-9A-F]*:[0-9A-F]*\)|.*/\1/p')
        first=other; echo "$t" | grep -q "r1 4 $b" && first=B; echo "$t" | grep -q "r1 4 $a" && first=A
        eval "pri_$s=\"\$(echo \"\$t\" | sed -n 's/.*\\(pri A [0-9A-F]* B [0-9A-F]*\\).*/\\1/p'), first read $first\""
    done
    row "setpri:  GETPRI, first READ 07h" "$pri_dv" "$pri_mv" ;;
pgmint)
    row "pgmint:  order the routines ran" "$(dvfile pgmint V.TXT | awk '$1 == "order" {print $2}')" "$(mvfile pgmint V.TXT | awk '$1 == "order" {print $2}')"
    row "pgmint:  victim counted on after" "$(dvfile pgmint V.TXT | awk '$1 == "ret" {print ($2 > 1000 ? "yes" : "no")}')" "$(mvfile pgmint V.TXT | awk '$1 == "ret" {print ($2 > 1000 ? "yes" : "no")}')" ;;
stop)
    row "stop:  counter 2 s / 4 s after STOP, after START" "$(dvfile stop C.TXT | awk '$1 == "stop" {printf "%s ", ($2 == $3 ? "stands" : "runs")} $1 == "start" {print ($2 > 1000 ? "resumes" : "no")}' | tr '\n' ' ')" "$(mvfile stop C.TXT | awk '$1 == "stop" {printf "%s ", ($2 == $3 ? "stands" : "runs")} $1 == "start" {print ($2 > 1000 ? "resumes" : "no")}' | tr '\n' ' ')"
    row "stop:  victim woken by POSTTASK" "$(dvfile stop V.TXT | awk '$1 == "posted" {print "yes"}')" "$(mvfile stop V.TXT | awk '$1 == "posted" {print "yes"}')" ;;
mbq)
    row "mbq:  timer, mailbox, the two READ 07h" "$(dvfile mbq M.TXT | tr '\n' ' ')" "$(mvfile mbq M.TXT | tr '\n' ' ')" ;;
lock)
    row "lock:  C's file (found, locking, waited ticks)" "$(dvfile lock C.TXT | tr '\n' ' ')" "$(mvfile lock C.TXT | tr '\n' ' ')" ;;
poswin)
    # pw1 (centred):  DESQview's window is partly behind the DOS window, so
    # 'world' (its third row) is compared;  pw2 (top left, 1 row and 2 columns
    # more) lies wholly behind the DOS window in DESQview and cannot be seen
    row "poswin:  'hello' (row,col) pw0" "$(where hello "$OUT/poswin/boot/pw0.txt")" "$(where hello "$MVOUT/poswin/pw0.txt")"
    row "poswin:  'world' (row,col) pw1 centred" "$(where world "$OUT/poswin/boot/pw1.txt")" "$(where world "$MVOUT/poswin/pw1.txt")" ;;
diserr)
    for f in ds1 ds3 ds4; do
        case $f in ds1) n="default text";; ds3) n="short text";; *) n="30 x 6 asked";; esac
        row "diserr:  window size, $n (cells)" "$("$ROOT/tests/qemu/redsize.py" "$OUT/diserr/boot/$f.png")" "$("$ROOT/tests/qemu/redsize.py" "$MVOUT/diserr/$f.png")"
    done
    row "diserr:  its file" "$(dvfile diserr E.TXT | tr '\n' ' ')" "$(mvfile diserr E.TXT | tr '\n' ' ')" ;;
esac
done
echo "  MaxView checks (mvtest.sh):  $mvres"
