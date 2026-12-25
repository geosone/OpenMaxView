# Clean-room conformance matrix

This chapter is the implementation inventory for the DESQview 2.80-compatible
1.x goal. It records observable contracts rather than original implementation
details. A checked API row requires independently written tests; detecting a
version number alone is not evidence of compatibility.

## Reference method

Original media may be installed only in an isolated DOS guest and used as a
black box. Probes supply documented inputs and record public register, stack,
screen, timing and file-system results. The same probe is then run against
Open MaxView and its normalized output is compared. Reference executables,
help files, registration data and captured screens are not copied into the
repository.

Ghidra, a debugger or a monitor may be used on Open MaxView itself. They must
not be used to derive code, data structures, strings or control flow from the
proprietary reference. Disassembly and decompilation are outside this
project's clean-room evidence model and cannot close a conformance row.

Reference runs should identify the observed product and version in private
lab notes. DESQview 2.80 is the primary public-API oracle. Older DESQview/386
releases are useful only for version-qualified scheduler, communications and
386 behavior; an older result must not silently override a 2.80 contract.

## Direct TopView-compatible services

| Family | Current state | Missing acceptance evidence |
|---|---|---|
| Presence, `PAUSE`, `GETVER` | Implemented | Multi-task scheduling effect of `PAUSE` |
| `GETMEM`/`PUTMEM` | Bounded foreground implementation | Variable sizes, per-task ownership and exhaustion behavior |
| `PRINTC` | Foreground full-screen text implementation | Multiple windows, clipping and private cursor state |
| `GETBIT`/`FREEBIT`/`SETBIT` | Bounded foreground implementation | Deferred dispatch at the hardware-interrupt return boundary and multi-task `ES` selection |
| `ISOBJ`, `LOCATE`, `GETBUF` | Foreground implementation | Multiple overlapping windows and private video buffers |
| `SOUND` | Bounded foreground implementation | Blocking behavior on the 33rd entry and multi-task speaker ownership |
| `OSTACK`/`USTACK` | Bounded foreground implementation | Long-running interrupt interaction and future per-task stack ownership; nesting is forbidden by the public contract |
| `BEGINC`/`ENDC` | State implemented | Scheduler exclusion across real task switches |
| `STOP`/`START`, `POSTTASK` | Implemented (core; `stop` test:  the counter of a stopped task stands, START resumes it, POSTTASK wakes the OBJECTQ READ; `dvcompare.sh stop`:  the same in DESQview 2.80, measured) | Measurement against DESQview 2.80:  STOP of a task in DOS or in a DV call, subtasks of a stopped task, POSTTASK order against timers and mailboxes |
| `DISPEROR` | Text modes (`diserr` test:  ESC, screen restored, the window's size:  80x4 for the default text, 7x3 for a short one, 32x8 for 30 x 6 asked, the same cells as DESQview 2.80, measured with `dvcompare.sh diserr`) | Not measured against DESQview 2.80:  mouse buttons, graphics modes, several windows at once |
| `PGMINT` | Another task's handle (`pgmint` test:  both routines run, the last one first; the victim counts on) | Only 2 waiting at a time; the routines end with RETF as DESQview 2.80's (`dvcompare.sh pgmint`: same order, the victim counts on); delivery waits while the task is in DOS |
| `POSWIN` | Window objects (`poswin` test:  centred, top left with an offset;  `dvcompare.sh poswin`:  the centred position is the same in DESQview 2.80, measured) | The offset case (it lies behind the DOS window in DESQview and cannot be seen there), the task's own window, clipping at the parent's edge, focus |
| `NEWPROC` | Implemented as `APP_START` (`102Ch`, the host starts the task) | Failure cleanup |
| `KMOUSE` | State implemented | Per-task event synthesis |
| extended `102Eh` allocation | Bounded foreground implementation | Variable sizes beyond the fixed 256-byte slots |

## Object messages (`INT 15h/AH=12h`)

| Message | Current state | Remaining work |
|---|---|---|
| `HANDLE` | Task, timer, mailbox, keyboard, pointer, window and OBJECTQ handles, the task-default selectors BL=01h/03h/05h/07h (tests `objs`, `objq`, `kbd`, `ipc`, `wobj`) | The BL=02h/04h/0Ch/0Dh forms for every class |
| `NEW`/`FREE` | Timer, mailbox, pointer, window (E6h streams) and panel objects (tests `objs`, `pointer`, `wobj`, `panel`) | Keyboard and OBJECTQ classes made by NEW; pool sizes smaller than DESQview's |
| `ADDR` / window `CONNECT` | Mailbox `ADDR` implemented | Multi-task sender identity and attached-window behavior |
| `READ` | Mailbox (waits with PAUSE), timer, keyboard, pointer, OBJECTQ, window and panel (tests `ipc`, `kbd`, `pointer`, `objq`, `panel`) | Only the documented forms are tested, no DESQview 2.80 measurement of every error case |
| `WRITE` | Absolute timers, mailbox records, window streams, pointer positions (tests `ipc`, `wobj`, `wstream`, `pointer`) | Keyboard writes, the other stream modes |
| `SETPRI`/`GETPRI` | Timer, mailbox and pointer handles with BL=00h (`setpri` test:  the later one with the higher priority is read first) | Window handles (task CPU priority), the BL=01h-05h forms, keyboard priority (the keyboard stays last, a POSTTASK first); only a signed word is kept |
| `SIZEOF`/`LEN` | Timer and mailbox subset | Window, keyboard, pointer, panel and OBJECTQ meanings |
| `ADDTO` | Timers and by-value mailbox records | Window data/attribute writes and other object classes |
| `SUBFROM` | Bounded by-reference mailbox records | Object flags and OBJECTQ removal |
| `OPEN`/`CLOSE` | Timer and mailbox subset | Window, keyboard, pointer, panel and OBJECTQ behavior |
| `ERASE` | Timer and mailbox subset | Windows, input queues, pointers and OBJECTQs |
| `STATUS` | Timer/mailbox subset | Keyboard, pointer, panel and OBJECTQ status contracts |
| `EOF` | Window objects (`eof` test:  the cursor past the last row, set by AT, gives 1) and mailboxes (no record gives 1), BL=00h | The task's own window, the BL=01h-03h and 0Ch/0Dh forms; DESQview's meaning for mailboxes is unknown (RBIL: ???), 1 for empty is a guess |
| `AT` | Foreground window implemented | Private-window cursors, alternate stream modes and non-foreground selectors |
| `SETNAME`/`GETNAME` | Bounded explicit-handle implementation | Task-default selectors and names over 32 bytes |
| `READN` | The task's own window, BL=01h (`readn` test, `dvcompare.sh readn`):  length = count, the address of the characters, the cursor stays; DESQview 2.80 gives the same for 5 | MaxView clamps the length to 80 (DESQview returned 200 for 200; READN_SIZE 256 broke the desk test, cause of the TSR size limit unknown, so left at 80); a window object's handle; the characters themselves (both read blanks in the probe) |
| `READINTO` | Ready mailbox records | True blocking/wakeup behavior when empty |
| `REDRAW` | The own window, BL=01h (`readn` test):  AL 00, as DESQview 2.80 | Damage tracking and repaint ordering |
| `LOCK`/`SETESC` | `LOCK` of a mailbox (BL=00h, waits with PAUSE, released by CLOSE) | `SETESC` (keyboard filter callback):  not implemented on purpose, its calling convention is undocumented and the DV Glue library says "not yet tested" (DVGLUE.DOC); `lock` test (`dvcompare.sh lock`):  a second task finds the mailbox by name (`FINDMAIL`), its `LOCK` waits for the holder's `CLOSE` in MaxView (holder 20 s) and in DESQview 2.80 (waited 7.3 s of the remaining hold) |
| `SETFLAGS`/`GETFLAGS` | Mailbox bits 0-2 | DV/X stream, EMS and non-owned modes; keyboard/pointer flags |
| error-recovery messages `80h`-`96h` | As `00h`-`16h` (`recover` test:  `81h`, `88h`), AL = 00h at the return, per task | The error codes 01h-04h (no object check reports them, a bad handle is ignored as before) and DESQview's BH at the return (it is 00h-16h) |
| panel `DIR`/`APPLY` | Implemented as the panel `ADDR` (directory) and `READ` (apply) of the `panel` test, measured against DESQview 2.80 | Fields beyond the library the test uses |

## DESQview-specific services

The implemented `DEh` group covers memory status, foreground identity,
task-state modes, keyboard injection, screen information, process memory,
installation path, named-mailbox lookup, object traversal and versioned window
information. The next public-API probes must cover task/process creation and
control, additional window metadata,
mouse/pointer delivery and version-qualified error behavior. DESQview/X socket
and X-server calls are not part of the local 1.x completion gate.

## System behavior needed for 1.x

| Subsystem | Required result |
|---|---|
| Scheduler | Bounded lifecycle/round-robin policy, register/PIC images and guarded single-clone teardown exist; still required are multiple runnable/waiting V86 tasks, preemption, fair `PAUSE` and real critical-region exclusion |
| Address spaces | Private conventional memory with verified Open 386MAX root/clone transitions and no cross-task leakage |
| Windows launch | Restore and verify the standard/root context before launch; abort if restoration fails |
| DOS state | Per-task PSP/DTA/current-directory/file context and serialized non-reentrant DOS entry |
| Video | Per-task text buffers, overlapping window composition, clipping, cursor state, direct-video detection and redraw |
| Input | Focused per-task keyboard queues, pointer events and keyboard-mouse mode |
| Serial/BBS | UART ownership, virtual IRQ delivery, buffered COM traffic and sustained multi-node transfer tests |
| Program profiles | Enforce imported memory, swap, graphics, virtualization, serial and scheduling fields |
| Manager UI | Open/switch/rearrange/close tasks, help, mark-and-transfer and failure recovery in the shared Open 386MAX design language |

## Probe rules

1. Prefer a minimal Open Watcom/JWasm probe that reports stable `KEY=VALUE`
   lines and restores any state it changes.
2. Never call a documented blocking service without first arranging its wakeup
   event; a hung guest is not a useful observation.
3. Record stack deltas, Carry, returned object types and buffer lifetime where
   the ABI uses the caller stack.
4. Run boundary values: zero, one, maximum, maximum plus one, stale handles,
   closed objects, pool exhaustion and repeated cleanup.
5. Treat timing as ranges and event ordering, not exact host milliseconds.
6. Add the Open MaxView regression before marking a matrix row implemented.

## Public references

The register-level baseline is Ralf Brown's Interrupt List and the public
DOS Interrupts compilation. Freely available examples may clarify call
construction, but their code is not imported. Useful indexes include:

* <https://fd.lod.bz/rbil/interrup/quarterdeck/index.html>
* <https://ic.unicamp.br/~ducatte/mc404/Lampiao/docs/dosints.pdf>
* <https://github.com/fone32/desqview-examples>
* <https://www.ittnnet.com/downloads/DESQVIEW/desqview.html>

