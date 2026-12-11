# Baseline: single-cycle RV32I core (v2-rv32i-single-cycle)

Tool: Vivado 2025.2, post-synthesis, device xc7a12ticsg325-1L (Artix-7)
Clock constraint: 10.000 ns (100 MHz)

| Metric | Value |
|---|---|
| WNS (setup) | -1.787 ns |
| Estimated min period | ~11.8 ns (~85 MHz) |
| Failing endpoints | 100 / 884 |
| Slice LUTs | 623 (8%) |
| Slice Registers | 32 (<1%) |
| Critical path | pc_reg[7] -> pc_reg[0]: imem -> decode -> regfile -> ALU -> next-PC mux |
| Path delay | 11.651 ns (logic 2.788, route 8.863), 14 logic levels |