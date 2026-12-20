; SPDX-License-Identifier: GPL-3.0-or-later
; EOF (tests/qemu):  EOFPRB file
;   "win E1 E2" EOF of a new window object (4 rows) with the cursor at
;   row 0 (E1) and at row 4, past its end (E2);  "mbx E1 E2" of a new,
;   open mailbox empty (E1) and after a WRITE (E2)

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

        mov     si,offset t_win
        call    puts
        push    ds              ; WRITE 01h of stream E6h 4,12
        push    offset strm0
        push    0
        push    strm0len
        mov     ax,1200h
        mov     bx,0501h
        int     15h
        pop     dx
        pop     ax
        mov     word ptr win,dx
        mov     word ptr win+2,ax
        xor     dx,dx           ; AT rows 0..6 of its 4:  EOF each
        mov     cx,7
rows:   push    cx
        push    dx
        call    at
        call    eof
        mov     al,' '
        stosb
        pop     dx
        pop     cx
        inc     dx
        loop    rows
        call    putnl
        mov     si,offset t_mbx
        call    puts
        mov     ax,1200h        ; NEW mailbox, OPEN
        mov     bx,0109h
        int     15h
        pop     dx
        pop     ax
        mov     word ptr win,dx
        mov     word ptr win+2,ax
        push    word ptr win+2
        push    word ptr win
        mov     ax,1200h
        mov     bx,0C00h
        int     15h
        call    eof
        mov     al,' '
        stosb
        push    ds              ; WRITE "m"
        push    offset mmsg
        push    0
        push    1
        push    word ptr win+2
        push    word ptr win
        mov     ax,1200h
        mov     bx,0500h
        int     15h
        call    eof
        call    putnl
        mov     ah,3Eh
        mov     bx,handle
        int     21h
        mov     ax,4C00h
        int     21h

; AT DX,0 of the object at win
at      proc near
        push    0
        push    0               ; the column
        push    0
        push    dx              ; the row
        push    word ptr win+2
        push    word ptr win
        mov     ax,1200h
        mov     bx,1100h
        int     15h
        ret
at      endp

; EOF of win:  its digit
eof     proc near
        push    word ptr win+2
        push    word ptr win
        mov     ax,1200h
        mov     bx,1000h
        int     15h
        pop     ax
        pop     bx
        add     al,'0'
        stosb
        ret
eof     endp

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

utext   db      'EOFPRB file',13,10,'$'
t_win   db      'win ',0
t_mbx   db      'mbx ',0
titlelen equ    5
strm0   db      1Bh,0
        dw      3
        db      0E6h,4,12
strm0len equ    $ - strm0
mmsg    db      'm'
handle  dw      0
win     dd      0
fname   db      80 dup (0)
line    db      80 dup (0)

        end     start
