#!/bin/bash
# Installation media of Open MaxView from the output of tools/mkpkg.py:
#
#   tools/mkmedia.sh [MEDIA_DIR [OUT_DIR]]    (make media)
#
# OUT_DIR gets
#   open-maxview-<ver>-disk<n>.img   1.44 MB floppy disks: disk 1 has the
#                                    installer (SETUP.EXE, SETUP.HLP, ...)
#                                    and MAXVIEW.1, disk n MAXVIEW.n
#   open-maxview-<ver>-usb.img       hard disk image (MBR, FAT16) for USB
#                                    sticks: all files in \INSTALL
#   open-maxview-<ver>.iso           CD image: all files in \INSTALL
#   open-maxview-<ver>.zip           all files
# The media hold no DOS (they aren't bootable): start SETUP from DOS.
set -euo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
MEDIA=$(cd "${1:-$ROOT/build/OpenMaxView-media}" && pwd)
OUT=${2:-$ROOT/release/media}; mkdir -p "$OUT"; OUT=$(cd "$OUT" && pwd)
ver=$(tr -d '\r\n ' < "$ROOT/VERSION")
base=$OUT/open-maxview-$ver
mkdir -p "$OUT"
rm -f "$base"-disk*.img "$base"-usb.img "$base".iso "$base".zip

inst=(SETUP.EXE SETUP.HLP SETUP.CFG LICENSE.TXT)
[ -f "$MEDIA/SETUP.INF" ] && inst+=(SETUP.INF)
ext=$(cd "$MEDIA" && ls MAXVIEW.[0-9]* | sort -t. -k2 -n)
all=("${inst[@]}" $ext)

n=0
for e in $ext; do
    n=$((n + 1))
    img=$base-disk$n.img
    mformat -C -f 1440 -v "MAXVIEW_$n" -i "$img" ::
    if [ $n = 1 ]; then
        (cd "$MEDIA" && mcopy -i "$img" "${inst[@]}" "$e" ::/)
    else
        (cd "$MEDIA" && mcopy -i "$img" "$e" ::/)
    fi
    echo "$img: $(mdir -i "$img" -b :: | wc -l) files, $(LC_ALL=C mdir -i "$img" :: | sed -n 's/^ *\([0-9 ]*\) bytes free/\1/p' | tr -d ' ') bytes free"
done

# USB stick image: 32 MB, one FAT16 partition from sector 63
img=$base-usb.img
truncate -s 32M "$img"
echo 'start=63, type=06, bootable' | sfdisk -q "$img"
mkfs.fat -F 16 -n OPENMAXVIEW -h 63 --offset 63 -S 512 "$img" $(( (32 * 1024 * 1024 / 512 - 63) / 2 )) >/dev/null
mmd -i "$img@@32256" ::/INSTALL
(cd "$MEDIA" && mcopy -i "$img@@32256" "${all[@]}" ::/INSTALL/)
echo "$img"

stage=$(mktemp -d)
mkdir "$stage/INSTALL"
(cd "$MEDIA" && cp "${all[@]}" "$stage/INSTALL/")
xorriso -as mkisofs -quiet -V "OPENMAXVIEW" -J -r -o "$base.iso" "$stage"
rm -rf "$stage"
echo "$base.iso"

(cd "$MEDIA" && zip -q -X "$base.zip" "${all[@]}")
echo "$base.zip"
