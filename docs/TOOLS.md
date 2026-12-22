# DOS tools reference

## SETUP.EXE

Installer (forked from Open 386MAX's SETUPDOS, see `installer/README.md`).
The default target is `C:\MAXVIEW`.  It extracts the compressed archive
`MAXVIEW.1` from its own directory, sets `FILES=40` in CONFIG.SYS and adds
the program directory to PATH in AUTOEXEC.BAT; both changes are shown first
and the old files are saved (`*.SAV`, `PREINST.BAT`).  Existing `MAXVIEW.CFG`,
`MAXVSET.INI` and `MAXVAUTO.DAT` are kept during upgrades.

```text
SETUP
```

An unattended installation reads `SETUP.INF` from the installer directory:

```text
[Setup]
Unattended=1
Directory=C:\MAXVIEW
ConfigChanges=Save
```

`ConfigChanges=Save` leaves CONFIG.SYS and AUTOEXEC.BAT alone and writes the
changes to `CONFIG.ADD` / `AUTOEXEC.ADD` in the program directory.

## MAXVIEW.EXE

Full-screen program catalogue and launcher. It reads `MAXVIEW.CFG` and
`MAXVSET.INI` in the current directory, optionally loads the two resident
services, changes to the selected working directory, and starts the command
through DOS. F2 displays the selected launch record and retained DVP process
profile; `D` displays system diagnostics. Milestone 0.8 waits for the command
to finish.

## MAXVTSR.COM

Install-once resident compatibility service (`MAXVTSR [/N:n]`:  n network
buffers for IPX and n for NETBIOS, 1-16, default 8). It exposes API version 2.80 and
the implemented pause, foreground task-state, nested critical-section,
foreground keyboard `PUSHKEY` and alternate-video-buffer calls. Running it
again is harmless and reports that it is installed. `API.TXT` documents the
register interface. Resident API 0.36 implements the `HANDLE` caller-stack ABI
for the foreground window and live timers, a bounded four-timer `NEW`/`FREE`
lifecycle, and nonblocking relative/absolute countdown control/query messages.
It also provides two mailbox objects with four copied `WRITE`/`ADDTO` or
referenced `SUBFROM` messages of at most 128 bytes each, nonblocking
count/byte queries, queue erasure, pointer-return
`READ` and `READINTO` for a ready record, plus last-read `ADDR` sender
identity. Empty mailbox waits, task-default mailboxes and panels remain
pending. Base mailbox flags control closed writes and close-time preservation;
32-byte explicit-handle names support `FINDMAIL`. DV/X stream and
expanded-memory modes are not implemented.
Foreground TopView `PRINTC` writes attributed text through the BIOS cursor;
window `AT` positions that cursor through explicit or task-default selection.
Multi-window clipping and private cursor state remain 1.x virtual-console tasks.
The TopView second-level callback service provides sixteen foreground-owned
bits with masked allocation, dispatch and release. Callbacks currently run
synchronously; IRQ-return scheduling depends on the future task scheduler.
`SOUND` supplies a clock-driven 32-entry PIT/PC-speaker queue, including timed
silence and cancellation. Queue saturation remains nonblocking in 0.x.
`OSTACK` and `USTACK` provide a reusable 512-byte foreground API stack with
exact user-stack restoration; the documented interface is not nestable.

## MAXVANSI.COM

Install-once foreground ANSI console. It handles cursor movement (`A`, `B`,
`C`, `D`, `H`, `f`), erase (`J`, `K`), save/restore (`s`, `u`) and basic SGR
colour, bold, blink and reverse-video attributes (`m`) on the `INT 29h` output
path. Direct video-memory output bypasses it.

## MAXVAPP.EXE

Interactive Add/Change/Delete Program editor.

```text
MAXVAPP [/LIST|/CHECK] [/F:file]
```

`/LIST` emits canonical catalogue records. `/CHECK` validates the file and
returns a diagnostic. `/F:` chooses a catalogue other than `MAXVIEW.CFG`.

## MAXVSET.EXE

Interactive global settings editor:  the launcher's options and those of
DESQview's Advanced Setup that MaxView has (Auto Dialer, Colors, Keyboard, Mouse,
Performance, Swapping, Video, Window Positions), one page each.

```text
MAXVSET [/LIST|/CHECK] [/F:file]
```

`/LIST` emits effective key/value settings, `/CHECK` validates them, and `/F:`
selects another settings file.

## MAXVAUTO.EXE

Automatic program setup.

```text
MAXVAUTO [/SCAN|/APPLY|/CHECK] [/F:catalog] [/D:database]
         [/R:directory ...]
```

With no mode it starts the interactive selector. `/SCAN` prints discoveries
without modifying the catalogue. `/APPLY` adds all discoveries. `/CHECK`
validates the rule database. `/F:` and `/D:` select alternate files. Each
repeatable `/R:` adds a recursively searched tree. The current directory and
`PATH` are always considered for scanning.

## MAXVFILE.EXE

Interactive DOS file services and guarded command-line operations.

```text
MAXVFILE [/P:directory]
MAXVFILE /LIST [/P:directory]
MAXVFILE /COPY source destination [/Y]
MAXVFILE /DELETE file /Y
```

In the browser, Enter opens a directory, Backspace goes to its parent, F5
copies, F6 renames, F7 creates a directory and F8 requests deletion. `/LIST`
emits a canonical directory listing. Copy refuses replacement unless `/Y` is
present and refuses self-copy. Command-line deletion requires `/Y` even when
the target exists.

## MAXVMEM.EXE

Read-only memory and backend display.

```text
MAXVMEM [/T]
```

`/T` emits stable key/value output for automated diagnostics. The tool does
not allocate memory or change the Open 386MAX configuration. When resident
API 0.7 or later is loaded, it also reports the total, available and largest
Open MaxView common-memory block in bytes. API 0.14 additionally reports the
current DOS-process allocation and bounded task-system pool in paragraphs.
With the validated Open 386MAX private ABI, `MAX_QPI` and
`MAX_QPI_CONTEXT` report standard QPI function `03h` and `07h` results.

## MAXVDVP.EXE

Validated DESQview Program Information File inspector and importer.

```text
MAXVDVP
MAXVDVP file.dvp [/F:catalog] [/K:key]
MAXVDVP /CHECK|/LIST file.dvp
MAXVDVP /IMPORT file.dvp [/F:catalog] [/K:key]
```

With no filename the 386MAX-style browser lists `.DVP` files in the current
directory. Selecting a file opens the confirmation screen. `/CHECK` verifies
the documented base size, checksum and required fields. `/LIST` prints decoded
base and DESQview 2.x fields. `/IMPORT` adds the basic launch record without
interaction. `/F:` selects another catalogue and `/K:` requests a hotkey.
Colliding hotkeys are replaced automatically; duplicate commands and full
catalogues are rejected. Catalogue updates retain the prior file as `.BAK`.

The catalogue stores title, command/parameters, directory, hotkey and
conventional-memory limits plus a versioned profile containing the decoded
scheduler, video, EMS, serial and protection fields. Later 1.x scheduler and
VM work will enforce those profile values; importing them does not silently
claim that they are active today.

## DVPROBE.EXE

Developer diagnostic for the resident DESQview-compatible calls and the
Open 386MAX backend query. It exercises pause, critical nesting and alternate
video-buffer behaviour and keyboard-mouse mode, exhausts and releases the
bounded task-memory pool,
checks common-memory, conventional/expanded status and `PROCESSMEM`
accounting, validates physical `DBGPOKE` output, the foreground task object and
its `DOSUSER`, `OBJNEXT` and `WININFO` metadata, exercises global and targeted
keyboard injection, verifies the resident installation path, and prints a
pass/fail report. Its backend line includes the negotiated QPI version and
active page-table frame. It rejects an empty token, allocates and clones one
context, verifies guarded master-PIC calldown installation, one injected IRQ0
callback and ordered removal, rejects root release and a second outstanding clone, verifies a
switch to that clone, refuses to free it while active, verifies restoration of
the captured root, commits a four-entry owned private-page mapping table,
verifies that it persists in the inactive clone across a root/clone switch,
restores it out of order and then releases all four pool pages and the clone.

## qipinfo.py

Host-side metadata inventory tool:

```sh
python3 tools/qipinfo.py /path/to/DESQVIEW.QIP
```

It reads the QIP directory only. It deliberately does not extract, copy or
redistribute proprietary payloads.
