; SPDX-License-Identifier: GPL-3.0-or-later
; DISPEROR probe (tests/qemu, case diserr):  ERRPRB file
; the pop-up error window (INT 15h AX=101Fh) with a text, the status (27: ESC,
; 1, 2:  the mouse button), and whether the screen behind it is back
; ("status 27 restored 1"; "nowin" if there was no window).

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
        je      fail
        mov     di,offset fname
@@:     stosb
        lodsb
        cmp     al,13
        jne     @B
        mov     byte ptr [di],0
        push    0B800h
        pop     es
        xor     di,di
        call    sum
        mov     before,ax
        push    cs
        pop     es
        mov     di,offset msg
        mov     bx,msglen
        or      bx,8000h
        mov     cx,0
        mov     ax,101Fh
        int     15h
        mov     status,bx
        push    0B800h
        pop     es
        xor     di,di
        call    sum
        mov     after,ax
        mov     ah,3Ch
        xor     cx,cx
        mov     dx,offset fname
        int     21h
        jc      fail
        mov     bx,ax
        mov     dx,offset outm
        mov     cx,outlen
        cmp     status,27
        je      @F
        mov     dx,offset outm1
@@:     mov     ah,40h
        int     21h
        mov     dx,offset rest1
        mov     ax,before
        cmp     ax,after
        je      @F
        mov     dx,offset rest0
@@:     mov     cx,resl
        mov     ah,40h
        int     21h
        mov     ah,3Eh
        int     21h
        mov     ax,4C00h
        int     21h
fail:   mov     ax,4C01h
        int     21h

; AX = a sum of the 2000 cells at ES:DI
sum     proc near
        xor     ax,ax
        mov     cx,2000
@@:     add     ax,es:[di]
        rol     ax,3
        add     di,2
        loop    @B
        ret
sum     endp

msg     db      'Boing: the error text of the probe, long enough for a few words',13
        db      'and a second line'
msglen  equ     $ - msg
outm    db      'status 27'
outlen  equ     $ - outm
outm1   db      'status 01'
rest1   db      ' restored 1',13,10
resl    equ     $ - rest1
rest0   db      ' restored 0',13,10
before  dw      ?
after   dw      ?
status  dw      ?
fname   db      80 dup (?)

        end     start
