# Open MaxView installer (fork of Open 386MAX's SETUPDOS)

`installer/` starts as a copy of `INSTALL/` of Open 386MAX 9.00 (GPL-3.0, the
Qualitas installer with its logo, dialogs, help, archive extraction and
CONFIG.SYS / AUTOEXEC.BAT handling), plus the three modules it takes from
other projects there (`VERSRET.ASM`, `MULTIME.ASM`, `INS_POS.ASM`).  It is
adapted step by step for Open MaxView:  the product constants, the flow, the
archive `MAXVIEW.1`, the texts, and everything that only concerns 386MAX is
removed.  The libraries (QUILIB, HELPENG, VERLIB) and the build rules stay in
the Open 386MAX tree (`MAXROOT`, as for the other DOS programs here).

    make installer        # build/installer-bin/SETUPDOS.EXE

Step 1 (this commit):  the copy builds here, byte for byte the same program.
