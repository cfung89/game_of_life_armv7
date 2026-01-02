.global _start
.equ VGA_PIXEL_BUFFER, 0xC8000000
.equ VGA_CHAR_BUFFER, 0xC9000000
.equ MAX_PIXEL_X, 319
.equ MAX_PIXEL_Y, 239
.equ MAX_CHAR_X, 79
.equ MAX_CHAR_Y, 59
.equ PS2_BUFFER, 0xFF200100

_start:
    bl input_loop
end:
    b end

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

read_PS2_data_ASM:
    PUSH { LR }
    LDR A2, =PS2_BUFFER
    LDR A2, [A2]
    LSR A3, A2, #15
    AND A3, A3, #0x1
    CMP A3, #1
    MOVNE A1, #0
    BNE read_PS2_data_end
    STRB A2, [A1]
    MOV A1, #1

read_PS2_data_end:
    POP { LR }
    BX LR

write_hex_digit:
    push    {r4, lr}
    cmp     r2, #9
    addhi   r2, r2, #55
    addls   r2, r2, #48
    and     r2, r2, #255
    bl      VGA_write_char_ASM
    pop     {r4, pc}
write_byte:
    push    {r4, r5, r6, lr}
    mov     r5, r0
    mov     r6, r1
    mov     r4, r2
    lsr     r2, r2, #4
    bl      write_hex_digit
    and     r2, r4, #15
    mov     r1, r6
    add     r0, r5, #1
    bl      write_hex_digit
    pop     {r4, r5, r6, pc}
input_loop:
    push    {r4, r5, lr}
    sub     sp, sp, #12
    bl      VGA_clear_pixelbuff_ASM
    bl      VGA_clear_charbuff_ASM
    mov     r4, #0
    mov     r5, r4
    b       .input_loop_L9
.input_loop_L13:
    ldrb    r2, [sp, #7]
    mov     r1, r4
    mov     r0, r5
    bl      write_byte
    add     r5, r5, #3
    cmp     r5, #79
    addgt   r4, r4, #1
    movgt   r5, #0
.input_loop_L8:
    cmp     r4, #59
    bgt     .input_loop_L12
.input_loop_L9:
    add     r0, sp, #7
    bl      read_PS2_data_ASM
    cmp     r0, #0
    beq     .input_loop_L8
    b       .input_loop_L13
.input_loop_L12:
    add     sp, sp, #12
    pop     {r4, r5, pc}
