# RV32I Single-Cycle Processor

**C reference model → Verilog RTL → functional verification → synthesis → FPGA**

An educational processor-design project building a 32-bit RISC-V processor from a C architectural reference model to a synthesizable, single-cycle RTL datapath. The goals are to verify architectural behavior, explore synthesis and timing, and eventually demonstrate the design on a Digilent Basys3 FPGA.

> **Status — November 26, 2026:** The C model executes six arithmetic/logic instructions with six directed regression tests. The Verilog program counter and ALU are implemented and have been simulated independently. **Checkpoint 10 (Register File) is complete and committed:** its 32 × 32-bit RTL register file and self-checking testbench are in the repository. **Checkpoint 11 (Instruction Decoder and Immediate Generator) has been written locally:** R-type and I-type arithmetic field extraction, a 12-bit I-type immediate, 32-bit sign extension, and a directed testbench. The Checkpoint 11 RTL/testbench files are **not yet on the repository's default branch**, and a passing simulation has not been independently confirmed. The integrated CPU, synthesis, and FPGA demonstration remain incomplete. **Full RV32I compliance is not claimed.**

## Implementation status

| Component | C reference model | Verilog RTL |
| --- | --- | --- |
| Program counter | Sequential PC + 4 | Implemented; synchronous reset; standalone simulation |
| Register file | 32 × 32-bit registers; x0 protected | Implemented and committed (Checkpoint 10); dual combinational reads, clocked write, x0 protection, synchronous reset; directed self-checking testbench |
| Instruction decode | OP/OP-IMM field extraction | Checkpoint 11 written locally: opcode, rd, funct3, rs1, rs2, funct7; pending push and simulation confirmation |
| ALU | ADD, SUB, AND, OR, XOR | Implemented; directed self-checking testbench |
| Immediate handling | 12-bit sign extension | Checkpoint 11 written locally: 12-bit I-type immediate extraction and 32-bit sign extension; pending push and simulation confirmation |
| Instruction memory / fetch | Implemented, with alignment and bounds checks | Planned |
| Instruction execution | Decode, execute, writeback, PC update | Not yet integrated |
| Loads/stores, branches, jumps | Not implemented | Not implemented |
| Synthesis, timing, FPGA | Not applicable | Pending |

### C reference model instruction subset

| Instruction | Format | C model | Integrated RTL CPU |
| --- | --- | --- | --- |
| ADD | R-type | Implemented; directed test | Pending |
| SUB | R-type | Implemented; directed test | Pending |
| AND | R-type | Implemented; directed test | Pending |
| OR | R-type | Implemented; directed test | Pending |
| XOR | R-type | Implemented; directed test | Pending |
| ADDI | I-type | Implemented; directed test | Pending |

The C model keeps x0 at zero, sign-extends 12-bit immediates, rejects unsupported encodings, and advances PC by four bytes for supported instructions.

## Repository structure

```text
rv32i-single-cycle-core/
├── c_model/      # C CPU state, decoding, ALU, instruction memory
├── rtl/          # Verilog modules
├── tb/           # Standalone RTL testbenches
├── tests/        # C instruction regression tests
├── .gitignore
└── README.md
```

Additional RTL modules and testbenches are added as they are implemented and tested.

## Build and run the C reference model

Requires GCC or another C11-compatible compiler. From the repository root:

```bash
gcc -std=c11 -Wall -Wextra -I c_model \
  c_model/main.c c_model/cpu.c c_model/decode.c \
  c_model/alu.c c_model/memory.c -o riscvsim
./riscvsim
```

The demo executes:

```asm
addi x1, x0, 10
addi x2, x0, 20
add  x3, x1, x2
```

Expected state after three steps: **x1 = 10, x2 = 20, x3 = 30, PC = 12**. On Windows/MSYS2, run `./riscvsim.exe` as appropriate.

### C regression tests

```bash
gcc -std=c11 -Wall -Wextra -I c_model \
  tests/test_cpu.c c_model/cpu.c c_model/decode.c \
  c_model/alu.c c_model/memory.c -o test_cpu
./test_cpu
```

`tests/test_cpu.c` contains six directed tests for ADDI, ADD, SUB, AND, OR, and XOR. These check instruction success, destination-register results, and PC increments, but are not exhaustive ISA verification.

## RTL modules and verification

- **`rtl/pc.v`** — 32-bit PC register, synchronous reset, increments by four on clock edges.
- **`rtl/alu.v`** — combinational 32-bit ADD, SUB, AND, OR, XOR selected by a 3-bit control signal.
- **`rtl/register_file.v`** — 32 registers × 32 bits, two asynchronous/combinational read ports, one synchronous write port, x0 reads as zero and cannot be written; synchronous reset clears the register array.

**Checkpoint 11 files authored locally (not yet present on `main`):**

- **`rtl/instruction_decoder.v`** — combinational extraction of opcode, rd, funct3, rs1, rs2, and funct7, plus raw 12-bit I-type immediate and sign-extended 32-bit immediate. Its current immediate logic addresses I-type arithmetic; other RV32I immediate formats are not yet implemented.

Testbenches:

- **`tb/tb_pc.v`** — self-checking reset and PC increment tests, including reset after counting and resuming execution.
- **`tb/tb_alu.v`** — directed operation comparisons, arithmetic wraparound, and an unsupported ALU-control case.
- **`tb/tb_register_file.v`** — directed self-checking tests covering initial reset, basic writes/reads, two independent read ports, x0 protection, disabled writes, reset after existing data, reads between clock edges, boundary register addresses, and consecutive writes.

**Checkpoint 11 testbench authored locally (not yet present on `main`):**

- **`tb/tb_instruction_decoder.v`** — self-checking ADD/SUB R-type field extraction, positive/negative ADDI I-type field extraction, and 32-bit sign-extension checks for +10, −4, +2047, and −2048. Actual simulator results remain to be confirmed.

### Simulating with Verilator

From the repository root in a Linux/WSL terminal, use Verilator with `--binary --timing`. The examples build and run each testbench:

```bash
verilator --binary --timing -Wall --top-module tb_pc \
  rtl/pc.v tb/tb_pc.v && ./obj_dir/Vtb_pc

verilator --binary --timing -Wall --top-module tb_alu \
  rtl/alu.v tb/tb_alu.v && ./obj_dir/Vtb_alu

verilator --binary --timing -Wall --top-module tb_register_file \
  rtl/register_file.v tb/tb_register_file.v && ./obj_dir/Vtb_register_file

# Run after Checkpoint 11 files are present locally:
verilator --binary --timing -Wall --top-module tb_instruction_decoder \
  rtl/instruction_decoder.v tb/tb_instruction_decoder.v && ./obj_dir/Vtb_instruction_decoder
```

The PC, ALU, and register-file testbenches are committed; the decoder testbench is authored locally and awaits a push and confirmed simulation result. Success messages should only appear after all assertions pass. Individual module tests do **not** establish that an integrated CPU works.

## Planned single-cycle execution path

```text
Program counter → Instruction memory → Decode / control
                                            |
                                            v
                              Register file reads
                                            |
                               Operand / immediate select
                                            |
                                            v
                                           ALU
                                            |
                                            v
                                    Register writeback

                       PC advances to next instruction
```

This represents the initial arithmetic-instruction path. Branch/jump PC selection and load/store data paths will be added later.

## Roadmap

- [x] C CPU state, register model, and PC behavior
- [x] C decode, immediate sign extension, ALU operations, and instruction memory
- [x] Six directed C instruction regression tests
- [x] RTL program counter and standalone simulation
- [x] RTL ALU and self-checking simulation
- [x] Checkpoint 10 — RTL register file and directed self-checking testbench committed
- [ ] Checkpoint 11 — RTL instruction decoder, I-type immediate sign extension, and directed testbench (written locally; verify simulation and push)
- [ ] RTL control unit: `alu_src`, `alu_control`, `reg_write`
- [ ] RTL instruction memory
- [ ] Integrate a single-cycle CPU supporting ADDI, ADD, and SUB
- [ ] Add a self-checking CPU-level integration testbench
- [ ] Expand instruction coverage and edge cases
- [ ] Run lint, synthesis, timing constraints, and timing/resource reports
- [ ] Demonstrate on Basys3 FPGA
- [ ] Extend toward remaining RV32I instruction formats

**Near-term target:** Execute a small arithmetic program end-to-end in integrated RTL and compare its register/PC state with the C reference model.

## Verification and engineering goals

1. Verify individual RTL blocks with directed and edge-case tests.
2. Integrate the datapath and execute the same three-instruction demonstration as the C model.
3. Compare architectural register and PC state.
4. Expand instruction coverage and C-versus-RTL verification.
5. Document real synthesis, resource-usage, and timing results when available.

This project develops practical experience in processor datapaths, RTL implementation, simulation, debugging, functional verification, synthesis, and static timing analysis.

## References

- [RISC-V Unprivileged ISA Specification](https://docs.riscv.org/reference/isa/unpriv/)
- [RISC-V ISA Manual repository](https://github.com/riscv/riscv-isa-manual)
- [UC Berkeley CS61C — Great Ideas in Computer Architecture](https://cs61c.org/)

*Independent educational/portfolio project. No full RV32I compliance, synthesis closure, or FPGA demonstration is claimed at this stage.*
