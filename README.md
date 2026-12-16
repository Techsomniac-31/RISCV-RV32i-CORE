# RISC-V RV32I Core: single-cycle, 5-stage pipeline, CSRs and interrupts

A 32-bit RISC-V (RV32I) processor written in Verilog and built in stages: a complete single-cycle core, a 5-stage pipelined version, and machine-mode CSRs, an external interrupt and a custom instruction on the single-cycle core. Every block has a self-checking testbench, and the pipeline is verified against the single-cycle core as a reference model. Developed and simulated in Xilinx Vivado 2025.2.

## Versions

| Version | Tag | Description |
|---|---|---|
| v1 | `v1-single-cycle` | Single-cycle core, subset of RV32I |
| v2 | `v2-rv32i-single-cycle` | Complete user-level RV32I, single-cycle |
| v3 | `v3-pipeline` | 5-stage pipeline: forwarding, load-use stall, branch and jump flush |
| later commits | `main` | Timing optimizations on the pipeline; CSRs, interrupt, custom instruction and parameters on the single-cycle core |

## Features

**Instruction set**
- All user-level RV32I integer instructions: ALU (R and I types), `lui`, `auipc`, `jal`, `jalr`, six branches, and byte, halfword and word loads and stores
- Zicsr: `csrrw`, `csrrs`, `csrrc` and the immediate forms, plus `ecall` and `mret` (single-cycle core)
- One custom instruction in the custom-0 opcode space: `sadd rd, rs1, rs2`, a signed saturating add

**Pipelined core**
- 5 stages: IF, ID, EX, MEM, WB
- Data forwarding from MEM and WB into EX, with the forwarding selects computed in ID and registered
- A register-file bypass in ID for the three-instructions-apart case
- A one-cycle load-use stall
- Branches and jumps resolved in EX with a dedicated comparator and a 2-cycle flush

**Machine-mode CSRs and interrupts (single-cycle core)**
- `mstatus` (MIE, MPIE), `mie` (MEIE), `mtvec`, `mscratch`, `mepc`, `mcause`, `mip`
- External interrupt line: taken between instructions, the interrupted instruction is suppressed, `mepc` holds its PC, and `mret` returns to it

**Configurable parameters**
- `ADDR_BITS`: size of instruction and data memory (2^ADDR_BITS words)
- `ENABLE_SADD`: turns the custom instruction on or off (off means it is decoded as a nop)
- `FILE`: the program loaded into instruction memory with `$readmemh`

## Pipeline

```mermaid
flowchart LR
    IF["IF<br/>PC, instruction memory"] --> ID["ID<br/>decode, register file, immediate,<br/>forwarding selects"]
    ID --> EX["EX<br/>ALU, branch comparator,<br/>forwarding muxes"]
    EX --> MEM["MEM<br/>data memory"]
    MEM --> WB["WB<br/>write register"]
    EX -. "redirect and flush" .-> IF
    MEM -. "forward" .-> EX
    WB -. "forward" .-> EX
```

| Hazard | Example | Handling |
|---|---|---|
| Data, producer 1 or 2 instructions earlier | `add x3,..` then `sub x5,x3,..` | Forward from MEM or WB into the ALU inputs |
| Data, producer 3 instructions earlier | register written in WB while read in ID | Bypass in ID |
| Load-use | `lw x5,..` then `add x6,x5,..` | One stall cycle, then forward from WB |
| Control | taken branch or jump | Redirect the PC from EX, flush IF/ID and ID/EX (2 cycles) |

## Verification

Each block has its own self-checking testbench. Testbenches print `PASS` or `FAIL` lines and a final `ALL TESTS PASSED`.

| Testbench | Checks |
|---|---|
| `tb_alu` | All ALU operations including `sadd`, corner cases such as overflow wrap and signed against unsigned compares |
| `tb_regfile` | Read, write, write enable, x0 rules, two simultaneous reads |
| `tb_imm_gen` | I, S and B immediates, including negative values |
| `tb_control` | Control signals for ALU, load, store and branch instructions |
| `tb_core` | Full single-cycle core on `sw/program.mem` (37 checks: arithmetic, memory, branches, jumps, byte and halfword accesses) |
| `tb_pipe`, `tb_pipe_fwd`, `tb_pipe_ctrl` | Pipeline basics, forwarding and the load-use stall, branches and jumps with flush |
| `tb_compare` | Runs `sw/program.mem` on both cores and compares all 32 registers and every data memory word |
| `tb_csr` | CSR file: read, write, set, clear, trap entry, `mret`, interrupt gating |
| `tb_csr_core` | CSR instructions, `ecall` and `mret` on a real program |
| `tb_irq` | External interrupt: taken once, masked in the handler, `mret` resumes the main loop, second interrupt works |
| `tb_custom` | `sadd` on both cores, including saturation and forwarding into `sadd` |
| `tb_param` | Different memory sizes and `ENABLE_SADD = 0` |

- Instruction encodings of the main test program were cross-checked against the Ripes assembler, and the register results matched.
- The test program is branch-heavy on purpose: 48 instructions, 9 taken branches or jumps, signed and unsigned comparisons, taken and not-taken versions of every branch.
- Deliberately breaking a test input (changing one instruction in `program.mem`) makes exactly the expected checks fail, which shows the checks can detect errors.

## Results

Vivado 2025.2, device xc7a12ticsg325-1L (Artix-7), 10 ns clock constraint.

| Metric | Single-cycle | 5-stage pipeline |
|---|---|---|
| WNS at 10 ns, post-synthesis | -1.787 ns | +1.669 ns |
| Estimated minimum period, post-synthesis | about 11.8 ns | about 8.3 ns |
| WNS at 10 ns, after place and route | not measured | +0.591 ns |
| Estimated minimum period, after place and route | not measured | about 9.4 ns |
| LUTs | 623 (synthesis) | 1036 (implemented) |
| Flip-flops | 32 (synthesis) | 388 (implemented) |
| Cycles for `sw/program.mem` | 48 | 67 |

How the pipeline timing was improved (details in `docs/results.md`):

| Step | WNS (synthesis) | Critical path |
|---|---|---|
| First pipeline version | -2.571 ns | write-back data to the reset pins of ID/EX, fanout 156 |
| Flush clears only control bits | -2.492 ns | same chain, fanout 109 |
| Dedicated branch comparator | +0.734 ns | write-back register number to IF/ID reset |
| Forwarding selects computed in ID | +1.669 ns | write-back data to IF/ID reset, fanout 35 |

**Reading these numbers honestly**
- The pipeline needs 67 cycles against 48 for the single-cycle core, because `program.mem` has 9 taken branches or jumps in 48 instructions and each costs 2 cycles (CPI 1.40). On this worst-case program the two cores finish in about the same time. With fewer taken branches the pipeline's faster clock wins.
- Post-synthesis numbers use estimated wire delays. Place and route cost the pipeline about 1 ns, so the implemented numbers are the ones to trust.
- The single-cycle numbers were measured before CSRs were added, and the pipeline numbers before the `sadd` instruction was added to the ALU. Neither was re-measured afterwards.

## Repository layout

```
rtl/          alu, regfile, imm_gen, control, imem, dmem, csr, riscv_core, riscv_pipe
tb/           testbenches
sw/           test programs (.mem files, one 32-bit hex word per line)
docs/         baseline.md and results.md (timing and area history)
constraints/  clk.xdc (10 ns clock)
```

## Running it

1. In Vivado, create an RTL project and add `rtl/*.v` as design sources.
2. Add `tb/*.v` and `sw/*.mem` as simulation sources (tick "Copy sources into project" for the `.mem` files).
3. Set one testbench as the simulation top (Hierarchy tab, right-click, Set as Top) and run Behavioral Simulation. Close any previous simulation first.
4. Read the Tcl Console. If a simulation stops before the final line, type `run 300 ns` (or a longer time) to let it finish.

To run a different program, point the `FILE` parameter at another `.mem` file, for example `riscv_core #(.FILE("irq_test.mem")) dut (...)`.

To reproduce the timing numbers, add `constraints/clk.xdc`, set `riscv_core` or `riscv_pipe` as the synthesis top, and run synthesis and implementation.

## Known limitations

- The pipeline does not implement CSRs, interrupts, `ecall` or `mret` yet. They exist only on the single-cycle core.
- No illegal-instruction exception: unknown opcodes behave as nops. With `ENABLE_SADD = 0` the custom opcode is also a nop.
- No misaligned access handling, no `fence`, `ebreak`, or privilege modes other than machine mode.
- No branch prediction: every taken branch or jump costs 2 cycles.
- Memories are small (64 words by default) and modelled as arrays, not as FPGA block RAM.
- Timing figures are for an Artix-7 part with synthesis and implementation estimates, not a tested FPGA board.

## Roadmap

- Precise traps and interrupts in the pipeline
- A UVM verification environment with a reference model, constrained-random tests and coverage
- Re-measure timing and area with all features included, and implement the single-cycle core for a like-for-like comparison
