# ALU Testbench - Command Line Testing Guide

## Prerequisites
- ModelSim ALTERA STARTER EDITION (already installed on your system)

## Quick Start (Easiest Method)

### Option 1: Run the Batch Script (Windows)
```cmd
run_test.bat
```

This will automatically:
1. Compile `alu.sv`
2. Compile `alu_tb.sv`
3. Run the simulation
4. Display results

### Option 2: Run the DO Script
```cmd
vsim -do run_test.do
```

## Manual Command Line Method

### Step 1: Create Work Library
```cmd
vlib work
```

### Step 2: Compile the ALU Module and Testbench
```cmd
vlog -sv alu.sv alu_tb.sv
```

Or compile separately:
```cmd
vlog -sv alu.sv
vlog -sv alu_tb.sv
```

### Step 3: Run the Simulation (Non-GUI Mode)
```cmd
vsim -c -do "run -all; quit -f" alu_tb
```

Or with the DO file:
```cmd
vsim -c -do run_test.do
```

### Step 4: Interactive Mode (Optional)
If you want to see waveforms or debug:
```cmd
vsim alu_tb
```
Then in the ModelSim command prompt:
```
run -all
```

## Alternative: Using ModelSim Transcript Commands

If you want to run everything from ModelSim command line:

```cmd
vsim -c
```

Then in ModelSim:
```
vlog -sv alu.sv
vlog -sv alu_tb.sv
vsim alu_tb
run -all
quit -f
```

## Expected Output

The testbench will display:
- Test results for each operation
- PASS/FAIL status for each test case
- Final summary with total tests, passed, and failed counts

## Troubleshooting

### If you get SystemVerilog syntax errors:
- Make sure you're using `-sv` flag: `vlog -sv filename.sv`
- Older ModelSim versions might not support all SystemVerilog features

### If ModelSim is not in PATH:
- Navigate to ModelSim installation directory first
- Or use full path: `C:\altera\16.0\modelsim_ase\win32aloem\vsim.exe`

### Clean previous compilation:
```cmd
vdel -lib work -all
```

## Notes
- The `-c` flag runs ModelSim in command-line (non-GUI) mode
- The `-do` flag executes a DO file automatically
- `run -all` runs until `$finish` is encountered
- `quit -f` forces ModelSim to exit without confirmation

