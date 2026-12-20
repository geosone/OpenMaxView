; SPDX-License-Identifier: GPL-3.0-or-later
; READN / REDRAW (tests/qemu, case readn):  RDNPRB file
;   a new window object (4 rows x 12) with "HelloWorld123" written to it, the
;   cursor at row 0, column 0;  "rd N: LLLL LLLL AAAA AAAA text" for READN of
;   5, 5 and 200 (the four words popped, then the characters at the address
;   as words 3:4 and 1:2 would give them) and "redraw AL=xx" for REDRAW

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
        mov     ah,9            ; the text into the task's own window, cursor back
        mov     dx,offset txt
        int     21h
        mov     ah,3
        xor     bx,bx
        int     10h
        mov     ah,2
        xor     bx,bx
        xor     dx,dx
        int     10h
        mov     cx,5
        call    readn
        mov     cx,5
        call    readn
        mov     cx,200
        call    readn
        mov     si,offset t_rdr
        call    puts
        mov     ax,1200h
        mov     bx,1301h
        int     15h
        call    puthex8
        call    putnl
        mov     ah,3Eh
        mov     bx,handle
        int     21h
        mov     ax,4C00h
        int     21h

; READN of CX characters from win
readn   proc near
        mov     si,offset t_rd
        call    puts
        mov     ax,cx
        call    putdec
        mov     al,':'
        stosb
        mov     al,' '
        stosb
        push    0
        push    cx
        mov     ax,1200h
        mov     bx,1201h
        int     15h
        pop     bp              ; four words popped
        pop     bx
        pop     dx
        pop     si
        mov     ax,bp
        call    puthex
        mov     al,' '
        stosb
        mov     ax,bx
        call    puthex
        mov     al,' '
        stosb
        mov     ax,dx
        call    puthex
        mov     al,' '
        stosb
        mov     ax,si
        call    puthex
        mov     al,' '
        stosb
        push    ds              ; the characters at SI:DX (its dword's high:low)
        mov     ds,si
        mov     si,dx
        mov     cx,16
@@:     lodsb
        call    puthex8
        loop    @B
        pop     ds
        call    putnl
        ret
readn   endp

; AT row DX, column 0 of the object at win
at      proc near
        push    0
        push    0
        push    0
        push    dx
        push    word ptr win+2
        push    word ptr win
        mov     ax,1200h
        mov     bx,1100h
        int     15h
        ret
at      endp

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

utext   db      'RDNPRB file',13,10,'$'
t_rd    db      'rd ',0
t_rdr   db      'redraw AL=',0
txt     db      'HelloWorld123',13,10,'$'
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
