# RV32I Single-Cycle Processor

**C reference model → Verilog RTL → functional verification → synthesis → FPGA**

An educational processor-design project building a 32-bit RISC-V processor from a C architectural reference model to a synthesizable, single-cycle RTL datapath. The goals are to verify architectural behavior, explore synthesis and timing, and eventually demonstrate the design on a Digilent Basys3 FPGA.

> **Status — November 27, 2026:** The C model executes six arithmetic/logic instructions with six directed regression tests. The Verilog program counter and ALU are implemented and have been simulated independently. **Checkpoint 10 (Register File) is complete and committed:** the 32 × 32-bit RTL register file and its directed, self-checking Verilog testbench are now in the repository. **Checkpoint 11 (Instruction Decoder and Immediate Generator) is complete:** the committed, self-checking decoder testbench passed in Icarus Verilog. **Arithmetic Control Unit RTL and its 10-case self-checking testbench are committed on `main`; a passing Control Unit simulation has not yet been confirmed.** **Instruction Memory with `.hex` initialization and a directed testbench have been implemented locally**, but their final revised version has not been pushed or independently verified. The integrated CPU (`rtl/cpu.v`), synthesis, and FPGA demonstration are not yet complete. **Full RV32I compliance is not claimed.**

## Implementation status

| Component | C reference model | Verilog RTL |
| --- | --- | --- |
| Program counter | Sequential PC + 4 | Implemented; synchronous reset; standalone simulation |
| Register file | 32 × 32-bit registers; x0 protected | Implemented and committed (Checkpoint 10); dual combinational reads, clocked write, x0 protection, synchronous reset; directed self-checking testbench |
| Instruction decode | OP/OP-IMM field extraction | Implemented and verified with directed ADD, SUB, and ADDI cases |
| ALU | ADD, SUB, AND, OR, XOR | Implemented; directed self-checking testbench |
| Immediate handling | 12-bit sign extension | Implemented and verified for positive and negative values, including +2047 and −2048 |
| Arithmetic control | Not separately modeled | Control Unit implemented and committed; directed testbench committed; passing simulation pending confirmation |
| Instruction memory / fetch | Implemented, with alignment and bounds checks | Implemented locally: `$readmemh` program loading, 32-word memory, aligned word selection and bounds checks; final verification/push pending |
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

Additional RTL modules and testbenches are added as they are implemented and tested. Local, not-yet-committed work includes `rtl/instruction_memory.v`, `tb/tb_instruction_memory.v`, and `program.hex`. The planned integrated top-level module will be `rtl/cpu.v` (`module cpu`).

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
- **`rtl/control_unit.v`** — combinational arithmetic instruction control for ADD, SUB, ADDI, AND, OR, and XOR, generating `alu_control`, `alu_src`, and `reg_write`. Unsupported encodings leave `reg_write` low; not yet integrated into the CPU.
- **`rtl/instruction_memory.v` (local, pending push)** — 32-word instruction ROM initialized from configurable `program.hex`, with byte-address alignment and bounds checks. Current indexing assumes 32 words.

**Checkpoint 11 RTL committed on `main`:**

- **`rtl/instruction_decoder.v`** — combinational extraction of opcode, rd, funct3, rs1, rs2, and funct7, plus raw 12-bit I-type immediate and sign-extended 32-bit immediate. Its current immediate logic addresses I-type arithmetic; other RV32I immediate formats are not yet implemented.

Testbenches:

- **`tb/tb_pc.v`** — self-checking reset and PC increment tests, including reset after counting and resuming execution.
- **`tb/tb_alu.v`** — directed operation comparisons, arithmetic wraparound, and an unsupported ALU-control case.
- **`tb/tb_register_file.v`** — directed self-checking tests covering initial reset, basic writes/reads, two independent read ports, x0 protection, disabled writes, reset after existing data, reads between clock edges, boundary register addresses, and consecutive writes.
- **`tb/tb_control_unit.v`** — ten directed, self-checking cases for six arithmetic instructions, ADDI immediate independence, and invalid/unsupported encodings; committed, with runtime result pending confirmation.
- **`tb/tb_instruction_memory.v` (local, pending push)** — directed fetch tests for the three-word arithmetic program, unused locations, out-of-bounds and misaligned addresses, and a valid fetch at byte address 32. User reported an earlier passing simulation; the latest bounds-check revision still needs a confirmed rerun.

**Checkpoint 11 testbench committed on `main`:**

- **`tb/tb_instruction_decoder.v`** — self-checking ADD/SUB R-type field extraction, positive/negative ADDI I-type field extraction, and 32-bit sign-extension checks for +10, −4, +2047, and −2048. Passing Icarus Verilog simulation is recorded in the project status.

### Simulating with Verilator

From the repository root in a Linux/WSL terminal, use Verilator with `--binary --timing`. The examples build and run each testbench:

```bash
verilator --binary --timing -Wall --top-module tb_pc \
  rtl/pc.v tb/tb_pc.v && ./obj_dir/Vtb_pc

verilator --binary --timing -Wall --top-module tb_alu \
  rtl/alu.v tb/tb_alu.v && ./obj_dir/Vtb_alu

verilator --binary --timing -Wall --top-module tb_register_file \
  rtl/register_file.v tb/tb_register_file.v && ./obj_dir/Vtb_register_file

# Checkpoint 11 — instruction decoding and immediate sign extension:
verilator --binary --timing -Wall --top-module tb_instruction_decoder \
  rtl/instruction_decoder.v tb/tb_instruction_decoder.v && ./obj_dir/Vtb_instruction_decoder

# Arithmetic Control Unit (run to confirm standalone verification):
verilator --binary --timing -Wall --top-module tb_control_unit \
  rtl/control_unit.v tb/tb_control_unit.v && ./obj_dir/Vtb_control_unit

# Instruction Memory (once the local files are saved; run from repo root):
verilator --binary --timing -Wall --top-module tb_instruction_memory \
  rtl/instruction_memory.v tb/tb_instruction_memory.v && ./obj_dir/Vtb_instruction_memory
```

The decoder testbench is committed and its Icarus Verilog pass is recorded. The Control Unit testbench is committed but no passing run has yet been confirmed here. Testbench success messages should only appear after all assertions pass. Individual module tests do **not** establish that an integrated CPU works.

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
- [x] Checkpoint 11 — RTL instruction decoder and I-type immediate sign extension; directed simulation passed
- [x] Arithmetic Control Unit RTL and 10-case self-checking testbench committed
- [ ] Confirm Control Unit testbench passes in simulation
- [ ] Verify and commit RTL instruction memory and three-instruction `program.hex` (implementation/testbench currently local)
- [ ] Connect PC and Instruction Memory in `rtl/cpu.v` (`module cpu`)
- [ ] Integrate decoder, control, register file, operand MUX, ALU, and writeback; execute ADDI, ADD, and SUB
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
