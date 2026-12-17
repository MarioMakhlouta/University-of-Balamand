# Project Resource Summary

**Project:** RISC-V 4-Stage Pipelined Processor  
**Device:** 5CSEMA6U23C7 (Cyclone V)  
**Compilation Date:** December 3, 2025  
**Quartus Prime Version:** 18.1.0 Lite Edition

---

## Compilation Status

- **Analysis & Synthesis:** ✅ Successful
- **Fitter:** ❌ Failed (I/O pin count exceeded)
- **Timing Analysis:** Not completed (fitter failed)
- **Assembler:** Not completed (fitter failed)

---

## Resource Utilization

### Logic Resources

| Resource | Used | Available | Utilization |
|----------|------|-----------|-------------|
| **ALMs (Adaptive Logic Modules)** | 23,620 | 41,910 | **56%** |
| **Total Registers** | 34,022 | 83,820 | **41%** |
| **Combinational ALUTs** | 13,413 | - | - |
| **Total LABs** | 2,388 | 4,191 | **57%** |

### Memory Resources

| Resource | Used | Available | Utilization |
|----------|------|-----------|-------------|
| **Block Memory Bits** | 32,768 | 5,662,720 | **< 1%** |
| **M10K Blocks** | 4 | 553 | **< 1%** |
| **MLAB Memory Bits** | 0 | - | 0% |
| **RAM Blocks** | 0 | 553 | **0%** |

### Specialized Resources

| Resource | Used | Available | Utilization |
|----------|------|-----------|-------------|
| **DSP Blocks** | 0 | 112 | **0%** |
| **PLLs** | 0 | 6 | **0%** |
| **DLLs** | 0 | 4 | **0%** |

### I/O Resources

| Resource | Used | Available | Utilization | Status |
|----------|------|-----------|-------------|--------|
| **Total I/O Pins** | 250 | 314 | **80%** | ⚠️ **EXCEEDED** |
| **User I/O Pins Available** | - | **145** | - | ❌ **INSUFFICIENT** |
| **Input Pins** | 2 | - | - | ✅ OK |
| **Output Pins** | 248 | - | - | ⚠️ Too many |
| **Clock Pins** | 0 | 8 | 0% | ✅ OK |
| **Virtual Pins** | 0 | - | - | - |

**Problem:** The design requires 250 I/O pins, but the device only has 145 user I/O pins available. The excess pins are primarily debug/observation outputs.

---

## Pin Breakdown

### Input Pins (2)
- `clk` - Clock signal
- `Reset` - Reset signal

### Output Pins (248)
- `IR[31..0]` - 32 bits (Instruction Register)
- `a[31..0]` - 32 bits (Register file output A)
- `b[31..0]` - 32 bits (Register file output B)
- `c[31..0]` - 32 bits (ALU input C)
- `MDR[31..0]` - 32 bits (Memory Data Register)
- `ALUOUT[31..0]` - 32 bits (ALU output)
- `rd[4..0]` - 5 bits (Destination register)
- `WB[1..0]` - 2 bits (Write-back control)
- `ExMem[6..0]` - 7 bits (Execute/Memory control)
- `Result[31..0]` - 32 bits (Final result)
- `FA1, FB1, FA2, FB2` - 4 bits (Forwarding unit outputs)
- `FC, FD, FE, FF, FG, FH` - 6 bits (Forwarding unit outputs)

**Total:** 2 + 248 = 250 pins

---

## Design Statistics

- **Maximum Fan-out:** 34,054 (clk signal)
- **Total Fan-out:** 207,861
- **Average Fan-out:** 4.33
- **Highest Non-Global Fan-out:** 34,054

---

## Memory Implementation

- **Instruction Memory (imem):** 1,024 words × 32 bits = 32,768 bits
  - Implemented as ROM using M10K blocks
  - Initialization file: `db/Project.ram0_imem_37c714.hdl.mif`

---

## Design Modules

### Core Modules
1. **ALU** (`alu.sv`) - Arithmetic and logic operations
2. **Register File** (`regfile.sv`) - 32 registers (x0-x31)
3. **Program Counter** (`pc.sv`) - Instruction address register
4. **Instruction Memory** (`imem.sv`) - 1KB instruction storage
5. **Data Memory** (`dmem.sv`) - Data storage for load/store
6. **Main Control Unit** (`Main_CU.sv`) - Instruction decoding
7. **ALU Control Unit** (`ALU_CU.sv`) - ALU operation selection
8. **Immediate Generator** (`imm_gen.sv`) - Immediate value generation
9. **Hazard Detection Unit** (`hazard_detection_unit.sv`) - Pipeline hazard detection
10. **Forwarding Unit** (`forwarding_unit.sv`) - Data forwarding logic

### Pipeline Registers
- `reg32_IR` - Instruction register
- `reg32` - Multiple instances for pipeline data
- `reg5` - Register address pipeline
- `reg_func3` - Function code 3 pipeline
- `reg_func7` - Function code 7 pipeline
- `reg_ExMem` - Execute/Memory stage control
- `reg_WB` - Write-back stage control

---

## Recommendations

### To Allow Full Compilation:

1. **Use Virtual Pins for Debug Outputs** (Recommended)
   - Mark non-essential debug outputs as virtual pins
   - Virtual pins don't require physical I/O pins
   - Allows compilation to complete for resource analysis
   - See `Project.qsf` modifications below

2. **Reduce Debug Outputs**
   - Remove some observation signals from top-level
   - Keep only essential outputs (e.g., Result, key control signals)

3. **Use a Larger Device**
   - Select a device with more I/O pins (e.g., 5CSEBA6U23C7 or larger)

4. **Multiplex Debug Outputs**
   - Use a debug bus to output signals sequentially
   - Reduces pin count significantly

---

## Timing Information

**Note:** Timing analysis was not completed due to fitter failure. To obtain timing information:

1. Apply virtual pin assignments (see solution below)
2. Re-run full compilation
3. Check `output_files/Project.sta.rpt` for timing reports

---

## Clock Information

- **Clock Signal:** `clk` (unassigned pin)
- **Clock Frequency:** Not specified in constraints
- **Global Clock Resources:** 0 / 16 used
- **Clock Fan-out:** 34,054 (very high - should use global clock)

**Recommendation:** Assign `clk` to a dedicated clock pin and use global clock routing.

---

## Next Steps

1. Apply virtual pin assignments to debug outputs
2. Re-run full compilation
3. Review timing analysis reports
4. Optimize design if needed based on timing results

---

*Generated from Quartus Prime compilation reports*


