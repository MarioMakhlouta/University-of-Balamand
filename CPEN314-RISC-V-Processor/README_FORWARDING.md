# Forwarding Unit for RISC-V Pipeline

## Overview

The forwarding unit handles data hazards in the 4-stage pipeline by forwarding data from later pipeline stages to the Execute stage, eliminating the need for pipeline stalls in most cases.

## Pipeline Stages

```
IF (Instruction Fetch) -> ID (Decode) -> EX/MEM (Execute/Memory) -> WB (Write-Back)
```

## Files

1. **forwarding_unit.sv** - Main forwarding control logic
2. **forwarding_mux.sv** - Multiplexer for selecting forwarded data
3. **forwarding_integration_example.sv** - Example integration in pipeline

## Forwarding Unit Interface

### Inputs
- `rs1_addr[4:0]` - Source register 1 from ID/EX stage
- `rs2_addr[4:0]` - Source register 2 from ID/EX stage
- `rd_MEM[4:0]` - Destination register from EX/MEM stage
- `RegWr_MEM` - Register write enable from MEM stage
- `rd_WB[4:0]` - Destination register from MEM/WB stage
- `RegWr_WB` - Register write enable from WB stage (WB_Control[1])

### Outputs
- `ForwardA[1:0]` - Forwarding control for ALU input A (rs1)
- `ForwardB[1:0]` - Forwarding control for ALU input B (rs2)

### Forwarding Control Encoding
- `00` - Use register file data (no forwarding)
- `01` - Forward from MEM stage (EX hazard)
- `10` - Forward from WB stage (MEM hazard)

## Forwarding Cases

### Case 1: EX Hazard (Forward from MEM)
```
ADD x1, x2, x3    (in MEM stage, writes x1)
SUB x4, x1, x1    (in EX stage, reads x1)
```
- `ForwardA = 01` (forward from MEM)
- `ForwardB = 01` (forward from MEM)

### Case 2: MEM Hazard (Forward from WB)
```
ADD x1, x2, x3    (in WB stage, writes x1)
SUB x4, x1, x5    (in EX stage, reads x1)
```
- `ForwardA = 10` (forward from WB)
- `ForwardB = 00` (use register file for x5)

## Integration Steps

### 1. Add Forwarding Unit to Pipeline

```systemverilog
forwarding_unit fwd_unit (
    .rs1_addr(ID_EX_rs1),
    .rs2_addr(ID_EX_rs2),
    .rd_MEM(EX_MEM_rd),
    .RegWr_MEM(EX_MEM_RegWr),  // From EX/MEM control
    .rd_WB(MEM_WB_rd),
    .RegWr_WB(MEM_WB_RegWr),   // From WB_Control[1]
    .ForwardA(ForwardA),
    .ForwardB(ForwardB)
);
```

### 2. Add Forwarding MUXes for ALU Inputs

```systemverilog
// For ALU input A (rs1)
forwarding_mux mux_A (
    .regfile_data(ID_EX_rs1_data),
    .mem_stage_data(EX_MEM_ALU_result),
    .wb_stage_data(MEM_WB_write_data),
    .forward_sel(ForwardA),
    .alu_input(ALU_input_A)
);

// For ALU input B (rs2)
forwarding_mux mux_B (
    .regfile_data(ID_EX_rs2_data),
    .mem_stage_data(EX_MEM_ALU_result),
    .wb_stage_data(MEM_WB_write_data),
    .forward_sel(ForwardB),
    .alu_input(ALU_input_B)
);
```

### 3. Connect Write-Back Data

The WB stage data must account for MemToReg (LW instructions):

```systemverilog
assign MEM_WB_write_data = MEM_WB_MemToReg ? MEM_WB_Mem_data : MEM_WB_ALU_result;
```

### 4. Required Pipeline Registers

You need to pass through the pipeline:
- **ID/EX**: `rs1_addr`, `rs2_addr`, `rs1_data`, `rs2_data`
- **EX/MEM**: `rd`, `ALU_result`, `RegWr` (from control)
- **MEM/WB**: `rd`, `ALU_result`, `Mem_data`, `RegWr` (WB_Control[1]), `MemToReg` (WB_Control[0])

## Important Notes

1. **Register x0**: The forwarding unit checks `rd != 0` because x0 is hardwired to zero and cannot be written.

2. **Priority**: MEM stage forwarding has priority over WB stage forwarding (if both write to same register, forward from MEM).

3. **Load-Use Hazard**: Forwarding cannot handle load-use hazards (LW followed immediately by instruction using loaded data). These require pipeline stalls.

4. **Register File Timing**: This forwarding unit assumes standard synchronous register file (NOT write early, read late).

## Example: Handling Your Cases

### Case 1: ADD followed by SUB (both use same register)
```
ADD x1, x2, x3    (MEM stage)
SUB x4, x1, x1    (EX stage)
```
- Both `rs1` and `rs2` of SUB need x1
- Forward from MEM stage: `ForwardA = 01`, `ForwardB = 01`

### Case 2: ADD followed by SUB (different registers)
```
ADD x1, x2, x3    (WB stage)
SUB x4, x1, x5    (EX stage)
```
- Only `rs1` of SUB needs x1
- Forward from WB stage: `ForwardA = 10`, `ForwardB = 00`

## Testing

To test the forwarding unit:
1. Create test cases with data hazards
2. Verify ForwardA and ForwardB signals
3. Check that ALU receives correct forwarded data
4. Verify no incorrect data is used

## Limitations

- **Load-Use Hazards**: Cannot forward from LW instruction (data not ready until end of MEM stage)
- **Branch Hazards**: Does not handle control hazards (requires separate branch prediction/stall logic)
- **Store Instructions**: SW instructions don't need forwarding (they don't write registers)

