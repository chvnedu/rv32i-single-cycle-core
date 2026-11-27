# RV32I Single-Cycle Core — Arithmetic Subset

**Verilog RTL · C reference model · Verilator · planned Basys3/Artix-7 synthesis**

An educational 32-bit RISC-V **single-cycle arithmetic processor** implementing a small subset of RV32I. The project started with a C reference model and now has an integrated Verilog datapath and self-checking RTL regression. The current implementation is **not a complete RV32I CPU**.

## Current status — November 27, 2026

**7/7 RTL verification suites passed** in the committed Verilator 5.054 regression, including the integrated CPU. The 13-word CPU test program exercises six supported instruction types—**ADD, SUB, ADDI, AND, OR and XOR**—plus negative/boundary immediates, x0 write protection, unsupported-instruction write suppression, register-state checks, synchronous reset of 32 registers and restart.

- **Verification evidence:** [7-suite results](docs/verification-results.txt) · [test coverage and reproduction](docs/verification.md)
- **Architecture:** [actual datapath diagram and signal explanation](docs/architecture.md)
- **Source:** [RTL modules](rtl/) · [self-checking testbenches](tb/) · [13-word program](program.hex)
- **Next engineering milestone:** Vivado synthesis and device-specific utilization/timing analysis. **Not yet completed.**

## Architecture at a glance

~~~text
PC → Instruction ROM → Instruction decoder
                              ├── control unit (alu_src, alu_control, reg_write)
                              ├── register file (rd1, rd2, rd)
                              └── 12-bit immediate sign-extension
                                         |
                              operand B mux (rd2 / immediate)
                                         |
                         rd1 ──────────> ALU
                                         |
                                 register writeback
~~~

The PC increments by four on each active clock edge; the register file has two combinational reads and one synchronous write. Reset is synchronous. For the full wiring diagram, see [docs/architecture.md](docs/architecture.md).

## Supported instruction subset

| Instruction | Type | RTL CPU verification |
| --- | --- | --- |
| ADD | R | PASS |
| SUB | R | PASS |
| AND | R | PASS |
| OR | R | PASS |
| XOR | R | PASS |
| ADDI | I | PASS, including positive/negative and 12-bit boundary immediates |

All six are exercised in the CPU testbench; the C architectural model also has six directed instruction tests.

**Not implemented:** load/store, branch/jump, other arithmetic/logic instructions, exceptions, or full ISA compliance. Unsupported words do not write registers, but the PC currently still increments by four. The default 32-word ROM uses `$readmemh` and fixed address indexing for that depth.

## Reproduce the RTL regression

Requirements: Bash, Verilator, a C++ compiler and Make. From the repository root:

~~~bash
bash scripts/run_tb.sh
~~~

The runner compiles and simulates each testbench independently and writes a human-readable summary to `docs/verification-results.txt`. It exits on the first failure. The checked-in report records:

~~~text
PASS: tb_pc
PASS: tb_alu
PASS: tb_register_file
PASS: tb_instruction_decoder
PASS: tb_control_unit
PASS: tb_instruction_memory
PASS: tb_cpu
RESULT: 7/7 TEST SUITES PASSED
~~~

For exact checks and reproducibility notes, read [docs/verification.md](docs/verification.md).

## C model

From the repository root, with GCC:

~~~bash
gcc -std=c11 -Wall -Wextra -I c_model \
  c_model/main.c c_model/cpu.c c_model/decode.c \
  c_model/alu.c c_model/memory.c -o riscvsim
./riscvsim

gcc -std=c11 -Wall -Wextra -I c_model \
  tests/test_cpu.c c_model/cpu.c c_model/decode.c \
  c_model/alu.c c_model/memory.c -o test_cpu
./test_cpu
~~~

On Windows/MSYS2, use the corresponding `.exe` binaries. The demo performs ADDI, ADDI, ADD and expects x1 = 10, x2 = 20, x3 = 30 and PC = 12.

## Repository map

~~~text
c_model/                     C architectural reference model
rtl/                         PC, instruction ROM/decoder, control, register file, ALU, cpu.v
tb/                          Seven directed, self-checking Verilog testbenches
tests/test_cpu.c              Six C instruction tests
scripts/run_tb.sh             Full RTL regression runner
program.hex                   13-word CPU integration program
docs/verification-results.txt Recorded 7/7 pass summary
docs/verification.md          Test coverage and instructions for reproduction
docs/architecture.md          GitHub-rendered CPU datapath diagram
~~~

## Next work

1. Synthesize the RTL in Vivado for the Digilent Basys3 Artix-7 target.
2. Validate that the synthesized logic includes the actual datapath (watch for optimization of unobservable internal state).
3. Save target device, resource utilization, constraint assumptions, timing and relevant warnings.
4. Optionally generate a CPU simulation waveform, then extend instruction coverage in a later milestone.

Synthesis success, implementation timing closure, and FPGA operation **are not yet claimed**.

## References

- [RISC-V Unprivileged ISA Specification](https://docs.riscv.org/reference/isa/unpriv/)
- [RISC-V ISA Manual source](https://github.com/riscv/riscv-isa-manual)
- [UC Berkeley CS61C](https://cs61c.org/)

*Independent educational and portfolio project.*
