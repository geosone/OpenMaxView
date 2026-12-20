; SPDX-License-Identifier: GPL-3.0-or-later
; PGMINT probe for the multitasking core (tests/qemu):
;   PGMPRB V out     the victim:  counts a dword in CMOS RAM (78h-7Bh), its
;                    own handle (HANDLE 01h) in CMOS 7Ch-7Dh; ends when CMOS
;                    7Eh is 1
;   PGMPRB C out     the controller:  two PGMINTs (routine 1, then 2) to
;                    that handle
; Both routines (in the victim's copy of this program) append their digit to
; a string.  V writes "handle HHHH" and, at its end, "order S" (the digits in
; the order they ran:  21 as the last PGMINT runs first) and "ret N" (the
; counter after the routines:  it went on counting).  C writes "sent".

        .model tiny
        .386
        .code
        org 100h

CMOSCNT equ     78h
CMOSHND equ     7Ch
CMOSFLG equ     7Eh

start:
        mov     si,81h
@@:     lodsb
        cmp     al,' '
        je      @B
        and     al,0DFh
        mov     role,al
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
        cmp     role,'V'
        je      @F
        cmp     role,'C'
        jne     usage
@@:     mov     ah,3Ch
        xor     cx,cx
        mov     dx,offset fname
        int     21h
        jc      fail
        mov     handle,ax
        mov     di,offset line
        cmp     role,'C'
        je      control

; the victim:  its handle in V.TXT (committed), counting for 20 s
        mov     ax,1200h        ; HANDLE 01h:  the current task
        mov     bx,0001h
        int     15h
        pop     dx
        pop     ax
        mov     myhnd,ax
        mov     si,offset t_handle
        call    puts
        mov     ax,myhnd
        call    puthex
        call    putnl
        mov     si,offset t_cs  ; the routines run in this task:  its segment
        call    puts
        mov     ax,cs
        call    puthex
        call    putnl
        push    es
        push    40h
        pop     es
        mov     bx,es:[6Ch]
vloop:  inc     dword ptr cnt   ; counting 20 s, a PAUSE each time round:
        mov     ax,1000h        ; DESQview delivers a PGMINT when the task calls it
        int     15h
        mov     ax,es:[6Ch]
        sub     ax,bx
        cmp     ax,20 * 18
        jb      vloop
        pop     es
vend:   mov     si,offset t_order
        call    puts
        mov     si,offset order
@@:     lodsb
        or      al,al
        jz      @F
        stosb
        jmp     @B
@@:     call    putnl
        mov     si,offset t_ret
        call    puts
        mov     eax,cnt
        call    putdec32
        call    putnl
        jmp     done

r1:     push    bx
        mov     bx,cs:ocnt
        mov     byte ptr cs:order[bx],'1'
        inc     cs:ocnt
        pop     bx
        retf
r2:     push    bx
        mov     bx,cs:ocnt
        mov     byte ptr cs:order[bx],'2'
        inc     cs:ocnt
        pop     bx
        retf

; the controller:  the victim's handle from V.TXT (10 s at most), two
; PGMINTs, then the stop file
control:
        push    es
        push    40h
        pop     es
        mov     si,es:[6Ch]
cwait:  mov     ax,1000h
        int     15h
        mov     ax,3D00h        ; V.TXT, "handle HHHH"
        mov     dx,offset vname
        int     21h
        jc      short cagain
        mov     bx,ax
        mov     ah,3Fh
        mov     cx,24
        mov     dx,offset rbuf
        int     21h
        pushf
        push    ax
        mov     ah,3Eh
        int     21h
        pop     ax
        popf
        jc      short cagain
        cmp     ax,22           ; "handle HHHH" CR LF "cs SSSS" CR LF
        jb      short cagain
        mov     bx,offset rbuf+7
        call    parsehex
        jc      short cagain
        push    ax
        mov     bx,offset rbuf+16
        call    parsehex
        mov     vcs,ax
        pop     ax
        jnc     short cgot
cagain: mov     ax,es:[6Ch]
        sub     ax,si
        cmp     ax,182
        jb      cwait
        push    cs
        pop     es
        mov     si,offset t_to
        call    puts
        mov     si,offset rbuf
        mov     cx,12
@@:     lodsb
        cmp     al,' '
        jae     short $+4
        mov     al,'.'
        stosb
        loop    @B
        call    putnl
        jmp     fail
cgot:   pop     es
        mov     vhnd,ax
        mov     cx,18           ; let it count
        call    busy
        mov     bx,vhnd
        mov     dx,vcs
        mov     cx,offset r1
        mov     ax,1021h        ; PGMINT
        int     15h
        mov     bx,vhnd
        mov     dx,vcs
        mov     cx,offset r2
        mov     ax,1021h
        int     15h
        mov     si,offset t_sent
        call    puts
        call    putnl
        mov     cx,36
        call    busy
done:   mov     ah,3Eh
        mov     bx,handle
        int     21h
        mov     ax,4C00h
        int     21h

usage:  mov     dx,offset utext
        mov     ah,9
        int     21h
fail:   mov     ax,4C01h
        int     21h

; 1 s of the victim counting before STOP
sample  proc near
        mov     cx,18
        call    busy
        ret
sample  endp

; BX -> 4 hex digits:  AX (CF set:  not hex)
parsehex proc near
        xor     ax,ax
        mov     cx,4
@@:     shl     ax,4
        mov     dl,[bx]
        inc     bx
        sub     dl,'0'
        jb      short ph_bad
        cmp     dl,9
        jbe     short ph_ok
        sub     dl,7
        cmp     dl,15
        ja      short ph_bad
ph_ok:  or      al,dl
        loop    @B
        clc
        ret
ph_bad: stc
        ret
parsehex endp

; BL = CMOS register:  AL = its value / AL to it (cmosw)
cmosr   proc near
        pushf
        cli
        mov     al,bl
        out     70h,al
        in      al,71h
        popf
        ret
cmosr   endp
cmosw   proc near
        pushf
        cli
        push    ax
        mov     al,bl
        out     70h,al
        pop     ax
        out     71h,al
        popf
        ret
cmosw   endp

; EAX = the counter (CMOS 78h-7Bh), putcnt:  EAX to it
getcnt  proc near
        push    cx
        push    edx
        pushf
        cli
        xor     edx,edx
        mov     cx,4
@@:     mov     al,CMOSCNT-1
        add     al,cl
        out     70h,al
        in      al,71h
        shl     edx,8
        mov     dl,al
        loop    @B
        mov     eax,edx
        popf
        pop     edx
        pop     cx
        ret
getcnt  endp

putcnt  proc near
        push    cx
        push    edx
        push    eax
        mov     edx,eax
        mov     cl,CMOSCNT
@@:     mov     al,cl
        out     70h,al
        mov     al,dl
        out     71h,al
        shr     edx,8
        inc     cl
        cmp     cl,CMOSCNT+4
        jb      @B
        pop     eax
        pop     edx
        pop     cx
        ret
putcnt  endp

; CX ticks:  busy (no DOS, no BIOS but the tick count)
busy    proc near
        push    es
        push    40h
        pop     es
        mov     bx,es:[6Ch]
@@:     mov     ax,es:[6Ch]
        sub     ax,bx
        cmp     ax,cx
        jb      @B
        pop     es
        ret
busy    endp

; text SI to DI
puts    proc near
@@:     lodsb
        or      al,al
        jz      @F
        stosb
        jmp     @B
@@:     ret
puts    endp

; the line (offset line .. DI) + CR LF to the file
putnl   proc near
        mov     ax,0A0Dh
        stosw
        mov     cx,di
        mov     dx,offset line
        sub     cx,dx
        mov     ah,40h
        mov     bx,handle
        int     21h
        mov     ah,68h          ; committed (the other window reads it)
        mov     bx,handle
        int     21h
        mov     di,offset line
        ret
putnl   endp

putdec32 proc near
        push    ebx
        push    edx
        push    cx
        mov     ebx,10
        xor     cx,cx
@@:     xor     edx,edx
        div     ebx
        push    dx
        inc     cx
        or      eax,eax
        jnz     @B
@@:     pop     ax
        add     al,'0'
        stosb
        loop    @B
        pop     cx
        pop     edx
        pop     ebx
        ret
putdec32 endp

puthex  proc near
        push    cx
        mov     cx,4
@@:     rol     ax,4
        push    ax
        and     al,0Fh
        add     al,'0'
        cmp     al,'9'
        jbe     hexok
        add     al,7
hexok:  stosb
        pop     ax
        loop    @B
        pop     cx
        ret
puthex  endp

utext   db      'PGMPRB V|C file',13,10,'$'
t_handle db     'handle ',0
t_cs    db      'cs ',0
t_order db      'order ',0
t_to    db      'timeout ',0
stopf   db      'C:\PGMSTOP.TXT',0
vname   db      'C:\V.TXT',0
rbuf    db      20 dup (0)
cnt     dd      0
t_ret   db      'ret ',0
t_sent  db      'sent',0
order   db      8 dup (0)
ocnt    dw      0
role    db      ?
handle  dw      ?
myhnd   dw      ?
vhnd    dw      ?
vcs     dw      ?
c1      dd      ?
c2      dd      ?
fname   db      80 dup (?)
line    db      128 dup (?)

        end     start
