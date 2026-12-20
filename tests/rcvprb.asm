; SPDX-License-Identifier: GPL-3.0-or-later
; Error recovery (tests/qemu):  RCVPRB file
;   "new AL=aa size AL=bb plain AL=cc":  NEW mailbox with BH=81h
;   (AL=FFh before), SIZEOF with BH=88h, then a plain SIZEOF (BH=08h):  AL
;   after each (error recovery:  00h, the plain one leaves FFh)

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

        mov     si,offset t_new
        call    puts
        mov     ax,12FFh        ; NEW mailbox, with error recovery
        mov     bx,8109h
        int     15h
        pop     dx
        pop     bx
        mov     word ptr win,dx
        mov     word ptr win+2,bx
        call    putal
        mov     al,' '
        stosb
        mov     ax,bx
        call    putptr
        mov     si,offset t_size
        call    puts
        push    word ptr win+2
        push    word ptr win
        mov     ax,12FFh        ; SIZEOF, with error recovery
        mov     bx,8800h
        int     15h
        pop     dx
        pop     bx
        push    dx
        call    putal
        mov     al,' '
        stosb
        pop     ax
        call    puthex
        mov     si,offset t_bad
        call    puts
        push    1234h           ; a handle that is none, SIZEOF 88h
        push    0
        mov     ax,12FFh
        mov     bx,8800h
        int     15h
        call    putal
        mov     si,offset t_plain
        call    puts
        push    word ptr win+2
        push    word ptr win
        mov     ax,12FFh        ; SIZEOF
        mov     bx,0800h
        int     15h
        pop     dx
        pop     bx
        call    putal
        call    putnl
        mov     ah,3Eh
        mov     bx,handle
        int     21h
        mov     ax,4C00h
        int     21h

; AL as two hex digits
putal   proc near
        push    ax
        call    puthex8
        pop     ax
        ret
putal   endp

usage:  mov     dx,offset utext
        mov     ah,9
        int     21h
fail:   mov     ax,4C01h
        int     21h

; CX ticks, with PAUSE
wait_ticks proc near
        push    es
        push    40h
        pop     es
        mov     bx,es:[6Ch]
@@:     mov     ax,1000h
        int     15h
        mov     ax,es:[6Ch]
        sub     ax,bx
        cmp     ax,cx
        jb      @B
        pop     es
        ret
wait_ticks endp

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

utext   db      'ERRPRB2 file',13,10,'$'
t_new   db      'new AL=',0
t_size  db      ' size AL=',0
t_plain db      ' plain AL=',0
t_bad   db      ' bad handle AL=',0
handle  dw      0
win     dd      0
fname   db      80 dup (0)
line    db      80 dup (0)

        end     start
