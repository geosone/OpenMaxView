; SPDX-License-Identifier: GPL-3.0-or-later
; STOP, START and POSTTASK probe for the multitasking core (tests/qemu):
;   STOPPRB V out     the victim:  counts a dword in CMOS RAM (78h-7Bh), its
;                     own handle (HANDLE 01h) in CMOS 7Ch-7Dh; when CMOS 7Eh
;                     is 1 it waits in READ 07h (its OBJECTQ)
;   STOPPRB C out     the controller:  STOP, START, POSTTASK on that handle
; V writes "handle HHHH" and, when its READ returns, "posted HHHH" (the
; handle READ gave).  C writes
;   "stop C1 C2"      the counter 2 s and 4 s after STOP:  C1 = C2
;   "start C3"        2 s after START:  C3 well above C2
;   "post sent"       the POSTTASK is done (V wakes)
; and ends; V ends after its READ (a failed POSTTASK:  nothing written).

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

; the victim
        mov     ax,1200h        ; HANDLE 01h:  the current task
        mov     bx,0001h
        int     15h
        pop     dx
        pop     ax
        mov     myhnd,ax
        push    ax
        mov     bl,CMOSHND
        call    cmosw
        pop     ax
        mov     bl,CMOSHND+1
        xchg    al,ah
        call    cmosw
        mov     si,offset t_handle
        call    puts
        mov     ax,myhnd
        call    puthex
        call    putnl
        xor     eax,eax
        call    putcnt
vloop:  cli                     ; counting (the controller stops it)
        call    getcnt
        inc     eax
        call    putcnt
        sti
        mov     bl,CMOSFLG
        call    cmosr
        cmp     al,1
        jne     vloop
        mov     ax,1200h        ; READ 07h:  wait for an object
        mov     bx,0407h
        int     15h
        pop     dx
        pop     ax
        push    ax
        mov     si,offset t_posted
        call    puts
        pop     ax
        call    puthex
        call    putnl
        jmp     done

; the controller:  the victim's handle (10 s at most)
control:
        push    es
        push    40h
        pop     es
        mov     si,es:[6Ch]
@@:     mov     ax,1000h
        int     15h
        mov     bl,CMOSHND
        call    cmosr
        mov     dl,al
        mov     bl,CMOSHND+1
        call    cmosr
        mov     dh,al
        mov     cx,dx
        mov     ax,es:[6Ch]
        sub     ax,si
        cmp     ax,182
        jae     fail
        or      cx,cx
        jz      @B
        pop     es
        mov     vhnd,cx
        call    sample          ; let it count
        mov     cx,vhnd
        mov     es,cx
        mov     ax,101Dh        ; STOP
        int     15h
        push    cs              ; (ES was the handle's)
        pop     es
        mov     cx,36
        call    busy
        call    getcnt
        mov     c1,eax
        mov     cx,36
        call    busy
        call    getcnt
        mov     c2,eax
        mov     si,offset t_stop
        call    puts
        mov     eax,c1
        call    putdec32
        mov     al,' '
        stosb
        mov     eax,c2
        call    putdec32
        call    putnl
        mov     es,vhnd
        mov     ax,101Eh        ; START
        int     15h
        push    cs
        pop     es
        mov     cx,36
        call    busy
        call    getcnt
        mov     si,offset t_start
        call    puts
        call    putdec32
        call    putnl
        mov     al,1            ; now the victim waits in its OBJECTQ
        mov     bl,CMOSFLG
        call    cmosw
        mov     cx,36
        call    busy
        mov     ax,102Bh        ; POSTTASK
        mov     bx,vhnd
        int     15h
        mov     si,offset t_post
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

utext   db      'STOPPRB V|C file',13,10,'$'
t_handle db     'handle ',0
t_posted db     'posted ',0
t_stop  db      'stop ',0
t_start db      'start ',0
t_post  db      'post sent',0
role    db      ?
handle  dw      ?
myhnd   dw      ?
vhnd    dw      ?
c1      dd      ?
c2      dd      ?
fname   db      80 dup (?)
line    db      128 dup (?)

        end     start
