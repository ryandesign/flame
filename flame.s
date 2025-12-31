; SPDX-FileCopyrightText: © 2025 Ryan Carsten Schmidt <https://github.com/ryandesign>
; SPDX-License-Identifier: MIT

.import rand8

BASL        =         $28       ;text row base address low byte
BASH        =         $29       ;text row base address high byte
A1L         =         $3C       ;general purpose A1 register low byte
A1H         =         $3D       ;general purpose A1 register high byte
A2L         =         $3E       ;general purpose A2 register low byte
A2H         =         $3F       ;general purpose A2 register high byte
A3L         =         $40       ;general purpose A3 register low byte
A3H         =         $41       ;general purpose A3 register high byte
A4L         =         $42       ;general purpose A4 register low byte
A4H         =         $43       ;general purpose A4 register high byte
LINE1       =        $400       ;first line of text/lo-res page 1
PAGE2       =        $800       ;first line of text/lo-res page 2
KBD         =       $C000       ;keyboard value
KBDSTRB     =       $C010       ;keyboard strobe
TXTCLR      =       $C050       ;graphics
TXTSET      =       $C051       ;text
MIXCLR      =       $C052       ;no split
MIXSET      =       $C053       ;split
LOWSCR      =       $C054       ;page 1
HISCR       =       $C055       ;page 2
LORES       =       $C056       ;lo-res
HIRES       =       $C057       ;hi-res
AN0OFF      =       $C058       ;annunciator 0 off
AN0ON       =       $C059       ;annunciator 0 on
AN1OFF      =       $C05A       ;annunciator 1 off
AN1ON       =       $C05B       ;annunciator 1 on
AN2OFF      =       $C05C       ;annunciator 2 off
AN2ON       =       $C05D       ;annunciator 2 on
AN3OFF      =       $C05E       ;annunciator 3 off
AN3ON       =       $C05F       ;annunciator 3 on
INIT        =       $FB2F       ;set text mode, page 1, lores, standard text window
BASCALC     =       $FBC1       ;store address of row A in BASL/BASH
HOME        =       $FC58       ;clear text screen 1 and move cursor to top left
SETNORM     =       $FE84       ;set normal text
SETKBD      =       $FE89       ;set KSW to KEYIN
SETVID      =       $FE93       ;set CSW to COUT1
RESET       =       $FFFC       ;reset vector

ROWS        =          24
COLS        =          40

RANDINDEX   =         $FF
BASLTABLE   =         $77
;TODO: could have BASL2TABLE for page 2 addresses
BASHTABLE   = BASLTABLE+ROWS+1
;WORLDLTABLE =         $02
;WORLDHTABLE =        $100-ROWS-1
RANDTABLE   =        $C00
WORLD       =       $2000       ;reuse hi-res page 1 for world data
WORLDEND    = WORLD+$40*ROWS

.rodata

colortable: .byte $00
            .byte $00
            .byte $00
            .byte $00
            .byte $00
            .byte $00
            .byte $00
            .byte $00
            .byte $00
            .byte $00
            .byte $00
            .byte $00
            .byte $00
            .byte $00
            .byte $00
            .byte $00
            .byte $00
            .byte $80
            .byte $88
            .byte $88
            .byte $88
            .byte $88
            .byte $88
            .byte $88
            .byte $88
            .byte $88
            .byte $98
            .byte $99
            .byte $99
            .byte $99
            .byte $99
            .byte $99
            .byte $99
            .byte $99
            .byte $99
            .byte $D9
            .byte $DD
            .byte $DD
            .byte $DD
            .byte $DD
            .byte $DD
            .byte $DD
            .byte $DD
            .byte $DD
            .byte $FD
            .byte $FF
            .byte $FF
NUMCOLORS   = * - colortable

.code

.proc main
                                ;initialization copied from ROM RESET routine:
            jsr SETNORM         ;use normal (not inverse) text
            jsr INIT            ;text mode, page 1, lores, standard text window
            jsr SETVID          ;use standard character output routine
            jsr SETKBD          ;use standard keyboard input routine
            ;jsr HOME            ;clear screen and move cursor to top left
            lda AN0OFF          ;annunciators to standard
            lda AN1OFF
            lda AN2ON
            lda AN3ON

            ;clear and switch to hi-res page 1
            ;this lets us go directly to black with no flash of garbage
            jsr clearhires1     ;clear hi-res page 1
            sta HIRES           ;use hi-res graphics
            sta MIXCLR          ;no split-screen
            sta TXTCLR          ;enable graphics mode

            ;clear and switch to lo-res page 1
            jsr clearlores1     ;clear lo-res page 1
            sta LORES           ;use lo-res graphics

            ;init address tables
            ;rows are in reverse order, bottom to top
;            lda #<WORLD         ;load world low byte into A
;            sta A1L
;            lda #>WORLD         ;load world high byte into A
;            sta A1H
            ldy #0
            ldx #ROWS
@inittables:txa
            jsr BASCALC         ;calculate base address of lo-res screen row
            lda BASH            ;store high byte of address
            sta BASHTABLE,y     ; in table
            lda BASL            ;store low byte of address
            sta BASLTABLE,y     ; in table
;            lda A1H
;            sta WORLDHTABLE,y
;            lda A1L
;            sta WORLDLTABLE,y
;            clc
;            adc #$40
;            sta A1L
;            bcc @nocarry
;            inc A1H
@nocarry:   iny
            dex
            bpl @inittables     ;loop for next row

            ;init random table
            ldx #0
@initrand:  jsr rand8           ;generate random number in A
            and #$3             ;reduce to range 0-3
            sta RANDTABLE,x     ;store it in the random table
            dex
            bne @initrand

            ;init world
            ;has already been cleared to zeroes by clearhires1
            ldx #COLS-1
            lda #NUMCOLORS-1    ;load last color into A
@initworld: sta WORLD,x         ;fill the last row in the world
            dex
            bpl @initworld

@nextframe: jsr drawframe       ;update the world and draw a frame
            bit KBD             ;check if key was pressed
            bpl @nextframe      ;if no, loop for next frame

            bit KBDSTRB         ;indicate keypress was handled
            sta TXTSET          ;text mode
            jsr HOME            ;clear the screen
            jmp (RESET)         ;exit by resetting to BASIC or monitor
.endproc

;clear lo-res page 1 to black
.proc clearlores1
            lda #119            ;load last offset into A
            ldx #$4             ;load lo-res page 1 start high byte into X
            ldy #$7             ;load lo-res page 1 end high byte into Y
            bne clearscreen     ;always
.endproc

;clear hi-res page 1 to black
;even clear the screen holes because we use this area for data.
.proc clearhires1
            lda #127            ;load last offset into A
            ldx #$20            ;load hi-res page 1 start high byte into X
            ldy #$3F            ;load hi-res page 1 end high byte into Y
            ;fall through to clearscreen
.endproc

;clear any screen to black
;
;input: A = last offset to clear; X = high byte start; Y = high byte end
.proc clearscreen
            stx @cpy+1          ;modify the cpy instruction below
            sta @ldx+1          ;modify the ldx instruction below
            lda #$0             ;load 0 (black) into A
@outerloop: sty @sta1+2         ;modify the sta instructions below
            sty @sta2+2
@ldx:       ldx #119            ;load last offset into X (value modified above!)
@innerloop:
@sta1:      sta $780,x          ;store byte in screen (address modified above!)
@sta2:      sta $700,x          ;store byte in screen (address modified above!)
            dex                 ;decrement X
            bpl @innerloop      ;if not done, loop
            dey                 ;decrement Y
@cpy:       cpy #$4             ;check if done (value modified above!)
            bcs @outerloop      ;if not done, loop
            rts                 ;return
.endproc

;;draw a frame of the animation, by column
;.proc drawframebycolumns
;            ldy #COLS-1
;@drawcol:   ldx #ROWS-1
;@drawrow:   lda BASLTABLE,x
;            sta A1L
;            lda BASHTABLE,x
;            sta A1H
;            lda A2L             ;load some dummy value
;            sta (A1L),y
;            dex
;            bpl @drawrow        ;repeat for next row of this column
;            dey
;            bpl @drawcol        ;repeat for next column
;            inc A2L             ;modify the dummy value
;            rts                 ;return
;.endproc

;draw a frame of the animation using self-modifying code
;.proc drawframesmc
;            sec                 ;set carry for sbc later?
;            ldy #ROWS-1
;@drawrow:   ldx #COLS-1
;            lda WORLDLTABLE,y
;            sta @ldaworld+1     ;update world row address in lda below
;            lda WORLDHTABLE,y
;            sta @ldaworld+2     ;update world row address in lda below
;            lda WORLDLTABLE+1,y
;            sta @staworld+1     ;update world row address in lda below
;            lda WORLDHTABLE+1,y
;            sta @staworld+2     ;update world row address in lda below
;            lda BASLTABLE,y
;            sta @stascreen+1    ;update screen row address in sta below
;            lda BASHTABLE,y
;            sta @stascreen+2    ;update screen row address in sta below
;            tya
;            pha
;@drawcol:
;@ldaworld:  lda $FFFF,x         ;load from world (address modified above!)
;            sbc #1
;@staworld:  sta $FFFF,x         ;store to world (address modified above!)
;@stascreen: sta $FFFF,x         ;store to screen (address modified above!)
;            dex
;            bpl @drawcol        ;repeat for next column of this row
;            pla
;            tay
;            dey
;            bpl @drawrow        ;repeat for next row
;            rts                 ;return
;.endproc

;draw a frame of the animation
.proc drawframe
            lda #<WORLDEND      ;load address
            sta A2L             ; of end of world
            lda #>WORLDEND      ; into A2
            sta A2H
            ldx #ROWS-1         ;initialize row counter
@drawrow:   lda A2L             ;copy A2L
            sta A1L             ; to A1L
            sec                 ;set carry so we can subtract
            sbc #$40            ;subtract to get to previous row
            sta A2L             ;store in A2L
            lda A2H             ;copy A2H
            sta A1H             ; to A1H
            bcs @nowrap         ;check if above subtraction caused carry
            sbc #0              ;because carry is clear, this will subtract 1
@nowrap:    sta A2H             ;store in A2H
            lda BASLTABLE,x     ;load address
            sta A3L             ; of screen row
            lda BASHTABLE,x     ; into A3
            sta A3H
            ldy #COLS-1         ;initialize column counter
            stx A4H             ;save row counter in A4H
@drawcol:   ;jsr rand8           ;generate random number in A
            ;and #$3             ;reduce to range 0-3
            ;sta A4L             ;stash it in A4L
            ldx RANDINDEX       ;load last random table index
            lda (A2L),y         ;load value from next world row
            sec                 ;set carry so we can subtract
            sbc RANDTABLE,x     ;subtract random number from world value
            sta (A1L),y         ;store in current world row
            inx                 ;increment random table index
            stx RANDINDEX       ;store new random table index
            tax                 ;copy world value to Y to use as index
            lda colortable,x    ;load color table value for this world value
            sta (A3L),y         ;store to screen
            dey                 ;decrement column counter
            bpl @drawcol        ;repeat for next column of this row
            ldx A4H             ;recall row counter from A4H
            dex                 ;decrement row counter
            bpl @drawrow        ;repeat for next row
            inc RANDINDEX       ;increment random table index
            rts                 ;return
.endproc
