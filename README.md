# RISC-V Single-Cycle Core

**Verilog RTL · C reference model · Verilator · Vivado · Artix-7**

This project implements a 21-instruction subset of RV32I in a 32-bit single-cycle processor. It includes a C reference model, an integrated Verilog datapath, and seven directed RTL test suites run in GitHub Actions CI on every push.

## Results

- **RTL verification:** 7/7 test suites passed in the Verilator regression, including a CPU integration program exercising all 21 supported instructions, register writeback, immediate sign extension, x0 protection, unsupported-instruction write suppression, and reset and restart. Mutation testing caught an injected fault. [Regression results](docs/verification-results.txt) · [Test coverage](docs/verification.md)
- **FPGA implementation:** An earlier six-instruction implementation met Vivado 2025.1 post-route internal CPU timing at **83.33 MHz** with **+0.280 ns** worst setup slack. [Passing timing report](docs/vivado/timing_12ns.rpt) Timing for the current 21-instruction core will be re-run with Basys3 bring-up.
- **Hardware validation:** Physical Basys3 bring-up is the next milestone.

## Architecture

On each cycle, the PC addresses a 32-word instruction ROM. The decoder extracts the register indices and constructs a unified 32-bit immediate: sign-extended I-type, or U-type `{instruction[31:12], 12'b0}` for LUI/AUIPC. Two-bit `alu_src` selects ALU operands independently — MSB: register `rd1` or current PC; LSB: register `rd2` or immediate — so AUIPC reuses the ALU adder as PC + immediate. A writeback mux selects the ALU result normally, or the U-type immediate directly for LUI, bypassing the ALU. The register file provides two combinational read ports and writes on the rising clock edge when enabled. The CPU exposes the PC, fetched instruction, and ALU result as outputs. Reset is synchronous.

```mermaid
flowchart TD
    PC["Program counter"]
    IMEM["Instruction ROM"]
    DEC["Instruction decoder<br/>imm_i / imm_u → imm_value"]
    CTRL["Control unit"]
    RF["32 × 32 register file"]
    MUXA{"ALU operand A<br/>alu_src[1]"}
    MUXB{"ALU operand B<br/>alu_src[0]"}
    ALU["32-bit ALU"]
    WBMUX{"Writeback mux<br/>wb_sel"}

    PC -->|"pc_out (byte address)"| IMEM
    IMEM -->|"instruction[31:0]"| DEC
    DEC -->|"opcode, funct3, funct7"| CTRL
    DEC -->|"rs1, rs2, rd"| RF
    DEC -->|"imm_value[31:0]"| MUXB
    DEC -->|"imm_value (LUI)"| WBMUX
    RF -->|"rd1"| MUXA
    PC -->|"pc_out (AUIPC)"| MUXA
    RF -->|"rd2"| MUXB
    CTRL -->|"alu_src[1:0]"| MUXA
    CTRL -->|"alu_src[1:0]"| MUXB
    CTRL -->|"alu_control"| ALU
    CTRL -->|"wb_sel"| WBMUX
    CTRL -->|"reg_write"| RF
    MUXA -->|"alu_a"| ALU
    MUXB -->|"alu_b"| ALU
    ALU -->|"alu_result"| WBMUX
    WBMUX -->|"wb_data → wd"| RF
    PC -.->|"PC + 4 each active clock edge"| PC
```

| Instruction format | Supported instructions |
| --- | --- |
| R-type | ADD, SUB, SLL, SLT, SLTU, XOR, SRL, SRA, OR, AND |
| I-type | ADDI, SLTI, SLTIU, XORI, ORI, ANDI, SLLI, SRLI, SRAI |
| U-type | LUI, AUIPC |

The current core advances the PC by four bytes each cycle. Unsupported instructions suppress register writes. Loads, stores, branches, jumps, and exceptions are future work.

[Datapath diagram and signal details](docs/architecture.md) · [CPU RTL](rtl/cpu.v) · [ROM image](program.mem)

## Reproduce the RTL regression

From the repository root, with Bash, Verilator, a C++ compiler, and Make available:

```bash
bash scripts/run_tb.sh
```

The runner builds and runs each testbench separately, exits on the first failure, and records the summary in `docs/verification-results.txt`. The suites cover the PC, ALU, register file, decoder, control unit, instruction memory, and integrated CPU. See [the CPU testbench](tb/tb_cpu.v) for the checks on the complete datapath.

## Vivado implementation

The reports use Vivado 2025.1 and the Artix-7 XC7A35T-1CPG236 target. Use the RTL in `rtl/`, select `cpu` as the top, add [program.mem](program.mem) as the ROM initialization file, and apply [cpu_timing.xdc](cpu_timing.xdc). The checked-in XDC sets the period to 12.000 ns. Set the period to 10.000 or 11.000 ns for the corresponding comparison and rerun implementation. Compare the timing summary from the routed design for each run.

| Clock period | Target frequency | Worst setup slack | Worst hold slack | Setup endpoints failing | Result |
| --- | ---: | ---: | ---: | ---: | --- |
| [10.000 ns](docs/vivado/timing_100mhz.rpt) | 100.00 MHz | −0.737 ns | +0.324 ns | 555 | Setup failed |
| [11.000 ns](docs/vivado/timing_11ns.rpt) | 90.91 MHz | −0.074 ns | +0.264 ns | 12 | Setup failed |
| [12.000 ns](docs/vivado/timing_12ns.rpt) | 83.33 MHz | +0.280 ns | +0.339 ns | 0 | Passed |

The 12 ns run had zero setup, hold, and pulse-width failures. Its worst setup path runs from a PC register to a register-file writeback register. Routing accounts for **7.980 ns of the 11.608 ns** data-path delay. The report flags missing external delays on one input and 94 outputs. These results cover internal CPU timing under the supplied clock constraint.

The [100 MHz routed utilization report](docs/vivado/utilization_100mhz.rpt) records **778 slice LUTs** and **1,022 slice registers**. These counts describe the 100 MHz baseline implementation.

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

On Windows/MSYS2, use the corresponding `.exe` binaries. The C model currently covers only the original six instructions (ADD, SUB, AND, OR, XOR, ADDI); it does not yet model the full 21-instruction RTL subset, and no C-versus-RTL trace comparison is claimed. The demo performs ADDI, ADDI, ADD and expects x1 = 10, x2 = 20, x3 = 30 and PC = 12.

## Next milestone

Bring up the existing arithmetic core on the Basys3. Build a board-level wrapper that lets a debounced button advance the CPU one instruction at a time and shows the ALU result on the LEDs. Use a clock enable for stepping and verify post-route timing for the actual board clock before programming the FPGA. Pass when reset returns the core to the start and a known ROM sequence produces the expected LED values on successive steps.

## References

- [RISC-V Unprivileged ISA Specification](https://docs.riscv.org/reference/isa/unpriv/)
- [UC Berkeley CS61C](https://cs61c.org/)
