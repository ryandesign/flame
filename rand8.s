; SPDX-FileCopyrightText: © 2015 David Holz <https://github.com/white-flame>
; SPDX-License-Identifier: CC-BY-NC-SA-4.0

.export rand8

;https://codebase64.net/doku.php?id=base:small_fast_8-bit_prng

RANDSEED    =         $D7

;Possible magic values:
;$1D $2B $2D $4D $5F $63 $65 $69 $71 $87 $8D $A9 $C3 $CF $E7 $F5
RANDMAGIC   =         $1D

;Generate next number in 8-bit pseudorandom sequence in A and RANDSEED.
;
;Before first call, initialize RANDSEED.
.proc rand8
            lda RANDSEED
            beq @doeor          ;if $00, force eor to happen
            asl                 ;shift left
            beq @noeor          ;if $00 is left after the shift, then it was $80
            bcc @noeor          ;if high bit was clear before shift, don't eor
@doeor:     eor #RANDMAGIC      ;exclusive or with magic value
@noeor:     sta RANDSEED
            rts
.endproc
