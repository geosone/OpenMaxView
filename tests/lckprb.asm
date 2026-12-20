; SPDX-License-Identifier: GPL-3.0-or-later
; LOCK probe (tests/qemu, case lock; dvcompare lock):
;   LCKPRB V out   the holder:  NEW mailbox named LCKPRB, LOCK, 20 s counting,
;                  CLOSE;  writes "locked" and "closed"
;   LCKPRB C out   waits 3 s, FINDMAIL LCKPRB, LOCK (waits until V's CLOSE),
;                  CLOSE;  writes "waited N" (the ticks it waited, 18 a second)
;                  and "found 1"

        .model tiny
        .386
        .code
        org 100h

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
        mov     ah,3Ch
        xor     cx,cx
        mov     dx,offset fname
        int     21h
        jc      fail
        mov     handle,ax
        mov     di,offset line
        cmp     role,'C'
        je      control

; the holder
        mov     ax,1200h        ; NEW mailbox, OPEN
        mov     bx,0109h
        int     15h
        pop     dx
        pop     ax
        mov     word ptr mbx,dx
        mov     word ptr mbx+2,ax
        push    word ptr mbx+2
        push    word ptr mbx
        mov     ax,1200h
        mov     bx,0C00h
        int     15h
        push    ds              ; SETNAME "LCKPRB"
        push    offset mname
        push    0
        push    6
        push    word ptr mbx+2
        push    word ptr mbx
        mov     ax,1200h
        mov     bx,1100h
        int     15h
        push    word ptr mbx+2  ; LOCK
        push    word ptr mbx
        mov     ax,1200h
        mov     bx,1400h
        int     15h
        mov     si,offset t_locked
        call    puts
        call    putnl
        mov     cx,20 * 18
        call    busy
        push    word ptr mbx+2  ; CLOSE (the lock goes)
        push    word ptr mbx
        mov     ax,1200h
        mov     bx,0D00h
        int     15h
        mov     si,offset t_closed
        call    puts
        call    putnl
        jmp     done

; the other one:  3 s, find the mailbox, LOCK, the ticks it took
control:
        mov     cx,3 * 18
        call    busy
        push    cs
        pop     es
        mov     di,offset mname
        mov     cx,6
        mov     ax,0DE0Eh
        int     15h
        mov     cs:foundf,bx
        mov     word ptr cs:mbx,si      ; (DS:SI the mailbox:  DS back)
        mov     word ptr cs:mbx+2,ds
        push    cs
        pop     ds
        mov     di,offset line
        mov     si,offset t_found
        call    puts
        mov     ax,bx
        add     al,'0'
        stosb
        call    putnl
        cmp     foundf,1
        jne     done
        push    es
        push    40h
        pop     es
        mov     bx,es:[6Ch]
        mov     lckt,bx
        pop     es
        mov     di,offset line
        mov     si,offset t_locking
        call    puts
        call    putnl
        push    word ptr mbx+2
        push    word ptr mbx
        mov     ax,1200h
        mov     bx,1400h
        int     15h
        push    es
        push    40h
        pop     es
        mov     ax,es:[6Ch]
        pop     es
        sub     ax,lckt
        push    ax
        push    word ptr mbx+2  ; CLOSE
        push    word ptr mbx
        mov     ax,1200h
        mov     bx,0D00h
        int     15h
        pop     lckt
        push    cs
        pop     es
        mov     di,offset line
        mov     si,offset t_waited
        call    puts
        mov     ax,lckt
        call    putdec16
        call    putnl
done:   mov     ah,3Eh
        mov     bx,handle
        int     21h
        mov     ax,4C00h
        int     21h

putdec16 proc near
        push    bx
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
        pop     bx
        ret
putdec16 endp

usage:  mov     dx,offset utext
        mov     ah,9
        int     21h
fail:   mov     ax,4C01h
        int     21h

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
utext   db      'LCKPRB V|C file',13,10,'$'
t_locked db     'locked',0
t_closed db     'closed',0
t_locking db    'locking',0
t_found db      'found ',0
t_waited db     'waited ',0
mname   db      'LCKPRB'
role    db      ?
handle  dw      ?
lckt    dw      ?
foundf  dw      ?
mbx     dd      ?
fname   db      80 dup (?)
line    db      128 dup (?)

        end     start
