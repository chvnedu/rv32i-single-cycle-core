# RTL Functional Verification

## Latest recorded result

**7 of 7 Verilator test suites passed**, according to the committed [verification results](verification-results.txt).

- **Simulator:** Verilator 5.054 (reported revision `v5.054-62-ge4c94116f`)
- **Regression:** `bash scripts/run_tb.sh` (run from any directory with Bash; the script changes to repository root)
- **Evidence:** [`docs/verification-results.txt`](verification-results.txt)
- **Testbench sources:** [`tb/`](../tb/)
- **Sample machine-code program:** [`program.hex`](../program.hex)

The report is the output of a locally executed script and was committed to GitHub; this is a directed functional regression, **not exhaustive verification** or formal ISA compliance.

## Coverage summary

| Suite | Unit under test | Directed checks | Recorded result |
| --- | --- | --- | --- |
| `tb_pc` | Program counter | Synchronous reset, +4 sequential increments, reset and resume | PASS |
| `tb_alu` | ALU | ADD, SUB, AND, OR, XOR, 32-bit arithmetic wraparound and unsupported control | PASS |
| `tb_register_file` | 32 × 32-bit register file | Clocked writes, dual combinational reads, x0 protection, disabled writes, reset, register boundaries | PASS |
| `tb_instruction_decoder` | Decoder and immediate logic | R/I-type field extraction, +10, -4, +2047 and -2048 immediates | PASS |
| `tb_control_unit` | Arithmetic control | Six supported instruction types and invalid encodings (10 directed checks) | PASS |
| `tb_instruction_memory` | 32-word ROM | Sample instruction fetches, empty locations, misalignment and out-of-range address handling | PASS |
| `tb_cpu` | Integrated arithmetic CPU | End-to-end execution, fetch/control/writeback/PC state, negative and boundary immediates, x0 write attempt, invalid word, all-register reset, restart | PASS |

## End-to-end CPU program

The committed [`program.hex`](../program.hex) contains 13 words exercising the six supported instruction **types** and edge cases. This table describes the expected architectural behavior that the self-checking CPU testbench verifies.

| Byte PC | Operation | Expected effect |
| ---: | --- | --- |
| 0 | ADDI x1, x0, 10 | x1 = 10 |
| 4 | ADDI x2, x0, 20 | x2 = 20 |
| 8 | ADD x3, x1, x2 | x3 = 30 |
| 12 | SUB x4, x2, x1 | x4 = 10 |
| 16 | AND x5, x3, x1 | x5 = 10 |
| 20 | OR x6, x3, x1 | x6 = 30 |
| 24 | XOR x7, x3, x1 | x7 = 20 |
| 28 | ADDI x8, x1, -4 | x8 = 6 |
| 32 | ADDI x0, x0, 123 | x0 remains 0 |
| 36 | ADDI x9, x0, -2048 | x9 = 0xFFFFF800 |
| 40 | ADDI x10, x0, 2047 | x10 = 2047 |
| 44 | ADDI x31, x0, 77 | x31 = 77 |
| 48 | Unsupported 0xFFFFFFFF | reg_write = 0; x31 remains 77 |

The CPU testbench checks PC = 52 after the unsupported word; checks multiple prior register values; asserts reset on a rising clock edge and checks **all 32 register storage locations** have been cleared; then releases reset and checks execution restarts from PC 0.

Checking all 32 values *after reset* does not imply that all 32 registers were written with nonzero values before reset.

## Reproduce results

Install Bash, Verilator, a C++ compiler and Make. From the repository root:

~~~bash
bash scripts/run_tb.sh
~~~

The script compiles each testbench with `verilator --binary --timing -Wall -Wno-UNUSEDSIGNAL` using a separate build directory under `build/verilator/`, runs it, requires a suite-specific PASS message, and stops at the first compilation, simulation or marker failure.

- Human-readable summary: `docs/verification-results.txt`
- Detailed local compile and simulation output: `build/verilator/<suite>/compile.log` and `build/verilator/<suite>/run.log`
- Only the summary is committed; generated `build/` files are ignored.

To inspect a failure, check the first failing suite's local logs. Because the ROM uses `$readmemh("program.hex")`, execute from the repository root (the script does this automatically).

## Verification limitations and follow-up

- Testing is **directed**, not exhaustive. No random testing, formal proofs, coverage database, or full C-versus-RTL per-instruction trace comparison is claimed.
- Only ADD, SUB, ADDI, AND, OR and XOR are supported as integrated CPU operations. Loads/stores, branches, jumps, and other RV32I instructions are not implemented.
- For unsupported instruction encodings, control disables register writes, but the current PC implementation still advances by four; it does not trap.
- The current instruction ROM defaults to 32 words, and its address index `addr[6:2]` is specific to that depth.
- RTL simulation passing is not the same as successful FPGA synthesis, timing closure or a Basys3 hardware demo. Those remain separate milestones.

See [Architecture](architecture.md) for the implemented datapath.
