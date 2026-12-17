# Full Compilation Guide

## Problem Summary

The project requires **250 I/O pins**, but the device (5CSEMA6U23C7) only has **145 user I/O pins** available. This causes the fitter to fail.

## Solution Applied

Virtual pin assignments have been added to the `Project.qsf` file for all debug/observation outputs. Virtual pins don't require physical I/O pins and allow Quartus to complete compilation for resource analysis.

### Modified Signals (Now Virtual Pins)
- `IR[31..0]` - Instruction Register (32 bits)
- `a[31..0]` - Register file output A (32 bits)
- `b[31..0]` - Register file output B (32 bits)
- `c[31..0]` - ALU input C (32 bits)
- `MDR[31..0]` - Memory Data Register (32 bits)
- `ALUOUT[31..0]` - ALU output (32 bits)
- `rd[4..0]` - Destination register (5 bits)
- `WB[1..0]` - Write-back control (2 bits)
- `ExMem[6..0]` - Execute/Memory control (7 bits)
- `Result[31..0]` - Final result (32 bits)
- `FA1, FB1, FA2, FB2, FC, FD, FE, FF, FG, FH` - Forwarding unit outputs (10 bits)

**Total virtual pins:** 248 (all debug outputs)

### Real Pins (Required)
- `clk` - Clock input
- `Reset` - Reset input

**Total real pins:** 2

---

## Running Full Compilation

### Method 1: Using Quartus Prime GUI

1. Open Quartus Prime
2. Open the project: `File > Open Project > Project.qpf`
3. Run full compilation: `Processing > Start Compilation` (or press `Ctrl+L`)
4. Wait for compilation to complete (approximately 3-5 minutes)

### Method 2: Using Command Line

```bash
# Navigate to project directory
cd "C:\Users\sony\Desktop\UOB\Semester 8 (Fall 25-26)\CPEN314 (Computer Architecture)\Project"

# Run full compilation
quartus_sh --flow compile Project -c Project
```

### Method 3: Using TCL Script

Create a file `compile.tcl`:
```tcl
project_open Project
load_package flow
execute_module -tool map
execute_module -tool fit
execute_module -tool sta
execute_module -tool asm
project_close
```

Then run:
```bash
quartus_sh -t compile.tcl
```

---

## Expected Results

After compilation completes successfully, you should see:

### Resource Reports
- **Location:** `output_files/Project.fit.summary`
- **Logic utilization:** ~56% ALMs
- **Registers:** ~34,022
- **Memory:** < 1% block memory

### Timing Reports
- **Location:** `output_files/Project.sta.rpt`
- Contains setup/hold time analysis
- Clock frequency information
- Critical path details

### Fitter Report
- **Location:** `output_files/Project.fit.rpt`
- Detailed resource breakdown
- Pin assignments
- Routing information

---

## Viewing Results

### Resource Summary
```bash
# View fitter summary
type output_files\Project.fit.summary

# View map summary
type output_files\Project.map.summary
```

### Timing Analysis
```bash
# View timing report
type output_files\Project.sta.rpt | more
```

### Detailed Reports
Open in Quartus Prime:
- `Processing > Compilation Report`
- Navigate to different sections:
  - **Fitter > Resource Usage**
  - **TimeQuest Timing Analyzer > Summary**
  - **Fitter > I/O Assignment**

---

## Understanding Virtual Pins

**Virtual pins** are signals that:
- Don't require physical I/O pins
- Can be observed in simulation
- Are optimized by Quartus during compilation
- Don't appear in the final bitstream

**Use cases:**
- Debug/observation signals
- Internal test points
- Signals only needed for simulation
- Resource analysis without pin constraints

**Note:** If you need to observe these signals on actual hardware, you'll need to:
1. Remove virtual pin assignments
2. Use a device with more I/O pins, OR
3. Multiplex the signals onto fewer pins

---

## Troubleshooting

### If compilation still fails:

1. **Check virtual pin syntax:**
   ```bash
   grep VIRTUAL_PIN Project.qsf
   ```

2. **Verify signal names match BDF:**
   - Open `Project.bdf` in Quartus
   - Check output pin names
   - Ensure they match the virtual pin assignments

3. **Try removing some virtual pins:**
   - Keep only essential debug outputs as virtual
   - Assign some to real pins if needed

4. **Check for syntax errors:**
   ```bash
   quartus_sh --flow compile Project -c Project 2>&1 | findstr /i "error"
   ```

---

## Next Steps After Successful Compilation

1. **Review Resource Utilization:**
   - Check if design fits in device
   - Identify resource bottlenecks
   - Plan optimizations if needed

2. **Analyze Timing:**
   - Check maximum clock frequency
   - Review critical paths
   - Optimize if timing fails

3. **Review Power Consumption:**
   - Check power reports
   - Estimate power usage
   - Plan for power optimization if needed

---

## Files Modified

- `Project.qsf` - Added virtual pin assignments (lines 50-70)

## Files Created

- `RESOURCE_SUMMARY.md` - Comprehensive resource usage summary
- `COMPILATION_GUIDE.md` - This file

---

*Last Updated: December 3, 2025*


