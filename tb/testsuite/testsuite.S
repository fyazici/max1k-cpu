# ==============================================================================
# Unified RV32IM Instruction Coverage & Pipeline Hazard Test Suite
#
# Part 1 (Tests 1-12):  Complete RV32I + RV32M Instruction Functional Coverage
# Part 2 (Tests 13-21): Pipeline Hazards (RAW, Load-Use, Control, WAW, WAR)
#
# Registers:
#   gp (x3) - Global Status Flag (0 = All Passed, 1-21 = Failing Test ID)
#   t6      - Captured Error ID on failure for waveform/debugger inspection
# ==============================================================================

.section .text
.globl _start

_start:
    li      gp, 0                  # Initialize global error flag to 0

    # ==========================================================================
    # PART 1: RV32I BASE & RV32M INSTRUCTION COVERAGE
    # ==========================================================================

    # --------------------------------------------------------------------------
    # Test 1: Upper Immediates (LUI, AUIPC) & Zero Register Hardwiring (x0)
    # --------------------------------------------------------------------------
    addi    zero, zero, 42         # Attempt to write to x0 (must remain 0)
    bne     zero, x0, fail_1

    lui     t0, 0x12345            # t0 = 0x12345000
    li      t1, 0x12345000
    bne     t0, t1, fail_1

auipc_ref:
    auipc   t0, 0                  # t0 = PC of auipc_ref
    la      t1, auipc_ref          # t1 = address of auipc_ref
    bne     t0, t1, fail_1

    # --------------------------------------------------------------------------
    # Test 2: Arithmetic Register & Immediate (ADD, ADDI, SUB)
    # --------------------------------------------------------------------------
    li      t0, 10
    addi    t1, t0, 5              # 10 + 5 = 15
    li      t2, 15
    bne     t1, t2, fail_2

    addi    t1, t0, -15            # 10 + (-15) = -5
    li      t2, -5
    bne     t1, t2, fail_2

    add     t3, t0, t2             # 10 + (-5) = 5
    li      t4, 5
    bne     t3, t4, fail_2

    sub     t3, t0, t2             # 10 - (-5) = 15
    li      t4, 15
    bne     t3, t4, fail_2

    # --------------------------------------------------------------------------
    # Test 3: Set Less Than Signed & Unsigned (SLT, SLTI, SLTU, SLTIU)
    # --------------------------------------------------------------------------
    li      t0, -5                 # 0xFFFFFFFB
    li      t1, 5                  # 0x00000005

    slt     t2, t0, t1             # -5 < 5 (signed) -> 1
    li      t3, 1
    bne     t2, t3, fail_3

    slti    t2, t0, 5              # -5 < 5 (signed imm) -> 1
    bne     t2, t3, fail_3

    sltu    t2, t0, t1             # 0xFFFFFFFB < 5 (unsigned) -> 0
    bne     t2, zero, fail_3

    sltiu   t2, t0, 5              # 0xFFFFFFFB < 5 (unsigned imm) -> 0
    bne     t2, zero, fail_3

    # --------------------------------------------------------------------------
    # Test 4: Logical Operations (AND, ANDI, OR, ORI, XOR, XORI)
    # --------------------------------------------------------------------------
    li      t0, 0x0F0F0F0F
    li      t1, 0x33333333

    and     t2, t0, t1             # 0x03030303
    li      t3, 0x03030303
    bne     t2, t3, fail_4

    andi    t2, t0, 0x0FF          # 0x0000000F
    li      t3, 0x0000000F
    bne     t2, t3, fail_4

    or      t2, t0, t1             # 0x3F3F3F3F
    li      t3, 0x3F3F3F3F
    bne     t2, t3, fail_4

    ori     t2, t0, 0x0F0          # 0x0F0F0FFF
    li      t3, 0x0F0F0FFF
    bne     t2, t3, fail_4

    xor     t2, t0, t1             # 0x3C3C3C3C
    li      t3, 0x3C3C3C3C
    bne     t2, t3, fail_4

    xori    t2, t0, -1             # Bitwise NOT -> 0xF0F0F0F0
    li      t3, 0xF0F0F0F0
    bne     t2, t3, fail_4

    # --------------------------------------------------------------------------
    # Test 5: Shift Operations (SLL, SLLI, SRL, SRLI, SRA, SRAI)
    # --------------------------------------------------------------------------
    li      t0, 0x0000000F
    li      t1, 4

    slli    t2, t0, 4              # 0x000000F0
    li      t3, 0x000000F0
    bne     t2, t3, fail_5

    sll     t2, t0, t1             # 0x000000F0
    bne     t2, t3, fail_5

    srli    t2, t2, 4              # 0x0000000F
    bne     t2, t0, fail_5

    li      t2, 0x80000000
    srl     t3, t2, t1             # Logical right shift -> 0x08000000
    li      t4, 0x08000000
    bne     t3, t4, fail_5

    srai    t3, t2, 4              # Arithmetic right shift -> 0xF8000000
    li      t4, 0xF8000000
    bne     t3, t4, fail_5

    sra     t3, t2, t1             # Arithmetic right shift -> 0xF8000000
    bne     t3, t4, fail_5

    # --------------------------------------------------------------------------
    # Test 6: Memory Stores & Loads (SW, SH, SB, LW, LH, LHU, LB, LBU)
    # --------------------------------------------------------------------------
    la      t0, scratch_mem
    li      t1, 0x89ABCDEF
    sw      t1, 0(t0)

    lw      t2, 0(t0)              # Word load: 0x89ABCDEF
    bne     t1, t2, fail_6

    # Little-endian byte/halfword checks on 0x89ABCDEF
    lb      t2, 0(t0)              # Signed byte 0 (0xEF -> 0xFFFFFFEF)
    li      t3, 0xFFFFFFEF
    bne     t2, t3, fail_6

    lbu     t2, 0(t0)              # Unsigned byte 0 (0xEF -> 0x000000EF)
    li      t3, 0x000000EF
    bne     t2, t3, fail_6

    lh      t2, 2(t0)              # Signed upper halfword (0x89AB -> 0xFFFF89AB)
    li      t3, 0xFFFF89AB
    bne     t2, t3, fail_6

    lhu     t2, 2(t0)              # Unsigned upper halfword (0x89AB -> 0x000089AB)
    li      t3, 0x000089AB
    bne     t2, t3, fail_6

    li      t1, 0x1234
    sh      t1, 4(t0)
    lhu     t2, 4(t0)
    bne     t1, t2, fail_6

    li      t1, 0x7E
    sb      t1, 6(t0)
    lbu     t2, 6(t0)
    bne     t1, t2, fail_6

    # --------------------------------------------------------------------------
    # Test 7: Conditional Branches (BEQ, BNE, BLT, BGE, BLTU, BGEU)
    # --------------------------------------------------------------------------
    li      t0, -10                # 0xFFFFFFF6
    li      t1, 10                 # 0x0000000A

    beq     t0, t1, fail_7         # Must NOT branch
    bne     t0, t1, b_step1
    j       fail_7
b_step1:
    blt     t0, t1, b_step2        # -10 < 10 (signed) -> Taken
    j       fail_7
b_step2:
    bge     t1, t0, b_step3        # 10 >= -10 (signed) -> Taken
    j       fail_7
b_step3:
    bltu    t1, t0, b_step4        # 10 < 0xFFFFFFF6 (unsigned) -> Taken
    j       fail_7
b_step4:
    bgeu    t0, t1, b_step5        # 0xFFFFFFF6 >= 10 (unsigned) -> Taken
    j       fail_7
b_step5:

    # --------------------------------------------------------------------------
    # Test 8: Unconditional Jumps (JAL, JALR)
    # --------------------------------------------------------------------------
    jal     t0, jal_target         # Jump and save return address in t0
jal_ret:
    j       fail_8                 # Should be skipped

jal_target:
    la      t1, jal_ret
    bne     t0, t1, fail_8         # Verify link register matches return PC

    la      t2, jalr_target
    jalr    t0, t2, 0
jalr_ret:
    j       fail_8

jalr_target:
    la      t1, jalr_ret
    bne     t0, t1, fail_8

    # --------------------------------------------------------------------------
    # Test 9: RV32M Multiplication (MUL, MULH, MULHSU, MULHU)
    # --------------------------------------------------------------------------
    li      t0, 6
    li      t1, 7
    mul     t2, t0, t1             # Lower 32 bits: 42
    li      t3, 42
    bne     t2, t3, fail_9

    # 0x80000000 (-2^31) * 2 = 0xFFFFFFFF_00000000 (signed)
    li      t0, 0x80000000
    li      t1, 2
    mulh    t2, t0, t1             # Signed * Signed upper 32 bits = -1 (0xFFFFFFFF)
    li      t3, -1
    bne     t2, t3, fail_9

    # 0x80000000 (unsigned 2^31) * 2 = 0x00000001_00000000 (unsigned)
    mulhu   t2, t0, t1             # Unsigned * Unsigned upper 32 bits = 1
    li      t3, 1
    bne     t2, t3, fail_9

    # 0x80000000 (signed -2^31) * 2 (unsigned) = 0xFFFFFFFF_00000000
    mulhsu  t2, t0, t1             # Signed * Unsigned upper 32 bits = -1
    li      t3, -1
    bne     t2, t3, fail_9

    # --------------------------------------------------------------------------
    # Test 10: RV32M Division & Remainder (DIV, DIVU, REM, REMU)
    # --------------------------------------------------------------------------
    li      t0, -50
    li      t1, 8
    div     t2, t0, t1             # -50 / 8 = -6
    li      t3, -6
    bne     t2, t3, fail_10

    rem     t2, t0, t1             # -50 % 8 = -2
    li      t3, -2
    bne     t2, t3, fail_10

    li      t0, 50
    divu    t2, t0, t1             # 50 / 8 = 6 (unsigned)
    li      t3, 6
    bne     t2, t3, fail_10

    remu    t2, t0, t1             # 50 % 8 = 2 (unsigned)
    li      t3, 2
    bne     t2, t3, fail_10

    # --------------------------------------------------------------------------
    # Test 11: RV32M Division Edge Cases (Divide by Zero & Signed Overflow)
    # --------------------------------------------------------------------------
    li      t0, 42
    div     t1, t0, zero           # RISC-V spec: x / 0 = -1 (0xFFFFFFFF)
    li      t2, -1
    bne     t1, t2, fail_11

    divu    t1, t0, zero           # RISC-V spec: x / 0 (unsigned) = 0xFFFFFFFF
    bne     t1, t2, fail_11

    rem     t1, t0, zero           # RISC-V spec: x % 0 = x (42)
    bne     t1, t0, fail_11

    remu    t1, t0, zero           # RISC-V spec: x % 0 (unsigned) = x (42)
    bne     t1, t0, fail_11

    li      t0, 0x80000000         # INT32_MIN (-2147483648)
    li      t1, -1
    div     t2, t0, t1             # RISC-V spec: INT32_MIN / -1 = INT32_MIN
    bne     t2, t0, fail_11

    rem     t2, t0, t1             # RISC-V spec: INT32_MIN % -1 = 0
    bne     t2, zero, fail_11

    # --------------------------------------------------------------------------
    # Test 12: Memory Ordering (FENCE)
    # --------------------------------------------------------------------------
    fence   iorw, iorw             # Ensure FENCE decodes and retires without trap

    # ==========================================================================
    # PART 2: PIPELINE HAZARD & DEPENDENCY VERIFICATION
    # ==========================================================================

    # --------------------------------------------------------------------------
    # Test 13: EX-to-EX & MEM-to-EX RAW Forwarding Chain
    # --------------------------------------------------------------------------
    li      t0, 10                 # t0 = 10
    addi    t1, t0, 5              # t1 = 15 (EX-to-EX forward from li)
    add     t2, t1, t0             # t2 = 25 (EX-to-EX on t1, MEM-to-EX on t0)
    li      t3, 25
    bne     t2, t3, fail_13

    # --------------------------------------------------------------------------
    # Test 14: Load-Use Data Hazard & Pipeline Stall
    # --------------------------------------------------------------------------
    la      t0, scratch_mem
    li      t1, 0x12345678
    sw      t1, 0(t0)

    lw      t2, 0(t0)              # Load into t2
    addi    t3, t2, 1              # Immediate RAW consumer (requires 1-cycle stall)
    li      t4, 0x12345679
    bne     t3, t4, fail_14

    # --------------------------------------------------------------------------
    # Test 15: Control Hazard - Speculative Instruction Squash on Taken Branch
    # --------------------------------------------------------------------------
    li      t0, 5
    li      t1, 5
    beq     t0, t1, squash_ok      # Taken branch

    # --- Branch Shadow (Must be squashed before commit) ---
    li      gp, 99                 # Corrupts gp if pipeline fails to flush

squash_ok:
    li      t2, 99
    beq     gp, t2, fail_15

    # --------------------------------------------------------------------------
    # Test 16: Control Hazard - JALR Register Dependency
    # --------------------------------------------------------------------------
    la      t0, haz_jalr_target
    addi    t0, t0, 0              # RAW dependency feeding jump target register
    jalr    t1, t0, 0
    j       fail_16

haz_jalr_target:

    # --------------------------------------------------------------------------
    # Test 17: Multi-Cycle Division RAW Interlock
    # --------------------------------------------------------------------------
    li      t0, 100
    li      t1, 7
    div     t2, t0, t1             # 100 / 7 = 14 (Multi-cycle)
    mul     t3, t2, t1             # Dependent instruction must stall until DIV finishes
    li      t4, 98
    bne     t3, t4, fail_17

    # --------------------------------------------------------------------------
    # Test 18: WAW (Write-After-Write) - Multi-Cycle DIV vs Single-Cycle ADDI
    # --------------------------------------------------------------------------
    li      t0, 100
    li      t1, 5
    div     t2, t0, t1             # Slow write to t2 (20)
    addi    t2, zero, 42           # Fast write to t2 (42) - must be final value
    li      t3, 42
    bne     t2, t3, fail_18

    # --------------------------------------------------------------------------
    # Test 19: WAW (Write-After-Write) - Memory Load vs Single-Cycle LI
    # --------------------------------------------------------------------------
    la      t0, scratch_mem
    li      t1, 0xDEADDEAD
    sw      t1, 0(t0)

    lw      t2, 0(t0)              # Slow memory write to t2
    li      t2, 0xBEEFBEEF         # Fast ALU write to t2 - must be final value
    li      t3, 0xBEEFBEEF
    bne     t2, t3, fail_19

    # --------------------------------------------------------------------------
    # Test 20: WAR (Write-After-Read) - Operand Read Anti-Dependency
    # --------------------------------------------------------------------------
    li      t0, 100
    li      t1, 4
    div     t2, t0, t1             # Must read OLD t0 (100) -> 25
    addi    t0, zero, 999          # Fast overwrite of t0 (999)
    li      t3, 25
    bne     t2, t3, fail_20
    li      t4, 999
    bne     t0, t4, fail_20

    # --------------------------------------------------------------------------
    # Test 21: WAR (Write-After-Read) - Base Address Anti-Dependency
    # --------------------------------------------------------------------------
    la      t0, scratch_mem
    li      t1, 0x55AA55AA
    sw      t1, 0(t0)

    lw      t2, 0(t0)              # Must compute address using OLD t0 (scratch_mem)
    li      t0, 0x00000000         # Overwrite base pointer t0 immediately
    li      t3, 0x55AA55AA
    bne     t2, t3, fail_21

    # ==========================================================================
    # SUCCESS STATE
    # ==========================================================================
passed:
    li      gp, 0                  # 0 indicates all 21 test blocks passed
    j       success_loop

success_loop:
    j       _start
    // j       success_loop

# ==============================================================================
# FAILURE HANDLERS (Writes failing Test ID into gp & t6)
# ==============================================================================
fail_1:  li gp, 1;  j fail_halt
fail_2:  li gp, 2;  j fail_halt
fail_3:  li gp, 3;  j fail_halt
fail_4:  li gp, 4;  j fail_halt
fail_5:  li gp, 5;  j fail_halt
fail_6:  li gp, 6;  j fail_halt
fail_7:  li gp, 7;  j fail_halt
fail_8:  li gp, 8;  j fail_halt
fail_9:  li gp, 9;  j fail_halt
fail_10: li gp, 10; j fail_halt
fail_11: li gp, 11; j fail_halt
fail_12: li gp, 12; j fail_halt
fail_13: li gp, 13; j fail_halt
fail_14: li gp, 14; j fail_halt
fail_15: li gp, 15; j fail_halt
fail_16: li gp, 16; j fail_halt
fail_17: li gp, 17; j fail_halt
fail_18: li gp, 18; j fail_halt
fail_19: li gp, 19; j fail_halt
fail_20: li gp, 20; j fail_halt
fail_21: li gp, 21; j fail_halt

fail_halt:
    mv      t6, gp                 # Mirror failing test ID into t6
    j       fail_halt

# ==============================================================================
# DATA SECTION
# ==============================================================================
.section .data
.align 4
scratch_mem:
    .space 64
