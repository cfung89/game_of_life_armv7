.global _start
.equ VGA_PIXEL_BUFFER, 0xC8000000
.equ VGA_CHAR_BUFFER, 0xC9000000
.equ MAX_PIXEL_X, 319
.equ MAX_PIXEL_Y, 239
.equ MAX_CHAR_X, 79
.equ MAX_CHAR_Y, 59

_start:
    bl      draw_test_screen
end:
    b       end

VGA_draw_point_ASM:
    PUSH { V1, LR }

    // Verify input
    CMP A1, #0
    BLT VGA_draw_point_end
    LDR V1, =MAX_PIXEL_X
    CMP A1, V1
    BGT VGA_draw_point_end
    CMP A2, #0
    BLT VGA_draw_point_end
    LDR V1, =MAX_PIXEL_Y
    CMP A2, V1
    BGT VGA_draw_point_end

    LSL A1, A1, #1
    LSL A2, A2, #10
    LDR V1, =VGA_PIXEL_BUFFER
    ADD A1, A1, A2
    STRH A3, [V1, A1]

VGA_draw_point_end:
    POP { V1, LR }
    BX LR

VGA_clear_pixelbuff_ASM:
    PUSH { V1-V4, LR }
    MOV V1, #0
    MOV V2, #0
    LDR V3, =MAX_PIXEL_X
    LDR V4, =MAX_PIXEL_Y

VGA_clear_pixelbuff_loop:
    MOV A1, V1
    MOV A2, V2
    MOV A3, #0
    BL VGA_draw_point_ASM
    CMP V1, V3
    BGE VGA_clear_pixelbuff_row_end
    ADD V1, #1
    B VGA_clear_pixelbuff_loop

VGA_clear_pixelbuff_row_end:
    CMP V2, V4
    BGE VGA_clear_pixelbuff_end
    MOV V1, #0
    ADD V2, #1
    B VGA_clear_pixelbuff_loop

VGA_clear_pixelbuff_end:
    POP { V1-V4, LR }
    BX LR

VGA_write_char_ASM:
    PUSH { V1, LR }

    // Verify input
    CMP A1, #0
    BLT VGA_draw_point_end
    LDR V1, =MAX_CHAR_X
    CMP A1, V1
    BGT VGA_draw_point_end
    CMP A2, #0
    BLT VGA_draw_point_end
    LDR V1, =MAX_CHAR_Y
    CMP A2, V1
    BGT VGA_draw_point_end

    LSL A2, A2, #7
    LDR V1, =VGA_CHAR_BUFFER
    ADD A1, A1, A2
    STRB A3, [V1, A1]

VGA_write_char_end:
    POP { V1, LR }
    BX LR

VGA_clear_charbuff_ASM:
    PUSH { V1-V4, LR }
    MOV V1, #0
    MOV V2, #0
    LDR V3, =MAX_CHAR_X
    LDR V4, =MAX_CHAR_Y

VGA_clear_charbuff_loop:
    MOV A1, V1
    MOV A2, V2
    MOV A3, #0
    BL VGA_write_char_ASM
    CMP V1, V3
    BGE VGA_clear_charbuff_row_end
    ADD V1, #1
    B VGA_clear_charbuff_loop

VGA_clear_charbuff_row_end:
    CMP V2, V4
    BGE VGA_clear_charbuff_end
    MOV V1, #0
    ADD V2, #1
    B VGA_clear_charbuff_loop

VGA_clear_charbuff_end:
    POP { V1-V4, LR }
    BX LR

draw_test_screen:
    push    {r4, r5, r6, r7, r8, r9, r10, lr}
    bl      VGA_clear_pixelbuff_ASM
    bl      VGA_clear_charbuff_ASM
    mov     r6, #0
    ldr     r10, .draw_test_screen_L8
    ldr     r9, .draw_test_screen_L8+4
    ldr     r8, .draw_test_screen_L8+8
    b       .draw_test_screen_L2
.draw_test_screen_L7:
    add     r6, r6, #1
    cmp     r6, #320
    beq     .draw_test_screen_L4
.draw_test_screen_L2:
    smull   r3, r7, r10, r6
    asr     r3, r6, #31
    rsb     r7, r3, r7, asr #2
    lsl     r7, r7, #5
    lsl     r5, r6, #5
    mov     r4, #0
.draw_test_screen_L3:
    smull   r3, r2, r9, r5
    add     r3, r2, r5
    asr     r2, r5, #31
    rsb     r2, r2, r3, asr #9
    orr     r2, r7, r2, lsl #11
    lsl     r3, r4, #5
    smull   r0, r1, r8, r3
    add     r1, r1, r3
    asr     r3, r3, #31
    rsb     r3, r3, r1, asr #7
    orr     r2, r2, r3
    mov     r1, r4
    mov     r0, r6
    bl      VGA_draw_point_ASM
    add     r4, r4, #1
    add     r5, r5, #32
    cmp     r4, #240
    bne     .draw_test_screen_L3
    b       .draw_test_screen_L7
.draw_test_screen_L4:
    mov     r2, #72
    mov     r1, #5
    mov     r0, #20
    bl      VGA_write_char_ASM
    mov     r2, #101
    mov     r1, #5
    mov     r0, #21
    bl      VGA_write_char_ASM
    mov     r2, #108
    mov     r1, #5
    mov     r0, #22
    bl      VGA_write_char_ASM
    mov     r2, #108
    mov     r1, #5
    mov     r0, #23
    bl      VGA_write_char_ASM
    mov     r2, #111
    mov     r1, #5
    mov     r0, #24
    bl      VGA_write_char_ASM
    mov     r2, #32
    mov     r1, #5
    mov     r0, #25
    bl      VGA_write_char_ASM
    mov     r2, #87
    mov     r1, #5
    mov     r0, #26
    bl      VGA_write_char_ASM
    mov     r2, #111
    mov     r1, #5
    mov     r0, #27
    bl      VGA_write_char_ASM
    mov     r2, #114
    mov     r1, #5
    mov     r0, #28
    bl      VGA_write_char_ASM
    mov     r2, #108
    mov     r1, #5
    mov     r0, #29
    bl      VGA_write_char_ASM
    mov     r2, #100
    mov     r1, #5
    mov     r0, #30
    bl      VGA_write_char_ASM
    mov     r2, #33
    mov     r1, #5
    mov     r0, #31
    bl      VGA_write_char_ASM
    pop     {r4, r5, r6, r7, r8, r9, r10, pc}
.draw_test_screen_L8:
    .word   1717986919
    .word   -368140053
    .word   -2004318071
