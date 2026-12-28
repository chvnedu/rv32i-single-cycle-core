# Implemented CPU Architecture

This describes the **actual integrated arithmetic datapath** in [`rtl/cpu.v`](../rtl/cpu.v), not a complete RV32I processor.

## Single-cycle data and control paths

~~~mermaid
flowchart TD
    PC["Program counter<br/>pc.v"]
    IMEM["Instruction ROM<br/>instruction_memory.v"]
    DEC["Instruction decoder<br/>instruction_decoder.v<br/>imm_i / imm_u → imm_value"]
    CTRL["Control unit<br/>control_unit.v"]
    RF["32 × 32 register file<br/>register_file.v"]
    MUXA{"ALU operand A<br/>alu_src[1] ? pc_out : rd1"}
    MUXB{"ALU operand B<br/>alu_src[0] ? imm_value : rd2"}
    ALU["32-bit ALU<br/>alu.v"]
    WBMUX{"Writeback mux<br/>wb_sel ? imm_value : alu_result"}

    PC -->|"pc_out (byte address)"| IMEM
    IMEM -->|"instruction[31:0]"| DEC
    DEC -->|"opcode, funct3, funct7"| CTRL
    DEC -->|"rs1, rs2, rd"| RF
    DEC -->|"imm_value[31:0]"| MUXB
    DEC -->|"imm_value (LUI bypass)"| WBMUX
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
~~~

GitHub renders the Mermaid source above as a diagram. The arrow from the ALU result back to the register file is **writeback**, not a second pipeline stage.

## Behavior and timing

- On each positive clock edge, the PC advances by four bytes, and the register file may write `wb_data` to destination `rd` if `reg_write` is asserted and `rd != 0`. `wb_data` is the ALU result normally, or `imm_value` directly for LUI (`wb_sel = 1`), bypassing the ALU.
- Reset is **synchronous**: at a rising edge with `reset = 1`, the PC goes to 0 and all 32 register storage entries clear.
- Between edges, instruction fetch, decode, register reads, ALU operand selection, ALU operation and candidate writeback data are combinational.
- `rs1` and `rs2` select two read ports; `rd` selects the single write port.
- `alu_src` is two bits: MSB selects ALU operand A (`rd1` or current PC), LSB selects operand B (`rd2` or `imm_value`). Encodings: `00` REG_REG, `01` REG_IMM, `11` PC_IMM (AUIPC, ALU adds PC + U-immediate); `10` is unused. The decoder constructs `imm_value` centrally: sign-extended I-type by default, U-type `{instruction[31:12], 12'b0}` for LUI/AUIPC.
- Control uses `opcode`, `funct3`, and `funct7` to choose the ALU operation and write enable.
- `x0` reads as zero and cannot be written.
- The ROM reads `program.mem`; byte-address inputs must be word-aligned and within the current configured depth.

## Scope and missing paths

This implementation has **no data memory**, load/store path, branch comparator, branch/jump PC selection, pipeline registers, exception handling, or complete RV32I decode. Supported: 10 R-type, 9 I-type, and LUI/AUIPC (21 instructions). Unsupported words suppress register writes while the PC still advances.

Simulation verification: [`verification.md`](verification.md). Vivado timing in the README describes an earlier six-instruction implementation; the current 21-instruction RTL needs fresh synthesis/implementation timing with Basys3 bring-up.
