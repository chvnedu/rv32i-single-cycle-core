# Implemented CPU Architecture

This describes the **actual integrated arithmetic datapath** in [`rtl/cpu.v`](../rtl/cpu.v), not a complete RV32I processor.

## Single-cycle data and control paths

~~~mermaid
flowchart TD
    PC["Program counter<br/>pc.v"]
    IMEM["Instruction ROM<br/>instruction_memory.v"]
    DEC["Instruction decoder<br/>instruction_decoder.v"]
    CTRL["Control unit<br/>control_unit.v"]
    RF["32 × 32 register file<br/>register_file.v"]
    MUX{"ALU operand B<br/>alu_src ? imm_extended : rd2"}
    ALU["32-bit ALU<br/>alu.v"]

    PC -->|"pc_out (byte address)"| IMEM
    IMEM -->|"instruction[31:0]"| DEC
    DEC -->|"opcode, funct3, funct7"| CTRL
    DEC -->|"rs1, rs2, rd"| RF
    DEC -->|"imm_extended[31:0]"| MUX
    RF -->|"rd1"| ALU
    RF -->|"rd2"| MUX
    CTRL -->|"alu_src"| MUX
    CTRL -->|"alu_control"| ALU
    CTRL -->|"reg_write"| RF
    MUX -->|"alu_b"| ALU
    ALU -->|"alu_result → wd"| RF
    PC -.->|"PC + 4 each active clock edge"| PC
~~~

GitHub renders the Mermaid source above as a diagram. The arrow from the ALU result back to the register file is **writeback**, not a second pipeline stage.

## Behavior and timing

- On each positive clock edge, the PC advances by four bytes, and the register file may write the ALU result to destination `rd` if `reg_write` is asserted and `rd != 0`.
- Reset is **synchronous**: at a rising edge with `reset = 1`, the PC goes to 0 and all 32 register storage entries clear.
- Between edges, instruction fetch, decode, register reads, ALU operand selection, ALU operation and candidate writeback data are combinational.
- `rs1` and `rs2` select two read ports; `rd` selects the single write port.
- For ADDI, `alu_src = 1` selects sign-extended 12-bit immediate input. For supported R-type operations, `alu_src = 0` selects register `rd2`.
- Control uses `opcode`, `funct3`, and `funct7` to choose the ALU operation and write enable.
- `x0` reads as zero and cannot be written.
- The ROM reads `program.hex`; byte-address inputs must be word-aligned and within the current configured depth.

## Scope and missing paths

This implementation has **no data memory**, load/store writeback mux, branch comparator, branch/jump PC selection, pipeline registers, exception handling, or complete RV32I decode. Unsupported words suppress register writes while the PC still advances.

Simulation verification: [`verification.md`](verification.md). Synthesis and implementation are not yet claimed.
