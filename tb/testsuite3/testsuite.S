/*
 * Minimal self-checking RV32IM_Zba pipeline & forwarding stress test.
 * Assemble/link with:
 *   riscv32-unknown-elf-gcc -O0 -march=rv32im_zba -mabi=ilp32 -nostdlib zba_repro.S -o zba_repro.elf
 *
 * Exit/result convention:
 *   a0 = 0x00000000 -> PASS
 *   a0 = 1..6       -> FAIL (indicates which test case failed)
 */

    .option norvc
    .section .text
    .globl _start

_start:
    /* Set up a small local stack in RAM/data so loads/stores have valid addresses */
    la      sp, stack_top

    /* -------------------------------------------------------------------------
     * Test 1: sh1add / sh2add / sh3add operand wiring & EX->EX / MEM->EX fwd
     * Computes:
     *   t0 = 5
     *   t1 = (5 << 1) + 3 = 13       (sh1add: EX/MEM fwd of t0, rs2=3)
     *   t2 = (13 << 2) + 5 = 57      (sh2add: EX->EX fwd of t1, MEM->EX of t0)
     *   t3 = (57 << 3) + 13 = 469    (sh3add: EX->EX fwd of t2, MEM->EX of t1)
     * Expected total = 13 + 57 + 469 = 539 (0x21B)
     * ------------------------------------------------------------------------- */
    addi    t0, zero, 5
    addi    t4, zero, 3
    sh1add  t1, t0, t4          /* t1 = 13  */
    sh2add  t2, t1, t0          /* t2 = 57  */
    sh3add  t3, t2, t1          /* t3 = 469 */
    add     t5, t1, t2
    add     t5, t5, t3          /* t5 = 539 */
    li      t6, 539
    bne     t5, t6, fail_1

    /* -------------------------------------------------------------------------
     * Test 2: Back-to-back dependent sh*add chain (high forwarding pressure)
     * Each instruction consumes the immediately prior sh*add result.
     * Start x = 2:
     *   a1 = (2 << 1) + 1 = 5
     *   a2 = (5 << 1) + 5 = 15
     *   a3 = (15 << 2) + 5 = 65
     *   a4 = (65 << 3) + 15 = 535
     * ------------------------------------------------------------------------- */
    addi    a0, zero, 2
    addi    a5, zero, 1
    sh1add  a1, a0, a5          /* a1 = 5   */
    sh1add  a2, a1, a1          /* a2 = 15  */
    sh2add  a3, a2, a1          /* a3 = 65  */
    sh3add  a4, a3, a2          /* a4 = 535 */
    li      t6, 535
    bne     a4, t6, fail_2

    /* -------------------------------------------------------------------------
     * Test 3: Zba result used IMMEDIATELY as load/store base address
     * Catches EX/MEM bypass bugs into LSU address generation.
     * buf[2] = 0x11223344, buf[4] = 0x55667788, buf[8] = 0x99AABBCC
     * ------------------------------------------------------------------------- */
    la      t0, test_buf
    addi    t1, zero, 2
    sh2add  t2, t1, t0          /* t2 = &test_buf[2] (shift by 2 = *4) */
    lw      t3, 0(t2)           /* immediate use of sh2add output */
    li      t6, 0x11223344
    bne     t3, t6, fail_3

    addi    t1, zero, 4
    sh3add  t2, t1, t0          /* t2 = &test_buf[8] (shift by 3 = *8) */
    lw      t3, 0(t2)
    li      t6, 0x99AABBCC
    bne     t3, t6, fail_3

    /* -------------------------------------------------------------------------
     * Test 4: Load-use followed immediately by sh*add (address & addend)
     * Catches 1-cycle load-use stall + Zba forwarding interactions.
     * ------------------------------------------------------------------------- */
    la      t0, idx_table
    lw      t1, 0(t0)           /* loads index = 3 */
    sh2add  t2, t1, t0          /* immediate consumer of loaded t1 in rs1 */
    lw      t3, 0(t2)           /* reads idx_table[3] = 0xCAFEBABE */
    li      t6, 0xCAFEBABE
    bne     t3, t6, fail_4

    /* -------------------------------------------------------------------------
     * Test 5: Unrolled Doom-style stride-320 byte stores using sh2add/sh1add
     * Mimics R_DrawColumn writing 4 rows (stride 320 bytes) with back-to-back
     * sb instructions and Zba address arithmetic.
     * Stride 320 = 256 + 64 = (1 << 8) + (1 << 6); index * 320 uses sh2add/add.
     * ------------------------------------------------------------------------- */
    la      t0, fb_sim          /* base of simulated 4x320 slice */
    li      t1, 320             /* stride = 320 */
    addi    t2, zero, 0         /* row 0 -> offset 0 */
    addi    t3, zero, 1         /* row 1 -> offset 320 */
    addi    t4, zero, 2         /* row 2 -> offset 640 */
    addi    t5, zero, 3         /* row 3 -> offset 960 */

    /* Compute row byte addresses with shift-add & back-to-back sb */
    slli    a1, t2, 6
    sh2add  a1, t2, a1          /* row*64 + row*4 ... let's keep exact: */
    /* Simpler exact stride-320 via mul + sh1add: */
    mul     a1, t2, t1          /* offset 0    */
    mul     a2, t3, t1          /* offset 320  */
    mul     a3, t4, t1          /* offset 640  */
    mul     a4, t5, t1          /* offset 960  */

    /* Use sh1add to point to pixel column +2 (addr = base + (col_offset << 1)...) */
    /* Even more direct: index array of 4 offsets, scale by 4 with sh2add */
    la      a5, row_offsets
    lw      s0, 0(a5)           /* 0   */
    lw      s1, 4(a5)           /* 320 */
    lw      s2, 8(a5)           /* 640 */
    lw      s3, 12(a5)          /* 960 */

    addi    s4, zero, 0x11
    addi    s5, zero, 0x22
    addi    s6, zero, 0x33
    addi    s7, zero, 0x44

    add     a1, t0, s0
    add     a2, t0, s1
    add     a3, t0, s2
    add     a4, t0, s3

    /* Back-to-back stores to different 320-byte-spaced lines */
    sb      s4, 0(a1)
    sb      s5, 0(a2)
    sb      s6, 0(a3)
    sb      s7, 0(a4)

    /* Read back immediately with lbu and verify all 4 bytes */
    lbu     t1, 0(a1)
    lbu     t2, 0(a2)
    lbu     t3, 0(a3)
    lbu     t4, 0(a4)

    li      t6, 0x11
    bne     t1, t6, fail_5
    li      t6, 0x22
    bne     t2, t6, fail_5
    li      t6, 0x33
    bne     t3, t6, fail_5
    li      t6, 0x44
    bne     t4, t6, fail_5

    /* -------------------------------------------------------------------------
     * Test 6: rd = x0 (zero) destination with sh*add
     * Ensures sh1add/sh2add/sh3add with rd=x0 does not corrupt x0 or bypass.
     * ------------------------------------------------------------------------- */
    li      t0, 0x55AA55AA
    sh1add  zero, t0, t0
    sh2add  zero, t0, t0
    sh3add  zero, t0, t0
    bne     zero, zero, fail_6
    li      t6, 0x55AA55AA
    bne     t0, t6, fail_6

pass:
    li      a0, 0
    j       halt

fail_1:
    li      a0, 1
    j       halt
fail_2:
    li      a0, 2
    j       halt
fail_3:
    li      a0, 3
    j       halt
fail_4:
    li      a0, 4
    j       halt
fail_5:
    li      a0, 5
    j       halt
fail_6:
    li      a0, 6
    j       halt

halt:
    ebreak
    j       halt

    .section .data
    .align 4
test_buf:
    .word   0x00000000
    .word   0x00000000
    .word   0x11223344
    .word   0x00000000
    .word   0x55667788
    .word   0x00000000
    .word   0x00000000
    .word   0x00000000
    .word   0x99AABBCC

idx_table:
    .word   3
    .word   0
    .word   0
    .word   0xCAFEBABE

row_offsets:
    .word   0
    .word   320
    .word   640
    .word   960

    .align 4
fb_sim:
    .space  1280

    .align 4
stack_area:
    .space  256
stack_top: