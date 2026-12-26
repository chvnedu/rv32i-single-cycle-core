.text

# Initialize registers
addi x1, x0, 10
addi x2, x0, 20

# Arithmetic
add x3, x1, x2
sub x4, x2, x1

# Bitwise logic
and x5, x3, x1
or  x6, x3, x1
xor x7, x3, x1

# Immediate boundaries and x0 protection
addi x8, x1, -4
addi x0, x0, 123
addi x9, x0, -2048
addi x10, x0, 2047

# Unsupported instruction must preserve x31
addi x31, x0, 77
.word 0xFFFFFFFF

# Bitwise immediates
xori x11, x1, 11
andi x12, x8, 2
ori  x13, x0, 3
xori x14, x1, -1

# Register comparisons
slt  x15, x9, x10
sltu x16, x9, x10

# Register shifts
sll x17, x8, x12
srl x18, x9, x31    # Shift masking
sra x19, x9, x6

# Immediate comparisons
slti  x20, x19, 1
sltiu x21, x19, 2

# Immediate shifts
slli x22, x11, 31
srli x23, x11, 0
srai x24, x22, 4
auipc x25, 0xA11E
lui  x26, 0xDEADC
addi x27, x26, -0x111
auipc x28, 0
lui x0, 0xDEAD
