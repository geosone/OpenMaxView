# Resident compatibility API

`MAXVTSR.COM` supplies the stable foreground compatibility entry points used
by milestone 0.8. It reports DESQview API 2.80 so software can perform the
standard presence check, but only the calls listed as implemented below are
intercepted. Every other `INT 15h` call is chained to the previous handler.

## DESQview-compatible calls

| Interrupt input | Result or effect | Current scope |
|---|---|---|
| `INT 21h AX=2B01h CX=4445h DX=5351h` | `AL=00h`, `BX=0250h` (2.80: BH major, BL minor in binary, as DESQview 2.80 reports it) | Presence and version |
| `INT 15h AH=11h` (AL not 17h) | As `AX=DExxh` with the same AL | DESQview 2.x (RBIL); the DV C library uses it, e.g. `110Eh` for `FINDMAIL` |
| `INT 15h AX=1000h` | Returns safely | Foreground `PAUSE`; no scheduler yet |
| `INT 15h AX=1001h BX=bytes` | `AX=0`, `ES:DI=block`; `AX=1`, `ES:DI=0000:0000` on failure | TopView `GETMEM` alias |
| `INT 15h AX=1002h ES:DI=block` | Releases an exact block; `AX=0/1` is an Open MaxView status extension | TopView `PUTMEM` alias |
| `INT 15h AX=1003h BH=attribute BL=character DX=window` | Displays and advances one foreground text cell; `BX=0` synchronizes the cursor | TopView `PRINTC`; exact foreground handle |
| `INT 15h AX=1013h ES:DI=callback` | `BX=single-bit mask`, or zero when all 16 slots are allocated | TopView `GETBIT`; foreground task |
| `INT 15h AX=1014h BX=mask` | Releases the selected callback slots | TopView `FREEBIT` |
| `INT 15h AX=1015h BX=mask` | Invokes allocated callbacks selected by the mask | TopView `SETBIT`; synchronous foreground dispatch |
| `INT 15h AX=1016h ES:DI=handle` | `BX=FFFFh` if valid, otherwise zero | `ISOBJ` |
| `INT 15h AX=1018h BH=column BL=row ES=window-below` | `ES=window` or zero | `LOCATE`; foreground full-screen window |
| `INT 15h AX=1019h BX=hertz CX=ticks` | Queues a PC-speaker tone and returns immediately | TopView `SOUND`; 32-entry foreground queue |
| `INT 15h AX=101Ah` | Returns on the foreground task's 512-byte resident stack | TopView `OSTACK`; not nestable |
| `INT 15h AX=101Bh` | Increments a saturating nesting count | `BEGINC` |
| `INT 15h AX=101Ch` | Decrements the count without underflow | `ENDC` |
| `INT 15h AX=101Dh ES=handle` / `AX=101Eh ES=handle` | Registers kept.  Under the multitasking core STOP gives the task of the handle (a live task's, the handle of its main window) no CPU until START; STOP of a stopped and START of a running task do nothing; a task stopping itself runs on until the next timer tick; task 0 (MAXVIEW itself) and handles that are no live task's are left alone.  Without the core nothing happens | `STOP` / `START` as RBIL:  "once a task has been stopped, additional STOPs are ignored" |
| `INT 15h AX=101Fh BX=flags ES:DI=text CH,CL=size DX=handle` | `DISPEROR`:  a pop-up error window (text modes, bright cyan on red, double frame; DESQview 2.80's, measured), at the window's top left, CH columns and CL rows inside (default:  as wide as the text, the screen's width less the frame at most, and as high as the characters need in rows of that width), the frame round it; the text in rows of that width (CR:  column 0, LF:  next row).  BX bits 0-12:  characters, 13-14:  the mouse button that closes it (00, 11 either, 01 left, 10 right), 15:  a beep.  It stays until ESC or the button, the other tasks run meanwhile, and the screen behind it comes back.  BX = 1 for ESC (DESQview 2.80 measured), 1 (left), 2 (right); other registers kept.  In graphics modes, without the 4000-byte buffer MAXVTSR keeps for it, or while another window of this call is open:  BX = 1 at once | `DISPEROR` |
| `INT 15h AX=1021h BX=handle DX:CX=routine` | `PGMINT`:  the task of the handle (not the caller) enters the FAR routine the next time it runs outside of DOS (inside a DOS call:  on return), on its own stack with its registers (all kept), called FAR:  the routine ends with `RETF` (DESQview 2.80:  an `IRET` one crashed the window).  Several:  the last one first.  At most 2 wait at a time (kernel data, 64 KB); more are dropped.  Registers kept | `PGMINT` |
| `INT 15h AH=12h BH=06h/07h BL=00h`, handle (SETPRI:  priority under it) | `SETPRI` / `GETPRI` of a timer, mailbox or pointer:  READ 07h of the OBJECTQ gives the ready object of the highest priority first (default 0Ah, a signed word); GETPRI replaces the handle by the priority.  Other handles:  GETPRI 0Ah, SETPRI nothing | `SETPRI`, `GETPRI` |
| `INT 15h AH=12h BH=10h BL=00h`, handle | `EOF`:  the handle is replaced by 0 (DESQview 2.80 gave 0 for a window object, its cursor in and past the last row, and for a mailbox, empty or not) | `EOF` |
| `INT 15h AH=12h BH=80h-96h` | Messages 00h-16h with error recovery (DESQview 2.50+):  the same as BH-80h, AL as the caller left it, or 83h when the handle on the stack is none of ours (DESQview 2.80, measured) | `SEND MESSAGE ... WITH ERROR RECOVERY` |
| `INT 15h AX=1023h ES=window BX=parent DL=position CH,CL=offset` | `POSWIN`:  places a window object (frame included) in the parent window's contents (BX 0:  the screen).  DL bits 0-1 across (0 as it is, 1 centred, 2 left, 3 right), bits 2-3 down (0 as it is, 1 centred, 2 top, 3 bottom), bit 4:  not drawn again; CH columns and CL rows more (signed), the result not left of or above the parent.  Other handles (the task's own window too):  nothing.  Registers kept | `POSWIN` |
| `INT 15h AX=102Bh BX=handle` | Registers kept.  The task's OBJECTQ gives the task's own handle once more (READ `07h`, `06h` with the task handle, `00h` with the OBJECTQ handle), first before timers, mailboxes and keys, and a task waiting there wakes.  Posts are counted, one per READ; a post to a handle that is no live task's does nothing | `POSTTASK`:  "forces a task which is waiting on its objectq to continue by placing the handle for the task on the objectq" |
| `INT 15h AX=1022h BX=0000h` | `BX=0A01h` | TopView-compatible `GETVER` identity |
| `INT 15h AX=1024h BX=window` | `ES:DI=buffer`, `CX=bytes`, `DL=0` | `GETBUF`; foreground text buffer |
| `INT 15h AX=1025h` | Returns on the user stack saved by `OSTACK` | TopView `USTACK`; valid only after `OSTACK` |
| `INT 15h AX=102Ch ES:DI=DVP BX=size` | `BX` = the new task's handle (a task handle, valid at once), `0000h` if it could not start or nothing started it within 10 s; only `BX` changes | `APP_START` as DESQview 2.80:  MAXVTSR hands the DVP (up to 416 bytes, no checksum check:  DESQview takes changed ones) to the host, task 0 (`D70Bh`); `MAXVIEW` and `MVRUN` start its program as a new task with `COMSPEC /C` (`/K` unless DVP byte `17Ch` says close on exit:  as DESQview, a DOS prompt then stays) in the DVP's drive and directory (`64h`, `65h`) and put it in front (unless DVP byte `184h` bit 7, window shown, is clear:  DESQview then runs it hidden); when it ends, the task that started it is in front again; in `MAXVIEW` its window takes the DVP's options as one of Open Window's (the starting window, Maximum Height and Width, Runs in background, Share CPU, Allow Close Window, Can be swapped out). DESQview starts nothing from a DVP without layout version 1 (`17Eh`); WORMS-like programs need DESQview system memory (`EDh`, KB) there |
| `INT 15h AX=102Dh BL=operation` | Query returns `BL=0/1`; 1 enables, 2 disables | Keyboard-mouse compatibility state |
| `INT 15h AX=102Eh BX=bytes` | `AX=0`, `ES:DI=block`; `AX=1`, `ES:DI=0000:0000` on failure | DESQview 2.40 extended `GETMEM` alias |
| `INT 15h AH=12h BH=00h BL=selector` | Selectors 00h, 02h, 04h, 06h, 0Ch take a DWORD on the caller stack and replace it; 01h, 03h, 05h, 07h, 0Dh take none and push the result (as DESQview 2.80) | `HANDLE`; selector 00h validates task/timer/mailbox handles, 01h returns the current task (its window), 02h replaces a task handle with that task's own mailbox, 03h pushes the current task's mailbox, 04h replaces a task handle with that task's keyboard, 05h pushes the current task's keyboard, 06h/07h the same for the OBJECTQ, the others null |
| `INT 15h AH=12h BH=01h BL=0Bh` | Pushes a timer handle or null (nothing taken from the stack, as DESQview 2.80) | `NEW`; bounded sixteen-object timer pool |
| `INT 15h AH=12h BH=01h BL=09h` | Pushes a mailbox handle or null | `NEW`; bounded eight-object mailbox pool |
| `INT 15h AH=12h BH=02h BL=00h`, object DWORD on caller stack | Releases a live timer or mailbox and pops the DWORD; invalid handles are ignored | `FREE`; bounded dynamic objects |
| `INT 15h AH=12h BH=03h BL=00h`, mailbox DWORD on caller stack | Replaces the handle with the sender task handle of the last consumed record | Mailbox `ADDR`; null before the first successful read |
| `INT 15h AH=12h BL=03h` (`BH` a mailbox message) | The current task's own mailbox (made, open, at its first use) in place of a handle on the stack | As DESQview's task mailbox; `HANDLE 03h` pushes it |
| `INT 15h AH=12h BL=02h` (`BH` a mailbox message), task handle DWORD on top | That task's own mailbox in its place | As DESQview:  answer the sender `ADDR` gave |
| `INT 15h AH=12h BH=04h BL=05h` (or `BL=04h` with a task handle, `BL=00h` with a keyboard handle) | Waits for a key (keystroke mode) and leaves length 1 on top of the address of its character | Keyboard `READ`, as DESQview 2.80:  an extended key gives 00h |
| `INT 15h AH=12h BH=0Ah/0Bh BL=05h` (or `04h`, `00h` with a keyboard handle) | `ADDTO`/`SUBFROM` set and clear the task's keyboard bits (bit 0 field mode, bit 1 cursor, ..) | as DESQview 2.80 |
| Window stream `FFh`, `FCh`-`FEh`, `F0h`-`F6h` | The field table (`FFh`, 6-byte header, 7-byte entries; kept in the caller's stream as DV does), new header, reset bits, clear/fill/colour/contents/cursor/type/entry of a field; `F7h` fills the broadcast fields (type bit 5) in field order with their sizes of bytes, `F8h`-`FBh` scroll a field by one row up/down or column left/right (blanks come in, attributes kept) | subset of RBIL tables 00440-00445 |
| `INT 15h AH=12h BH=04h BL=05h` in field mode | The field manager:  typing into the fill-in field the cursor is in (upper case, auto-Enter / next field when full), Tab/Shift+Tab, Left/Right, BS; Enter (status 00h), Esc (1Bh) or a full auto-Enter field (04h) return the packed characters of all fields (screen contents as DV) and set the header's current field and the modified bits; `STATUS` gives the reason | select fields (class 11b):  painted in their colour (header's selected attribute when selected); with header bit 6 their activation key (either case), typed outside a fill-in field, selects one (type bits 03h) and returns at once with status 1 (inside a fill-in field the key is typed into it); the data "Y"/"N" per select field (contents with header bit 3); other keys outside a fill-in field are ignored. Modes 10b/11b give numbered records (byte field number, word length, the data) of all / the modified fields. A left click (mouse driver, `INT 33h AX=05h`, text cell = pixel / 8) on a select field selects it and returns the same way (status 1); presses before the `READ` are dropped |
| `INT 15h AH=12h BH=05h BL=01h/00h`, stream `1Bh,00h` with `E6h rows,cols`; `BH=01h BL=08h` with 8 DWORDs (entry, task, stack, buffer, columns, rows, title length, title address; top first) | Window objects (8):  `E6h` makes one, the rest of the stream goes to it and its handle is the `WRITE`'s result (in place of the address); `NEW 08h` without an entry (its segment 0) makes one of that size and title (its handle in place of the 8 DWORDs; a task window:  0).  Framed (the frame in Open 386MAX's 1Fh), contents at 1,1, blanks 17h, physical colours, not drawn before `D4h`/`E4h`.  `WRITE` `BL=00h` with its handle, a stream or plain text (teletype; past a row's end the next character wraps):  `EFh` title, `C2h`/`A4h`/`A5h` place, `CAh`/`B4h`/`B5h` move, `C0h`/`A0h`/`A1h` cursor, `E2h` colour, `E3h` clear, `D4h`/`D5h` shown/hidden, `D6h`/`D7h` frame, `DAh`/`DBh` logical/physical colours, `E4h` redraw (the screen under it saved and restored), `E5h` menu style, `FFh` its own field table; a manager stream (`1Bh,10h`) `C0h`-`C2h` puts it on top (a double frame); `FREE`, the task's end free it | as DESQview 2.80 (WOBPRB, MENU, FRUIT):  frame 07h `DA`/`C4`/`BF`/`B3`/`C0`/`D9` (on top `C9`/`CD`/`BB`/`BA`/`C8`/`BC`), the title after the top left corner; logical colours 1-16 (low nibble, 0 = 16) written as 07 17 23 72 48 53 03 63 70 71 32 27 0C 35 30 36 (DESQview's before its window colours:  DV shows a window through those, window 1 as 31 71 20 12 4B 50 30 60 13 17 02 21 3C 05 03 06; Open MaxView shows them as they are, the frame in Open 386MAX's 1Fh; the core can show DV's window colours through the VGA palette, `mvk_dvcolors`, off by default, MAXVSET's Colors); no zoom/resize, no stacking of overlapping windows yet, the task's own output is not clipped around them |
| `INT 15h AH=12h BH=01h BL=0Ah`; `BH=0Ch`/`0Dh`/`0Ah`/`0Bh`/`04h`/`0Fh`/`02h` `BL=00h` | Keyboard objects (8):  `NEW` pushes one; `OPEN` attaches it to a window (pops the keyboard and the window handle); `ADDTO`/`SUBFROM` its bits (0 field mode); `READ` in field mode on a window object with a field table:  the field manager on that window (the record as for the task's keyboard), else keystrokes; `STATUS`, `FREE`, the task's end | as DESQview 2.80 (FRUIT's `key_new`/`key_open`/`key_addto`/`key_read`) |
| Manager stream `1Bh,10h`:  `00h`-`13h`, `20h`-`33h` | Allow (`00h`+N) or disallow (`20h`+N) a menu function for the window (DESQview's `ALW_*`), as DESQview 2.80 (measured):  `20h`/`21h` Move (with both, Move and Position have no key; one alone keeps that direction's arrows still), `22h`/`23h` Resize and Zoom, `24h`/`25h` Scroll, `26h` Close Window and Quit, `27h` Hide, `28h` Freeze, Put Aside and Mark, `2Eh` Mark, `31h` Switch Windows, `32h` Open Window, `33h` Quit; `30h` the DESQ key opens no menu while the window is in front. Quit has no key while any window disallows Close or Quit. The settings go when the program ends or its task does | as DESQview 2.80 |
| Manager stream `1Bh,10h`:  `40h`-`51h`, `60h`-`71h` | The window asks for a notification of that event (`40h`+N), or no longer (`60h`+N); MAXVIEW sends them into the task's own mailbox (`HANDLE 03h`), as DESQview 2.80 (measured):  `50h` when the DESQ key brings up the menu, `51h` when it is left (1 byte each); `4Eh` Copy / `4Dh` Cut from Scissors (14 bytes:  the event, the window's handle, row, column, `00h`, a DWORD:  a window of the task's of the area's size holding its characters, not shown (its `READ` gives the row of its cursor, the first:  as DESQview 2.80, measured), rows, columns); `40h`/`41h` each step of Move (7 bytes:  the event, the handle, the contents' row and column), `42h`/`43h` each step of Resize (7 bytes:  rows, columns), `44h`/`45h` each arrow of Scroll (9 bytes:  the event, the handle, `00h` x3, the step:  `01h` right / down, `FFh` left / up; the view stays, the program scrolls), `48h` F1 in the main menu ("Help for Program", 8 bytes:  the event, the handle, `00h` x3) in place of MaxView's help, `4Fh` Paste (after a Mark; 14 bytes as Copy's:  the place the block was put, the DWORD a window of the task's holding the text, not shown, whose `READ` gives its cursor's row, rows, columns), `46h` Close Window's Yes (8 bytes; the program closes itself, its window stays), `47h` Hide, `4Bh` to the window no longer in front and `4Ah` to the new one (1 byte each). While a program asks for `46h`, Quit has no key (DESQview's). The program's notifications go when it ends (`INT 21h AH=4Ch` with its PSP) or its task does. `4Ch` when Video Options changes the text mode (2 bytes:  the event, the BIOS video mode; three times, as DESQview; a program's own `INT 10h` sends none). `49h` after each message of a pointer object of the task (5 bytes:  the event, the pointer's handle), the message first | as DESQview 2.80 |
| Manager stream `1Bh,10h`:  `BCh`/`BDh` | Standard / alternate field mode of the task:  in the alternate one a select field is pointed at (the header's byte 3, its byte 4 the colour), Up/Left and Down/Right move it over the fields that may be pointed at, Enter selects it (status 1); Esc selects a select field whose key is 1Bh; the pointed at field stays after the READ | as DESQview 2.80 (MENU, FRUIT); two-key menus (`E5h` bits 5,4 = 01b) take entries of 8 bytes |
| `INT 15h AH=12h BH=14h BL=00h`/`02h`/`03h` | `LOCK` of a mailbox:  exclusive access; the same task again and again (one `CLOSE` each), another one waits (PAUSE) until all its `CLOSE`s; the task's end frees it | TopView/DESQview; the DV C library locks its mailbox around each `win_printf` |
| Field READ on a window object (keyboard object in field mode) | Input fields with `20h` in entry byte 5 fill from the right (numbers, as DV); a select field whose key is Enter, Esc or an extended key (`00h` + scan code, `E5h` two-key tables) is selected by it; F6h (field type) repaints the field; only the selected and the pointed at fields are painted in their colours; the hardware cursor sits in the window object meanwhile; keys go to the keyboard object opened to the task's window object on top (OBJECTQ) | measured under DV 2.80 with Quarterdeck's WASHER (local only) |
| `INT 15h AH=12h BH=01h BL=0Fh`, `BH=0Ch` / `0Ah` / `0Bh` / `04h` / `02h` `BL=00h` | Pointer objects (8):  `NEW` pushes one, `OPEN` attaches it to a window (pops the pointer and the window handle), `ADDTO`/`SUBFROM` its bits (0 buttons only, 2 releases too), `READ` waits for its message:  word row, word column, byte status (01h left / 02h right, 80h/40h press/release in that mode), the byte field under it from API level 2.00 (6 bytes, else 5); the row and column relative to the window's contents, as DESQview 2.80 (measured):  in MAXVIEW's windows view the window with the keys takes the mouse (`D712h` from MAXVIEW:  its contents' place, size and view), a click outside its contents gives none, in MAXVIEW's menu no window's; full screen (Zoom, MVRUN) the screen's cells; a pointer with a message is in the `OBJECTQ`; `FREE`, the task's end free it | as DESQview 2.80 (RBIL tables 00437/00438/00451); full screen only the foreground task's pointer takes the mouse (`D70Ah`); multiple clicks, window-leave messages not yet |
| `INT 15h AH=12h BH=01h BL=10h`; `BH=0Ch`/`08h`/`03h`/`04h`/`0Fh`/`0Dh`/`02h` `BL=00h` | Panel objects (4):  `NEW` pushes one; `OPEN` (the file name's length on its address; the length counts its 0) reads a panel library's directory:  `C0h C3h`, the number of panels, per panel 8 bytes of name (blank filled), its offset (DWORD) and length (WORD); `SIZEOF` the number of panels; `ADDR` the directory (length on top of its address, 14 bytes a panel); `READ` applies a panel (the panel, the window, the name's length and address on the stack; window 0:  the task's own):  its streams go to the window as a `WRITE`'s, then the window and the keyboard (0) take the four DWORDs' place; a panel with `E6h` leaves 0, 0 and the new window's handle below them; `STATUS`:  0, 14h no such panel (or no library open), 16h the panel's first stream not a window stream beginning with `E5h`, 80h + the DOS error (a library not found:  82h); `CLOSE`, `FREE`, the task's end | as DESQview 2.80 (PANPRB in a DV window gives the same results, the Quarterdeck SAMPLE program shows its panels the same); the names compared in either case; up to 16 panels of a library, 4 KB for the panels applied last (88h:  no room); `LEN` and `GETNAME` only pop the handle (DESQview:  a programming error); the panel file's other fields DESQview's Panel Design Tool writes are not known |
| `INT 2Fh AX=D70Ah`, `BX` = task | The multitasking core tells MAXVTSR the foreground task (`FFFFh`:  none known) | Open MaxView private |
| `INT 15h AH=12h BH=04h BL=07h` (or `06h` with the own task handle, `00h` with the own OBJECTQ handle) | Waits for an object of the task with input and gives its handle (pushed for `07h`, in place of the stacked handle else):  an expired timer, a mailbox with a message not given yet, the keyboard with a key; each expiry and message once | OBJECTQ `READ` as DESQview 2.80; no `OPEN` needed |
| `INT 15h AH=12h BH=0Fh BL=05h` (or `04h`, `00h`) | The scan code of the last key `READ` gave if its character was 00h, else 0 | Keyboard `STATUS` in keystroke mode, as DESQview 2.80 |
| `INT 15h AH=12h BH=04h BL=00h`, mailbox DWORD on caller stack | Replaces the handle with a DWORD length (on top) followed by a resident pointer DWORD | Mailbox `READ`; waits on empty while the multitasking core runs (D709h), else Carry |
| `INT 15h AH=12h BH=04h BL=00h`, timer DWORD on caller stack | Waits (PAUSE) until the timer has expired, then replaces the handle with the time it expired at (hundredths since midnight); its expiry is no longer given by the OBJECTQ | Timer `READ`, measured under DV 2.80 (a timer never started waits for ever, as DV) |
| `INT 15h AH=12h BH=05h BL=00h`, timer then time DWORDs on caller stack | Starts at an absolute hundredths-since-midnight deadline and pops both DWORDs | Timer `WRITE`; time below handle |
| `INT 15h AH=12h BH=05h BL=01h` (or `00h` with the own window handle on top), length, address DWORDs (top first) | Writes the text to the task's window as BIOS teletype output (CR, LF, BS, BEL act, the rest is shown) and pops the arguments (8, 12 bytes) | Window `WRITE` as DESQview 2.80; `ESC` and a byte below 20h start a window stream (type 00h:  text and blank runs 00h-9Fh, cursor A0h/A1h/B0h/B1h/C0h/C8h, colour E2h, which then also applies to plain text, clear E3h, name EFh; geometry opcodes have no effect, the window being the screen; type 01h, a query, fills its answers in place:  A0h-ABh, AFh (44h in colour text, as DV), E2h, C0h-C5h, the flags D0h-DFh (visible, no frame); other types skipped) |
| `INT 15h AH=12h BH=05h BL=00h`, mailbox, length, address DWORDs (top first) | Copies and queues up to 128 bytes with status zero; pops all three DWORDs | Mailbox `WRITE`; four-entry queue, Carry on failure |
| `INT 15h AH=12h BH=08h BL=00h`, object DWORD on caller stack | Replaces handle with elapsed hundredths or queued-message count | Timer/mailbox `SIZEOF` |
| `INT 15h AH=12h BH=09h BL=00h`, object DWORD on caller stack | Replaces handle with remaining hundredths or total queued bytes | Timer/mailbox `LEN` |
| `INT 15h AH=12h BH=0Ah BL=00h`, timer then duration DWORDs on caller stack | Starts a relative timer and pops both DWORDs | Timer `ADDTO`; duration below handle |
| `INT 15h AH=12h BH=0Ah BL=00h`, mailbox, status, length, address DWORDs (top first) | Copies and queues up to 128 bytes; pops all four DWORDs | Mailbox `ADDTO`; four-entry queue, Carry on failure |
| `INT 15h AH=12h BH=0Bh BL=00h`, mailbox, status, length, address DWORDs (top first) | Queues a caller-owned far pointer and pops all four DWORDs | Mailbox `SUBFROM`; four-entry queue, Carry on failure |
| `INT 15h AH=12h BH=0Ch/0Dh BL=00h`, object DWORD on caller stack | Opens/closes timer or mailbox and pops handle | `OPEN`/`CLOSE`; mailbox close discards queued mail |
| `INT 15h AH=12h BH=01h BL=08h` with an entry point (its segment not 0) | A DESQview subtask:  a task of the multitasking core in the caller's memory and screen, started at the entry point with DS = ES = SS = a stack of its own (512 bytes in MAXVTSR), DX:CX the caller's task handle, AX = BX = SI = DI = BP = 0; its task handle (valid at once) in place of the 8 DWORDs; it writes to its task's window with that one's handle; a far return from the entry ends it | As DESQview (RBIL `NEW`, measured with tests/SUBPRB); the DV C library's `tsk_new` hands its own stack over by `SUBFROM` to the subtask's mailbox. The core:  `INT 15h AX=DEF0h` (private) |
| `INT 15h AH=12h BH=02h BL=00h` with a subtask's handle, `BL=01h` in a subtask | The subtask ends (`BL=01h`:  itself; the DV C library's subtasks end so). Subtasks end with their task | The core:  `INT 15h AX=DEF1h` (private) |
| `INT 15h AH=12h BH=0Eh BL=00h`, object DWORD on caller stack | A window (the own one or a window object):  blank in its colour, the cursor at its top left (DESQview 2.80); a timer cancelled; a mailbox emptied. Pops the handle | `ERASE` |
| `INT 15h AH=12h BH=0Fh BL=00h`, object DWORD on caller stack | Replaces handle with state/status DWORD | Timer state or retained mailbox last-read status |
| `INT 15h AH=12h BH=11h BL=00h/01h`, column (on top) and row DWORDs, below the explicit window DWORD for selector 00h | Positions the foreground logical text cursor and pops the arguments | Window `AT`; explicit or task-default foreground window |
| `INT 15h AH=12h BH=11h BL=00h`, mailbox, length, address DWORDs (top first) | Copies up to 32 name bytes and pops all three DWORDs | Mailbox `SETNAME`; zero length clears |
| `INT 15h AH=12h BH=12h BL=00h`, mailbox, capacity, destination DWORDs (top first) | Copies a non-terminated name and leaves a DWORD byte count in the destination's place | Mailbox `GETNAME`; bounded explicit handle |
| `INT 15h AH=12h BH=13h BL=00h`, mailbox, size, destination DWORDs (top first) | Copies and consumes the oldest message; leaves a DWORD byte count in the destination's place | Mailbox `READINTO`; Carry on empty/invalid instead of blocking |
| `INT 15h AH=12h BH=12h BL=01h`, count DWORD; `BL=00h` with the own window's handle (or its task's, in a subtask) | `READN` of a window:  up to 80 characters from its cursor on, the cursor moved past them; the length DWORD and the address DWORD (top) of a per-task buffer in place of the arguments | RBIL `READN` (a window handle; on a mailbox the same `BH` is `GETNAME`); the DV C library's `win_getc`-style calls (SNAKES) |
| `INT 15h AH=12h BH=13h BL=01h`; `BL=00h` with a window handle | `REDRAW`:  the own window needs none (its text is on the screen); a shown window object is drawn again; pops the handle | RBIL `REDRAW` (a window handle; on a mailbox the same `BH` is `READINTO`) |
| `INT 15h AH=12h BH=15h BL=00h`, flags then mailbox DWORDs on caller stack | Stores supported low flag bits and pops both DWORDs | Mailbox `SETFLAGS`; bits 0-2 only |
| `INT 15h AH=12h BH=16h BL=00h`, mailbox DWORD on caller stack | Replaces handle with current supported flags | Mailbox `GETFLAGS` |
| `INT 15h AX=DE04h` | `BX=free bytes`, `CX=largest block`, `DX=total bytes` | Common-memory status |
| `INT 15h AX=DE05h` | `BX=free KB`, `CX=largest block KB`, `DX=total KB` | Conventional-memory status |
| `INT 15h AX=DE06h` | `BX=free KB`, `CX=largest block KB`, `DX=total KB` | Expanded-memory status |
| `INT 15h AX=DE07h` | `AX=0001h` | `APPNUM`; one foreground program |
| `INT 15h AX=DE0Ah BL=character` | Registers preserved | `DBGPOKE`; append on physical bottom text row |
| `INT 15h AX=DE0Bh BH=major BL=minor` | Records the requested level; returns `AX=0250h` | `APILEVEL` |
| `INT 15h AX=DE0Ch BX=bytes` | `ES:DI=block`, null on failure; `AX=0/1` mirrors status | `GETMEM` |
| `INT 15h AX=DE0Dh ES:DI=block` | Releases an exact block; `AX=0/1` is an Open MaxView status extension | `PUTMEM` |
| `INT 15h AX=DE0Eh ES:DI=name CX=length` | `BX=1`, `DS:SI=mailbox` on exact match; `BX=0` otherwise | `FINDMAIL`; live bounded names |
| `INT 15h AX=DE10h BH=scan BL=character` | Adds one BIOS-format keyboard entry | Foreground `PUSHKEY` |
| `INT 15h AX=DE11h BL=mode` | Zero disables, nonzero enables cursor-follow mode | `JUSTIFY` state |
| `INT 15h AX=DE12h BX=mode` | Zero selects normal, nonzero C-style linefeeds | `CSTYLE` state |
| `INT 15h AX=DE13h` | `BX=critical nesting count` | `GETCRIT` |
| `INT 15h AX=DE14h ES:DI=handle` | `BL=08h` for the task, `0Bh` for a live timer, otherwise zero | Object type |
| `INT 15h AX=DE15h BL=mode` | Selects error-return policy 0, 1 or 2 | `SET ERROR HANDLING` state |
| `INT 15h AX=DE16h` | `BL=error-return policy` | `GET ERROR HANDLING` |
| `INT 15h AX=DE19h BX=bytes` | `AX=0`, `ES:DI=block`; null pointer and `AX=1` on failure | `GETCOMMON` |
| `INT 15h AX=DE1Ah ES:DI=block` | `AX=0` on release, `AX=1` for an invalid pointer | `PUTCOMMON` |
| `INT 15h AX=DE1Ch` | Increments the critical count | Interrupt-safe `ENTERC` |
| `INT 15h AX=DE1Dh DX=task BH=scan BL=character` | `AX=0` when queued, nonzero if invalid or full | Targeted foreground `PUTKEY` |
| `INT 15h AX=DE1Eh` | `CL=rows`, `CH=columns`, `BL=video mode` | Physical `SCRNINFO` |
| `INT 15h AX=DE1Fh` | `BX=segment` of the task handle | `DOSUSER`; the foreground task owns the single DOS session |
| `INT 15h AX=DE22h DX=task` | `DX=process paragraphs`, `BX=used system paragraphs`, `CX=largest free system block`, `AX=flags` | Foreground `PROCESSMEM` |
| `INT 15h AX=DE25h ES:DI=67-byte buffer` | Installation directory as a terminated DOS path | `GETDVPATH` |
| `INT 15h AX=DE26h` | `BX=segment` of the task handle (`BX:0000h`) | `GETFOREGROUND` |
| `INT 15h AX=DE2Bh ES:DI=object` | `AX=0`, `ES:DI=next object`; `AX=1` for an invalid handle | `OBJNEXT`; task followed by live timers |
| `INT 15h AX=DE2Ch DX=0100h BX=task ES:DI=buffer` | `AX=0` and an 11-byte task description | `WININFO`; zero in `BX` selects the foreground task |
| `INT 15h AX=DE2Fh` | `BX=0000h` | No direct-window switch in foreground mode |
| `INT 15h AX=DE30h` | `BX=0000h` | Correctly identifies as not DESQview/X |
| `INT 10h AH=FEh` | `ES:DI` points to the active text buffer | Foreground buffer alias |
| `INT 10h AH=FFh` | Notification accepted | No separate virtual buffer yet |

Each call (`AH=12h`) runs as DESQview's do:  as one critical section of the
multitasking core (`BEGINC`/`ENDC`), so no other task runs in the middle of
it, and on a stack of the task's own in MAXVTSR (512 bytes; the caller's
then holds only the interrupt frame and the arguments, as a DV C library
subtask's 256-byte stack needs). Where a call waits (a `READ` without input,
a timer, a `LOCK` held by another task), the critical section is open and
the other tasks run. An `INT 15h` of an interrupt handler during a call
(the keyboard's `AH=4Fh`, the disk BIOS' `AH=90h`/`91h`) leaves it alone.

A mailbox `LOCK` released (`CLOSE` to a count of 0) while another task waits
for it goes to that task at once, as under DESQview:  a task that locks the
mailbox again right away (SNAKES' crawling subtasks around each output) does
not starve the waiting one.

The task's own window:  `ERASE` keeps the window objects shown on it (they
are drawn again, top ones last); stream `DAh`/`DBh` switch its logical
colours on and off (window objects made then take its colours); a `WRITE`
to it never scrolls it:  at the last cell of the last row the cursor stays
(DESQview 2.80).  Sized by a stream (`C3h` rows, columns, or `C5h`, the
logical size, first), it becomes a window of that size on the task's
screen, as DESQview's task window:  a window object of the task's (double
frame, on top, at the top left until `C2h` moves its contents; titled with
the task's number, two double lines and the task's title (`D70Ch`:  the
program's name from `MVRUN`, the catalog's or DVP's title from `MAXVIEW`
and `APP_START`; its blanks double lines too), as DESQview's "1══DOS═(128K)"; blank in the colour at the cursor
when no colour was set, as DESQview keeps the window's), which from
then on takes the task's `WRITE`s to its own window (text, streams, the
field table), `ERASE`, `REDRAW` and, in field mode, the field manager of
the task's keyboard (EXAMPLES:  8x16 at 1,63).  `C4h` (origin) is taken
and ignored.  Sized again, it keeps its place and takes the new size, as
DESQview's (its contents at the top left as far as they fit, the rest
blank, the cursor at 0,0; DV shows its task's screen there); output past
the API (INT 10h, DOS)
still goes to the screen.  A subtask's own window, sized so, becomes a
window of its own beside its task's, as DESQview 2.80's:  single framed,
untitled, not on top, its contents in 17h (or the colour set).  Under DESQview it stays
on the screen after its task's window has closed; in MaxView a task's
subtasks end with it.

The default API level is 1.00, automatic viewport justification starts
enabled, C-style linefeeds start disabled, and error policy 0 is selected.
Keyboard-mouse mode also starts disabled.
`MAXVIEW` resets these values and the critical count before and after each DOS
child. In foreground mode
`JUSTIFY` and `CSTYLE` preserve compatibility state; their visible windowing
effects require the future per-task virtual console. Requesting an API level
above 2.80 returns the supported maximum but does not yet display DESQview's
error dialog. The selected error policy is observable now. Allocation failure
returns a null pointer/status in foreground mode; it does not display an
interactive DESQview error dialog.

The current bounded allocator provides eight 256-byte task-memory slots per
task (in the per-task state block, `D707h`) and eight global 256-byte
common-memory slots. Requests from 1 through 256 bytes occupy
one slot and are zero-filled; larger requests fail without partial
allocation. `D702h` releases every task-memory slot when the launcher resets
the foreground task. Common memory deliberately survives a task reset and
must be returned explicitly. This is a real resident backing store suitable
for early API clients, but it is not yet DESQview's variable-size memory
manager; that requires the multi-context Open 386MAX backend.

The conventional-memory status call walks the validated DOS MCB chain and
uses BIOS `INT 12h` for the installed total. It is therefore a normal
process-context call, not an interrupt-handler service. The expanded-memory
status call translates standard EMS page counts to KB; in the current
foreground EMS model, all unallocated pages form the largest available block.
Unavailable or malformed providers return zero available/largest values.

`DBGPOKE` keeps a resident column, writes only the character byte on the
bottom row of the active physical text page, and wraps at the BIOS column
count. Existing attributes are preserved. Calls in graphics or unknown video
modes are harmless no-ops.

`PRINTC` accepts the exact foreground task/window handle and uses the active
BIOS text page and geometry. It writes the supplied character and attribute at
the current cursor, advances with line wrapping, and scrolls the full-screen
window at the bottom edge. `BX=0` is a cursor-synchronization request; because
the foreground logical cursor is the BIOS cursor, it is a no-op. Graphics
modes do not draw. Calls for foreign window handles remain chained.

`GETBIT` owns a bounded 16-entry per-task table and allocates its lowest free
bit to the far callback supplied in `ES:DI`. A null callback or exhausted
table returns `BX=0`. `FREEBIT` may release one or several bits and cancels
their pending callbacks. `SETBIT` accepts a combined mask, calls allocated
callbacks in low-to-high bit order and supplies the foreground task-handle
segment in `ES`. Nested `SETBIT` requests are queued until the current
dispatcher finishes. In the foreground implementation callbacks run before
`SETBIT` returns; true dispatch after return from a hardware interrupt awaits
the scheduler/IRQ epilogue. Task reset releases the complete table.

`SOUND` drives PIT channel 2 and expires queue entries from the BIOS `INT 1Ch`
clock. Frequencies from 1 through 19 Hz are clamped to the DESQview 2.x floor
of 20 Hz; zero queues silence. A zero duration cancels the current entry, and
`BX=CX=0` clears the entire queue and silences the speaker. Up to 32 entries
are retained. Unlike original DESQview, a full queue does not block the caller:
the excess entry is ignored until task scheduling can provide a safe wait.
Task reset clears the queue and disconnects the speaker.

`OSTACK` switches the foreground task from its caller stack to a bounded
512-byte resident stack, preserving the return location and caller flags.
`USTACK` restores the exact saved user `SS:SP`. The documented contract is
not nestable: a second `OSTACK` must be preceded by `USTACK`. Open MaxView
keeps invalid repeated `OSTACK` and unmatched `USTACK` calls as safe no-ops,
but portable programs must not depend on that extension.

Every task (32 task objects:  task N of the multitasking core has the N-th;
a sole program task 0's; a task's handle is valid from its first `INT 15h`
until it ends, `D708h`), sixteen timer slots and eight mailbox slots have
paragraph-aligned (and one keyboard object per task, type `0Ah`),
pointer-compatible object handles with the documented `FEDCh` signature. The
task reports type `08h`, mailboxes `09h`, and timers `0Bh`. `GETFOREGROUND`,
`DOSUSER`, `ISOBJ`, `OBJNEXT`, `WININFO` and the object-type query therefore
operate on real resident identities, not placeholder numbers. Starting
`OBJNEXT` at `0000:0000` returns the task, followed by allocated timers and
mailboxes in stable pool order and then the null end marker. The version-1.00 `WININFO` record identifies task
1, its owner handle, process status bit and the foreground-only constraint.
The `HANDLE` message implements the original caller-stack ABI. Selector `00h`
validates and returns a live task or timer pointer already in the DWORD;
selector `01h` returns the current task's window. Selectors `02h` through
`07h` return `0000:0000` because task-default mailbox, keyboard and OBJECTQ
objects do not exist yet. `NEW` classes `09h` and `0Bh` allocate one of eight
mailboxes or sixteen timers, and `FREE` class
`00h` releases it. One more allocation returns null, released handles stop
passing `ISOBJ`, and task reset reclaims every timer. `OPEN`, `CLOSE`, absolute
`WRITE` and relative `ADDTO` control timers; `SIZEOF`, `LEN` and `STATUS` query
them using the BIOS clock without a resident DOS call. Deadlines and durations
are bounded to one midnight wrap. Blocking `READ` remains unimplemented until
its scheduling and task-wakeup rules have conformance coverage.

Mailbox objects additionally provide a bounded FIFO write layer. Each of two
mailboxes stores four `WRITE`, `ADDTO` or `SUBFROM` records; `WRITE` and
`ADDTO` copy payloads of zero through 128 bytes, `SUBFROM` retains the caller's
far pointer to up to 65535 bytes (the DV C library's `tsk_new` hands a subtask
its 256-byte stack so). `SIZEOF` returns the queued-record count and `LEN` the total queued
bytes. `ERASE`, `CLOSE`, `FREE` and task reset discard pending records. A
closed or full mailbox, a copied payload over 128 bytes or a nonzero high length word
sets Carry and leaves the queue unchanged. `STATUS` remains the last-read
status and is initially zero. `READ` returns the oldest record's length and a
resident pointer, updates `STATUS`, and consumes the record. That pointer may
be invalidated by the next write or destructive operation on the mailbox.
`READINTO` instead copies the oldest ready record to the caller's buffer. A
short buffer receives a truncated record and the complete record is still
consumed. `ADDR` returns the task handle recorded when the last consumed
message was queued; it is null before the first successful read. In the
current single-task implementation every producer is the foreground task.
Unlike DESQview's scheduler-backed operation, an empty read returns
a zero length and null pointer with Carry set rather than blocking.
Task-default selectors are not yet implemented.

The producer of a `SUBFROM` record owns its referenced storage until that
record is read, erased, closed or freed. `READ` returns the original pointer;
`READINTO` copies from it at consumption time. Changing the referenced bytes
before consumption is therefore visible to the reader. Open MaxView validates
the pointer and applies the same four-record bound as `ADDTO`, but no 128-byte
bound, since nothing is copied.

Mailbox flags `0001h`, `0002h` and `0004h` are retained. The first requests
common-memory placement and is advisory because the bounded resident pool has
one storage class. Bit 1 permits `ADDTO` while the mailbox is closed. Bit 2
prevents `CLOSE` from discarding pending messages. Unsupported DV/X stream,
expanded-memory and non-owned modes are masked rather than advertised.

Mailbox names have explicit lengths and a 32-byte implementation maximum.
`SETNAME` copies the caller bytes, `GETNAME` copies the lesser of the stored
length and caller capacity, and neither operation adds a NUL terminator.
`FINDMAIL` performs an exact, case-sensitive byte comparison over live
mailboxes and returns the first stable pool match. Zero-length names are
treated as unnamed and are never found. Only explicit-handle selector `00h`
is implemented; task-default mailbox selectors remain pending.

Both keyboard injection calls use the real BIOS-format foreground queue.
`PUSHKEY` addresses the current task implicitly; `PUTKEY` additionally
requires the exact foreground task-handle segment and reports a full buffer.
Per-task queues will replace this shared foreground backing only when multiple
Open 386MAX contexts exist.

`LOCATE` treats the foreground task as one full-screen window. Starting at the
top of the window list (`ES=0`) returns its handle for coordinates inside the
physical text screen; searching below that sole window or outside the screen
returns zero. `GETBUF` accepts either zero for the default window or the exact
foreground handle and returns the active B000h/B800h text buffer and its
BIOS-reported size. An invalid handle returns a null, empty buffer. Window
`AT` accepts the same explicit handle or selector `01h` for the default window
and maps valid row/column coordinates to the active BIOS text cursor.

`PROCESSMEM` accepts the exact foreground task handle. It reports the current
DOS process allocation from its owning memory-control block and accounts for
the resident task-system slots in paragraphs. No shared or swapped-memory flag
is set in foreground mode. Because current-PSP discovery is a DOS call, invoke
this service from normal process context, not a hardware interrupt handler.
An invalid handle returns `AX=FFFFh` and zero counts as an Open MaxView error
extension.

`GETDVPATH` captures the directory containing `MAXVTSR.COM` before the loader
becomes resident. It always clears the unused part of the caller's 67-byte
buffer and includes a terminating NUL. A root installation is returned in
drive-root form such as `C:\`.

## Open MaxView private diagnostics

Private calls use `INT 2Fh` and are for Open MaxView tools and tests, not for
applications expecting the DESQview interface.

| `AX` | Return |
|---|---|
| `D700h` | `BX=4F44h` (`OD`), `CX=0024h`, `DX=0250h` |
| `D701h` | `BX=FFFFh` capability bits, `CX=critical depth`, `DX=video segment` |
| `D702h` | Reset critical depth, API level and task modes; release task memory, timers and mailboxes |
| `D703h` | `BX=API level`, `CX=program number`, `DX=task-mode bits` |
| `D704h` | `BX=FFFFh` extended capability bits, `CX=DX=0` |
| `D705h` | `BX=3FFFh` extended compatibility capability bits, `CX=DX=0` |
| `D706h` | Current normalized sound frequency in `BX`, remaining ticks in `CX`, queued entries in `DX` |
| `D70Ch` | From the host:  `BX` = task, `ES:DI` = its title (up to 16 bytes, 0 ends), for its window's frame; gone at the task's end (`D708h`) |
| `D70Dh` | For the host:  `BX` = task; `AX=0`, `DX` = the place (row, column) of its sized own window's contents and `CX` its size (rows, columns), else `AX=1`; `MAXVIEW` gives the task's desk window that size and place, as DESQview's |
| `D70Eh` | For the host:  `BX` = task; `DX:AX` = the notifications its window asked for (bit N:  event `40h`+N); gone at the task's end |
| `D70Fh` | From the host:  `BX` = task, `ES:DI`, `CX` bytes (up to 128) into its own mailbox (made if it has none), sender 0; `DX` bit 0:  bytes 1-4 its window's handle; `AX=0`, else `AX=1` |
| `D70Bh` | For the host (task 0, `mvhost_appstart`):  `AX=0`, `ES:BX` = the pending `APP_START` (byte 1 asked; byte the asking task; word answer; word size; the DVP); the host writes the new task (0:  none) and sets the first byte to 2. `AX=1`:  none asked |
| `D709h` | `BX=1`:  the multitasking core switches tasks now, `BX=0`:  no longer (it calls it); `READ`/`READINTO` of an empty mailbox wait only meanwhile |
| `D708h` | `BX` = a task that ended (the multitasking core calls it):  its mailboxes are freed (the owner is the task's `APPNUM` at `NEW`; its `GETMEM` pool goes with its state block), its common memory and timers stay, as DESQview 2.80 when a window is closed |
| `D707h` | `AX=0`, `ES:BX` = the per-task state block (API level, error policy, justify/C-style, keyboard-mouse mode, critical nesting, second-level callbacks, the stream, field `READ` and window object being worked on, then the `GETMEM` pool, the OSTACK state and stack and the stack of the calls), `CX` = its size, `DX` = the part a new task inherits (the pool starts free); the multitasking core saves and loads it on each task switch, as DESQview keeps this state per window. A block over the core's room (3520 bytes, 160 inherited) is an error of `MVRUN` ("MAXVTSR's per-task state too big"):  the tasks would share one state |

For `D703h`, bit 0 of `DX` is automatic viewport justification and bit 1 is
C-style linefeed interpretation. For `D704h`, bits 0 through 15 advertise
`ISOBJ`, object-type, foreground-handle, `GETVER`, `DOSUSER`, `OBJNEXT`,
`WININFO`, targeted `PUTKEY`, `GETDVPATH`, `LOCATE`, `GETBUF` and `PROCESSMEM`
plus conventional-memory, expanded-memory, `DBGPOKE` status-line output and
keyboard-mouse mode. The declarations are in `include/odqapi.h`.
For `D705h`, bit 0 advertises the bounded `HANDLE` message subset, bit 1
advertises timer `NEW`/`FREE`, and bit 2 advertises nonblocking timer control
and queries. Later message classes receive separate bits rather than being
inferred from API version 2.80.
Bit 3 advertises the bounded mailbox lifecycle and nonblocking status subset.
Bit 4 advertises the bounded by-value mailbox queue, count/length queries and
queue erasure; it does not advertise `READ`.
Bit 5 advertises ready-record `READINTO`; it does not advertise a blocking
empty-mailbox wait.
Bit 6 advertises base mailbox `SETFLAGS`/`GETFLAGS` behavior for bits 0-2.
Bit 7 advertises bounded explicit-handle mailbox names and `FINDMAIL`.
Bit 8 advertises by-value mailbox `WRITE` with implicit status zero.
Bit 9 advertises pointer-return mailbox `READ` for ready records; it does not
advertise a blocking empty-mailbox wait or timer `READ`.
Bit 10 advertises bounded mailbox `SUBFROM` records retained by far reference.
Bit 11 advertises mailbox `ADDR` sender identity for the most recently
consumed record.
Bit 12 advertises foreground window `AT` cursor positioning for explicit and
task-default selectors.
Bit 13 advertises real foreground `OSTACK`/`USTACK` switching to a bounded
resident task stack.

## Open 386MAX QPI wrapper

`include/maxbackend.h` separates the private Open-MaxView identity/status ABI
from standard QPI operations. `odq_max_backend_query` must succeed before any
context call. Its `qpi_context` member and the context token are 32-bit
physical page-frame numbers, matching QPI's `EDX` contract.

`odq_max_context_clone` uses QPI `04h` to allocate one page and `06h` to clone
the active 0-4 MB page table into it. It never invokes `08h`, so the clone is
not made active. This first wrapper owns at most one clone. If `06h` fails it
immediately attempts to roll the `04h` allocation back through `05h`.

`odq_max_context_activate` accepts only the owned clone, calls QPI `08h` and
then verifies the active frame through `07h`. `odq_max_context_restore` uses
`08h` to return to the root frame captured by the first successful backend
query while private status identifies context ID 1. A query made from any
other administrative context reports status but does not enable lifecycle
calls. If activation verification fails, the wrapper immediately attempts
root restoration. Callers must treat a failed restoration as fatal and must
not start Windows or free the clone.

`odq_max_context_release` accepts only that owned, non-active clone and clears
the caller's token after QPI `05h` succeeds. Empty, foreign and duplicate
tokens fail closed. These calls establish safe resource lifetime only; they
are not a scheduler or permission to free the root/active context. Release is
explicitly rejected until a verified root restoration has cleared the active
state. It is also rejected while any owned private data page remains allocated.

`odq_max_page_allocate` and `odq_max_page_release` manage a fixed pool of four
private 4 KiB data pages with QPI `04h`/`05h`. Allocation requires an existing
clone and the verified root context; release additionally requires that no
replacement mapping is active. Pool overflow, release from the active clone,
and empty or foreign page tokens fail closed. Slots are independently owned
and may be released in any order after mappings have been restored. Because
QPI `0Ah` accepts a 16-bit physical page frame, mapping an allocated frame
outside that representable range is rejected rather than truncated; the full
32-bit allocation token remains available for release.

`odq_max_mapping_query`, `odq_max_mapping_install`,
`odq_max_mapping_commit` and `odq_max_mapping_restore` provide the first
bounded part of the task-memory map. They accept a 4 KiB linear-page number
from `0000h` through `03FFh` and use QPI `09h`/`0Ah` only while this wrapper's
owned clone is active. The mapping record contains the linear page, the saved
original 16-bit physical frame, the requested frame, an installed flag and a
committed flag. The requested frame must be the private page owned by this
wrapper. Up to four replacements may be outstanding, and their linear-page
numbers must be unique.

Installation reads the old frame and verifies the new frame, but initially
leaves that table entry uncommitted. Any uncommitted or unverifiable entry
blocks root restoration. `odq_max_mapping_commit` validates the complete
record against backend-owned state; a verified switch back to root is
permitted only after every installed entry is committed. The replacements
then remain in the inactive clone. The clone must be reactivated before
querying or restoring them. Restoration writes each saved frame and reads it
back before clearing that entry's two flags. Any installed mapping, committed
or not, blocks release of all data pages and the clone.

The mapping record and the backend code, data and active stack must remain
reachable while these calls run; callers therefore must not use this
low-level operation to replace a page containing any of them. The wrapper
currently tracks frame identity, not raw PTE flag bits. Use of QPI
`1F00h`/`1F01h` will be required before mappings with special cache or device
attributes are supported.

These assembly entry points follow Open Watcom's 16-bit register calling
convention. Registers not used for parameters or the `AX` return value are
preserved across the public wrapper even when an underlying QPI call uses
them. This is part of the C API contract, not merely an optimization detail.

## Conformance probe

After loading `MAXVTSR`, run `DVPROBE`. It validates the presence/version
call, resident installation path, task defaults, keyboard-mouse mode,
`APPNUM`, `APILEVEL`,
`JUSTIFY`, `CSTYLE`, error policy,
task/common-memory allocation, bounds and release, the resident
conventional- and expanded-memory status services,
physical status-line debug output,
foreground task handle and its validation/type,
navigates physical coordinates and validates the foreground text buffer,
navigates current-process and bounded system-memory accounting,
navigates the resident object list, validates DOS ownership and the versioned
window-information record,
nested `BEGINC`/`ENTERC` regions, `GETCRIT`, `SCRNINFO`, video identity,
alternate video-buffer calls, foreground `PUSHKEY`, targeted `PUTKEY` and the
`HANDLE` caller-stack ABI, including valid, foreign and unavailable object
selectors. The separate `OBJPROBE.COM` exhausts the four-timer pool, checks
unique pointer-compatible handles, validates object identity/type and
enumeration, exercises open/close, relative and absolute countdown starts,
elapsed/remaining/state queries and stack consumption, frees and reuses a slot, verifies reset
reclamation, and cleans up its final timer. `DVPROBE` also reports whether the versioned
Open 386MAX backend ABI is available and, when it is, the standard QPI version
and active page-table frame. Against a context-capable provider it also checks
active/root and empty-token rejection, rejection of a second outstanding
clone, allocation and exhaustion of the four-page private pool, a four-entry
saved/set/read-back/restored mapping table backed by those QPI data pages,
rejection of a root switch before every entry is committed, persistence across
a verified root/clone switch after full commit, refusal to release resources
while any mapping remains installed, and page/context release only after
verified restoration.
