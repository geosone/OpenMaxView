; SPDX-License-Identifier: GPL-3.0-or-later
; Does a new mailbox with a message enter the OBJECTQ (tests/qemu, case mbq)?  MBQPRB file
;   "A" the timer's handle, "B" the mailbox's, "r1"/"r2" the READ 07h twice
;   (the mailbox at once if it is queued, else the timer after 1 s)
; (from priprb.asm)
;
;   "A SSSS:OOOO" "B SSSS:OOOO"  two new mailboxes, a message written to
;   each, B's priority set to 15h (A's stays 0Ah);
;   "pri A 0000000A B 00000015"  GETPRI of both
;   "r1 .." "r2 .."  the READ 07h twice:  B's handle first, then A's

        .model tiny
        .386
        .code
        org 100h

start:
        mov     si,81h
@@:     lodsb
        cmp     al,' '
        je      @B
        cmp     al,13
        je      usage
        mov     di,offset fname
@@:     stosb
        lodsb
        cmp     al,' '
        je      @F
        cmp     al,13
        jne     @B
@@:     mov     byte ptr [di],0
        mov     ah,3Ch
        xor     cx,cx
        mov     dx,offset fname
        int     21h
        jc      fail
        mov     handle,ax
        mov     di,offset line
        mov     si,offset t_a   ; the timer
        call    newmbx
        mov     word ptr hA,dx
        mov     word ptr hA+2,ax
        mov     ax,1200h        ; a new mailbox, opened, one message in it
        mov     bx,0109h
        int     15h
        pop     dx
        pop     ax
        mov     word ptr hB,dx
        mov     word ptr hB+2,ax
        mov     si,offset t_b
        call    puts
        mov     ax,word ptr hB+2
        mov     dx,word ptr hB
        call    putptr
        call    putnl
        push    word ptr hB+2
        push    word ptr hB
        mov     ax,1200h
        mov     bx,0C00h
        int     15h
        push    ds
        push    offset mmsg
        push    0
        push    1
        push    word ptr hB+2
        push    word ptr hB
        mov     ax,1200h
        mov     bx,0500h
        int     15h
        mov     bx,offset hA    ; the timer 1 s
        call    wr
        mov     si,offset t_r1
        call    rdq
        mov     si,offset t_r2
        call    rdq
        mov     ah,3Eh
        mov     bx,handle
        int     21h
        mov     ax,4C00h
        int     21h

; NEW timer, "SI SSSS:OOOO"
newmbx  proc near
        call    puts
        mov     ax,1200h
        mov     bx,010Bh
        int     15h
        pop     dx
        pop     ax
        push    dx
        push    ax
        call    putptr
        call    putnl
        pop     ax
        pop     dx
        ret
newmbx  endp

; ADDTO 1 s to the timer at BX (handle dword)
wr      proc near
        push    0
        push    100
        push    word ptr [bx+2]
        push    word ptr [bx]
        mov     ax,1200h
        mov     bx,0A00h
        int     15h
        ret
wr      endp

; SIZEOF of the mailbox at BX:  decimal
getsize  proc near
        push    word ptr [bx+2]
        push    word ptr [bx]
        mov     ax,1200h
        mov     bx,0800h
        int     15h
        pop     ax
        pop     dx
        call    putdec
        ret
getsize  endp

; GETPRI of the mailbox at BX:  8 hex digits
getpri  proc near
        push    word ptr [bx+2]
        push    word ptr [bx]
        mov     ax,1200h
        mov     bx,0700h
        int     15h
        pop     cx              ; the low word first (top)
        pop     dx
        mov     ax,dx
        call    puthex
        mov     ax,cx
        call    puthex
        ret
getpri  endp

usage:  mov     dx,offset utext
        mov     ah,9
        int     21h
fail:   mov     ax,4C01h
        int     21h

; "text SI SSSS:OOOO":  HANDLE BX
hnd     proc near
        call    puts
        mov     ax,1200h
        int     15h
        pop     dx
        pop     ax
        call    putptr
        call    putnl
        ret
hnd     endp


; READ 07h:  "SI B d1 d2 d3"
rdq     proc near
        call    puts
        mov     savsp,sp
        mov     ax,1200h
        mov     bx,0407h
        int     15h
        mov     bp,sp
        mov     cx,savsp
        sub     cx,sp
        mov     ax,cx
        mov     al,' '
        stosb
        mov     ax,cx
        call    putdec
        shr     cx,2
        cmp     cx,3
        jbe     @F
        mov     cx,3
@@:     jcxz    rdq_done
@@:     mov     al,' '
        stosb
        mov     dx,[bp]
        mov     ax,[bp+2]
        call    putptr
        add     bp,4
        loop    @B
rdq_done:
        mov     sp,savsp
        call    putnl
        ret
rdq     endp

; AX:DX (segment, offset) as SSSS:OOOO to DI
putptr  proc near
        call    puthex
        mov     al,':'
        stosb
        mov     ax,dx
        call    puthex
        ret
putptr  endp

puthex  proc near
        push    ax
        mov     al,ah
        call    puthex8
        pop     ax
puthex  endp                    ; (falls through:  AL)
puthex8 proc near
        push    ax
        shr     al,4
        call    nibble
        pop     ax
        and     al,0Fh
nibble: add     al,'0'
        cmp     al,'9'
        jbe     @F
        add     al,7
@@:     stosb
        ret
puthex8 endp

putdec  proc near
        push    bx
        push    dx
        push    cx
        mov     bx,10
        xor     cx,cx
@@:     xor     dx,dx
        div     bx
        push    dx
        inc     cx
        or      ax,ax
        jnz     @B
@@:     pop     ax
        add     al,'0'
        stosb
        loop    @B
        pop     cx
        pop     dx
        pop     bx
        ret
putdec  endp

; text SI to DI
puts    proc near
@@:     lodsb
        or      al,al
        jz      @F
        stosb
        jmp     @B
@@:     ret
puts    endp

; the line (offset line .. DI) + CR LF to the file, committed
putnl   proc near
        push    cx
        mov     ax,0A0Dh
        stosw
        mov     cx,di
        mov     dx,offset line
        sub     cx,dx
        mov     ah,40h
        mov     bx,handle
        int     21h
        mov     ah,68h
        int     21h
        mov     di,offset line
        pop     cx
        ret
putnl   endp

utext   db      'MBQPRB file',13,10,'$'
t_a     db      'A ',0
t_b     db      'B ',0
t_pri   db      'pri A ',0
t_b2    db      ' B ',0
t_r1    db      'r1',0
t_r2    db      'r2',0
t_r3    db      'r3',0
t_cnt   db      'cnt A ',0
tmr     dd      0
mmsg    db      'm'
handle  dw      0
savsp   dw      0
tmpa    dw      0
tmpd    dw      0
hA      dd      0
hB      dd      0
fname   db      80 dup (0)
line    db      80 dup (0)

        end     start
