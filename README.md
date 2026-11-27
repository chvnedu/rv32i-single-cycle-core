# RV32I Single-Cycle Processor

**C reference model → Verilog RTL → functional verification → synthesis → FPGA**

An educational processor-design project building a 32-bit RISC-V processor from a C architectural reference model to a synthesizable, single-cycle RTL datapath. The goals are to verify architectural behavior, explore synthesis and timing, and eventually demonstrate the design on a Digilent Basys3 FPGA.

> **Status — November 27, 2026:** The single-cycle Verilog datapath is integrated. The committed self-checking CPU testbench passed in Icarus Verilog: two `ADDI` instructions followed by `ADD` produced `x1=10`, `x2=20`, `x3=30`, `x0=0`, and `PC=12` after three execution edges. A fourth edge over an unsupported zero word advanced the PC to 16 without changing the checked destination registers. `SUB`, `AND`, `OR`, and `XOR` are supported by the standalone control and ALU blocks; their CPU-level tests are still pending. Synthesis, timing, Basys3 demonstration, and full RV32I verification remain future work.

## Implementation status

| Component | C reference model | Verilog RTL |
| --- | --- | --- |
| Program counter | Sequential PC + 4 | Implemented; synchronous reset; standalone simulation |
| Register file | 32 × 32-bit registers; x0 protected | Implemented and committed (Checkpoint 10); dual combinational reads, clocked write, x0 protection, synchronous reset; directed self-checking testbench |
| Instruction decode | OP/OP-IMM field extraction | Implemented and verified with directed ADD, SUB, and ADDI cases |
| ALU | ADD, SUB, AND, OR, XOR | Implemented; directed self-checking testbench |
| Immediate handling | 12-bit sign extension | Implemented and verified for positive and negative values, including +2047 and −2048 |
| Arithmetic control | Not separately modeled | Control Unit integrated; all 10 standalone directed cases passed |
| Instruction memory / fetch | Implemented, with alignment and bounds checks | Committed and integrated; all eight standalone checks passed at the default 32-word depth |
| Instruction execution | Decode, execute, writeback, PC update | Integrated fetch, decode, execute, and writeback; ADDI/ADD verified |
| Loads/stores, branches, jumps | Not implemented | Not implemented |
| Synthesis, timing, FPGA | Not applicable | Pending |

### C reference model instruction subset

| Instruction | Format | C model | Integrated RTL CPU |
| --- | --- | --- | --- |
| ADD | R-type | Implemented; directed test | Verified end to end |
| SUB | R-type | Implemented; directed test | Control/ALU supported; CPU test pending |
| AND | R-type | Implemented; directed test | Control/ALU supported; CPU test pending |
| OR | R-type | Implemented; directed test | Control/ALU supported; CPU test pending |
| XOR | R-type | Implemented; directed test | Control/ALU supported; CPU test pending |
| ADDI | I-type | Implemented; directed test | Verified end to end |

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

The top-level module is `rtl/cpu.v` (`module cpu`). Run from the repository root so instruction memory can read `program.hex`.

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
- **`rtl/control_unit.v`** — combinational arithmetic instruction control for ADD, SUB, ADDI, AND, OR, and XOR, generating `alu_control`, `alu_src`, and `reg_write`. Unsupported encodings leave `reg_write` low; connected to the CPU datapath.
- **`rtl/instruction_memory.v`** — 32-word instruction ROM initialized from configurable `program.hex`, with byte-address alignment and bounds checks. Current indexing assumes 32 words.

**Checkpoint 11 RTL committed on `main`:**

- **`rtl/instruction_decoder.v`** — combinational extraction of opcode, rd, funct3, rs1, rs2, and funct7, plus raw 12-bit I-type immediate and sign-extended 32-bit immediate. Its current immediate logic addresses I-type arithmetic; other RV32I immediate formats are not yet implemented.

Testbenches:

- **`tb/tb_pc.v`** — self-checking reset and PC increment tests, including reset after counting and resuming execution.
- **`tb/tb_alu.v`** — directed operation comparisons, arithmetic wraparound, and an unsupported ALU-control case.
- **`tb/tb_register_file.v`** — directed self-checking tests covering initial reset, basic writes/reads, two independent read ports, x0 protection, disabled writes, reset after existing data, reads between clock edges, boundary register addresses, and consecutive writes.
- **`tb/tb_control_unit.v`** — ten directed, self-checking cases for six arithmetic instructions, ADDI immediate independence, and invalid/unsupported encodings; all ten passed in Icarus Verilog.
- **`tb/tb_instruction_memory.v`** — directed fetch tests for the three-word arithmetic program, unused locations, out-of-bounds and misaligned addresses, and a valid fetch at byte address 32. All eight checks passed in Icarus Verilog at the default depth.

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

# Instruction Memory (run from repo root):
verilator --binary --timing -Wall --top-module tb_instruction_memory \
  rtl/instruction_memory.v tb/tb_instruction_memory.v && ./obj_dir/Vtb_instruction_memory
```

Run the integrated testbench from the repository root:

```bash
iverilog -g2012 -s tb_cpu -o cpu_sim rtl/*.v tb/tb_cpu.v
vvp cpu_sim
```

Expected result: `ALL CPU INTEGRATION TESTS PASSED`. The short ROM image initializes three words; the RTL initializes the remaining words to zero. Icarus may report a short-file warning for the 32-word ROM.

## Single-cycle execution path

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
- [x] Verify all 10 Control Unit cases
- [x] Verify RTL instruction memory and the committed three-instruction `program.hex`
- [x] Connect PC and Instruction Memory in `rtl/cpu.v` (`module cpu`)
- [x] Integrate decoder, control, register file, operand mux, ALU, and writeback; verify ADDI and ADD
- [ ] Verify SUB and the remaining supported operations in the integrated CPU
- [x] Add and run the self-checking CPU-level integration testbench
- [ ] Expand instruction coverage and edge cases
- [ ] Run lint, synthesis, timing constraints, and timing/resource reports
- [ ] Demonstrate on Basys3 FPGA
- [ ] Extend toward remaining RV32I instruction formats

**Near-term target:** Add a CPU-level SUB test, then compare the per-instruction register and PC trace with the C reference model.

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
