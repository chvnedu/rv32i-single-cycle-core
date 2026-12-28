# RTL Functional Verification

## Latest recorded result

**7 of 7 Verilator test suites passed**, according to the committed [verification results](verification-results.txt).

- **Simulator:** Verilator 5.054 (reported revision `v5.054-62-ge4c94116f`)
- **Regression:** `bash scripts/run_tb.sh` (run from any directory with Bash; the script changes to repository root)
- **Evidence:** [`docs/verification-results.txt`](verification-results.txt)
- **Testbench sources:** [`tb/`](../tb/)
- **Integration program:** [`tests/program.s`](../tests/program.s), assembled to the 32-word [`program.mem`](../program.mem) ROM image

The report is the output of a locally executed script and was committed to GitHub; this is a directed functional regression, **not exhaustive verification** or formal ISA compliance.

## Coverage summary

| Suite | Unit under test | Directed checks | Recorded result |
| --- | --- | --- | --- |
| `tb_pc` | Program counter | Synchronous reset, +4 sequential increments, reset and resume | PASS |
| `tb_alu` | ALU | 10 operations (ADD, SUB, AND, OR, XOR, SLL, SRL, SRA, SLT, SLTU), shift masking, signed/unsigned compares, wraparound, unsupported control | PASS |
| `tb_register_file` | 32 × 32-bit register file | Clocked writes, dual combinational reads, x0 protection, disabled writes, reset, register boundaries | PASS |
| `tb_instruction_decoder` | Decoder and immediate logic | R/I/U-type field extraction, I-type sign extension, U-type immediate construction with zeroed low 12 bits | PASS |
| `tb_control_unit` | Control unit | R-type, I-type, LUI and AUIPC decode; two-bit `alu_src`, `wb_sel`, write suppression on invalid encodings | PASS |
| `tb_instruction_memory` | 32-word ROM | Sample instruction fetches, empty locations, misalignment and out-of-range address handling | PASS |
| `tb_cpu` | Integrated CPU | 32-word program executing all 21 supported instructions; fetch/control/register checks, LUI writeback bypass, AUIPC PC-relative result, x0 protection, unsupported-word write suppression, reset and restart | PASS |

## End-to-end CPU program

The integration program in [`tests/program.s`](../tests/program.s) assembles to the 32-word [`program.mem`](../program.mem) image and exercises all 21 supported instructions through CPU execution: the original arithmetic/logic sequence with immediate boundaries (+2047, -2048), x0 write attempt, and an unsupported word (`0xFFFFFFFF`) that must suppress register write; bitwise immediates; signed and unsigned register/immediate comparisons; register and immediate shifts including shift-amount masking and arithmetic shift of a negative value; then the U-type sequence — AUIPC at a nonzero PC, LUI followed by ADDI constructing a full 32-bit constant across the sign-extension boundary, AUIPC with zero immediate, and LUI to x0, which must leave x0 at zero.

The CPU testbench checks fetched instruction and control signals for the next instruction and register contents for the completed instruction, asserts reset and checks all 32 register storage locations clear, then releases reset and checks execution restarts from PC 0. Checking all 32 values after reset does not imply all 32 registers were written with nonzero values before reset.

Mutation evidence: deliberately corrupting an expected register value makes the checker fail with a nonzero exit; restoring it returns the regression to 7/7. This proves the checkers can fail; it does not prove every possible RTL fault is caught — directed tests cover the cases above, not the full input space.

## Reproduce results

Install Bash, Verilator, a C++ compiler and Make. From the repository root:

~~~bash
bash scripts/run_tb.sh
~~~

The script compiles each testbench with `verilator --binary --timing -Wall -Wno-UNUSEDSIGNAL` using a separate build directory under `build/verilator/`, runs it, requires a suite-specific PASS message, and stops at the first compilation, simulation or marker failure.

- Human-readable summary: `docs/verification-results.txt`
- Detailed local compile and simulation output: `build/verilator/<suite>/compile.log` and `build/verilator/<suite>/run.log`
- Only the summary is committed; generated `build/` files are ignored.

To inspect a failure, check the first failing suite's local logs. Execute from the repository root so the ROM image path resolves (the script does this automatically).

## Verification limitations and follow-up

- Testing is **directed**, not exhaustive. No random testing, formal proofs, coverage database, or full C-versus-RTL per-instruction trace comparison is claimed.
- Supported integrated operations are the 21-instruction subset: 10 R-type, 9 I-type, LUI and AUIPC. Loads/stores, branches, jumps, and the remaining RV32I instructions are not implemented.
- The C reference model covers only the original six instructions (ADD, SUB, AND, OR, XOR, ADDI); it has not been expanded to the 21-instruction subset.
- For unsupported instruction encodings, control disables register writes, but the current PC implementation still advances by four; it does not trap.
- The current instruction ROM defaults to 32 words, and its address index `addr[6:2]` is specific to that depth.
- RTL simulation passing is not the same as successful FPGA synthesis, timing closure or a Basys3 hardware demo. Those remain separate milestones.

See [Architecture](architecture.md) for the implemented datapath.
