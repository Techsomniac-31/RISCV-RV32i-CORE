# Optimization history (post-synthesis, 10 ns constraint)

| Step | WNS | Worst path | LUTs | FFs |
|---|---|---|---|---|
| Single-cycle baseline | -1.787 ns | pc to pc, through imem, regfile, ALU, next-PC | 623 | 32 |
| Pipeline v1 | -2.571 ns | write-back data to ID/EX reset pins, fanout 156 | 1039 | 394 |
| Flush clears only control bits | -2.492 ns | same chain, fanout 109 | 1040 | 394 |
| Dedicated branch comparator | +0.734 ns | wb_rd to IF/ID reset pins, fanout 97 | 1148 | 394 |
| Forwarding selects registered in ID | +1.669 ns synth / +0.591 ns impl | wb_rdata to id_instr reset, fanout 35 |

## Lessons

- A taken-branch decision that goes through the ALU result mux was the critical path. A separate equality and magnitude comparator on the forwarded operands removed about 3.2 ns.
- Reducing the flush fanout alone gained only 0.08 ns, so fanout was not the main cause.
- Post-synthesis timing uses estimated wire delays. Implementation results will differ.
