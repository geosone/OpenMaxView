# Open MaxView installer (fork of Open 386MAX's SETUPDOS)

`installer/` starts as a copy of `INSTALL/` of Open 386MAX 9.00 (GPL-3.0, the
Qualitas installer with its logo, dialogs, help, archive extraction and
CONFIG.SYS / AUTOEXEC.BAT handling), plus the three modules it takes from
other projects there (`VERSRET.ASM`, `MULTIME.ASM`, `INS_POS.ASM`).  It is
adapted step by step for Open MaxView:  the product constants, the flow, the
archive `MAXVIEW.1`, the texts, and everything that only concerns 386MAX is
removed.  The libraries (QUILIB, HELPENG, VERLIB) and the build rules stay in
the Open 386MAX tree (`MAXROOT`, as for the other DOS programs here).

    make installer        # build/installer-bin/SETUP.EXE, SETUP.HLP
    make media            # + MAXVIEW.1 archive, floppy/USB/ISO/ZIP images

State:  the flow is Open MaxView's (copyright, destination, copy `SETUP.EXE`
and help, extract `MAXVIEW.1`, keep the user's `MAXVIEW.CFG`, `MAXVSET.INI`
and `MAXVAUTO.DAT` on an upgrade, `FILES=40` in CONFIG.SYS and the PATH line
in AUTOEXEC.BAT shown as changes with backups).  `SETUP.INF` answers it
unattended (`[Setup] Unattended=1`, `Directory=`, `ConfigChanges=Save`).
`tools/mkpkg.py` builds the archive (with `tools/qpack.py` from Open 386MAX),
`tools/mkmedia.sh` the media; `tests/qemu/setup-inst.sh` tests it in QEMU
(`UPGRADE=1`, `CHANGES=save`).  The help texts are in `help/` (RTF sources
of Open 386MAX, shortened and reworded).

Unused code of the 386MAX installer (MAXIMIZE, Move'EM, RAM disk, memory
tests, STRIPMGR, serial numbers, ...) is removed function by function with
`tools/deadfuncs.py` (a function that nothing calls; callbacks of the
library stay).  `SETUP.EXE` shrank from 258 KB to 215 KB.  Message texts and
variables that only that code used are still there.
