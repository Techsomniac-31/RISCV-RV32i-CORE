# RISC-V RV32I Core: single-cycle and 5-stage pipeline

A 32-bit RISC-V (RV32I) CPU written in Verilog, built in stages and verified with self-checking testbenches in Xilinx Vivado 2025.2.

| Version | Tag | Description |
|---|---|---|
| v1 | `v1-single-cycle` | Single-cycle core, subset of RV32I |
| v2 | `v2-rv32i-single-cycle` | Complete user-level RV32I, single-cycle |
| v3 | `v3-pipeline` | 5-stage pipeline: forwarding, load-use stall, branch/jump flush |

## Features

- All user-level RV32I integer instructions: ALU (R and I types), `lui`, `auipc`, `jal`, `jalr`, six branches, byte/halfword/word loads and stores
- 5-stage pipeline (IF, ID, EX, MEM, WB)
- Data forwarding from MEM and WB into EX, plus a register-file bypass in ID
- One-cycle load-use stall
- Branches and jumps resolved in EX with a 2-cycle flush, using a dedicated comparator
- Programs loaded from a hex file (`$readmemh`)

Not implemented yet: `ecall`/`ebreak`/`fence`, CSRs and interrupts, misaligned accesses, branch prediction.

## Pipeline

```mermaid
flowchart LR
    IF["IF<br/>PC, instruction memory"] --> ID["ID<br/>decode, register file, immediate"]
    ID --> EX["EX<br/>ALU, branch compare, forwarding"]
    EX --> MEM["MEM<br/>data memory"]
    MEM --> WB["WB<br/>write register"]
    EX -. "redirect and flush" .-> IF
    MEM -. "forward" .-> EX
    WB -. "forward" .-> EX
```

## Verification

Every block has its own self-checking testbench, and the pipeline is checked against the single-cycle core as a reference model.

| Testbench | Checks |
|---|---|
| `tb_alu` | 10 ALU operations, corner cases |
| `tb_regfile` | read, write, x0 rules |
| `tb_imm_gen` | I, S, B immediates (incl. negative) |
| `tb_control` | control signals for ALU, load, store, branch instructions |
| `tb_core` | full single-cycle core: 37 checks |
| `tb_pipe`, `tb_pipe_fwd`, `tb_pipe_ctrl` | pipeline basics, forwarding and stall, branches and jumps |
| `tb_compare` | runs `sw/program.mem` on both cores and compares all 32 registers and all data memory words |

The encodings of the test program were cross-checked against the Ripes assembler.

## Results

Vivado 2025.2, post-synthesis, xc7a12ticsg325-1L, 10 ns clock constraint.

| Metric | Single-cycle | 5-stage pipeline |
|---|---|---|
| WNS at 10 ns, post-synthesis | -1.787 ns | +1.669 ns |
| Est. min period, post-synthesis | about 11.8 ns | about 8.33 ns |
| WNS at 10 ns, implemented | (to measure) | +0.591 ns |
| Est. min period, implemented | (to measure) | about 9.41 ns |
| LUTs (implemented) | (to measure) | 1036 |
| Flip-flops (implemented) | (to measure) | 388 |
| Cycles for `program.mem` | 48 | 67 |

`program.mem` is branch-heavy (9 taken branches or jumps in 48 instructions), and each costs 2 cycles in the pipeline, so on this program the pipeline is still about 10% slower. Fewer taken branches would favour the pipeline. See `docs/results.md` for the optimization history.

## Layout

```
rtl/          design files
tb/           testbenches
sw/           program.mem and other test programs
docs/         baseline and results
constraints/  clk.xdc
```

## Run it

In Vivado, add `rtl/` as design sources and `tb/` and `sw/*.mem` as simulation sources. Set a testbench as the simulation top and run behavioral simulation. Each testbench prints PASS or FAIL lines and a final `ALL TESTS PASSED`.
