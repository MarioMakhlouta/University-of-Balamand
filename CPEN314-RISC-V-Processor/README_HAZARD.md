# Hazard Detection Unit for RISC-V Pipeline

## Overview

The hazard detection unit detects **load-use hazards** that require pipeline stalls. Load-use hazards occur when a load word (LW) instruction is immediately followed by an instruction that uses the loaded data.

## Load-Use Hazard Problem

```
LW x1, 0(x2)    (in EX/MEM stage, reading from memory)
ADD x3, x1, x4  (in ID stage, needs x1 in next cycle)
```

**Problem**: The data from memory is only available at the **end** of the MEM stage, but the ADD instruction needs it in the EX stage. Forwarding cannot help because the data isn't ready yet.

**Solution**: Insert a **pipeline bubble** (stall) for one cycle.

## Pipeline Stages

```
IF (Instruction Fetch) -> ID (Decode) -> EX/MEM (Execute/Memory) -> WB (Write-Back)
```

## Hazard Detection Unit Interface

### Inputs
- `rd_MEM[4:0]` - Destination register from EX/MEM stage (LW destination)
- `MemRd_MEM` - Memory read signal from EX/MEM stage (1 if LW instruction)
- `rs1_addr_ID[4:0]` - Source register 1 from ID stage
- `rs2_addr_ID[4:0]` - Source register 2 from ID stage

### Outputs
- `Stall` - Pipeline stall signal (1 = stall required)
- `PCWrite` - PC write enable (0 when stalling)
- `IF_IDWrite` - IF/ID register write enable (0 when stalling)
- `ID_EX_Flush` - ID/EX register flush signal (1 to insert bubble)

## Hazard Detection Logic

A hazard is detected when:
1. Instruction in EX/MEM is a load (`MemRd_MEM = 1`)
2. Load destination matches ID stage source register (`rd_MEM == rs1_addr_ID` OR `rd_MEM == rs2_addr_ID`)
3. Destination is not x0 (`rd_MEM != 0`)

## Stall Behavior

When `Stall = 1`:
- **PC**: Does not update (holds current instruction address)
- **IF/ID**: Does not update (holds current instruction)
- **ID/EX**: Flushed/cleared (inserts NOP/bubble)
- **EX/MEM**: Continues normally (LW completes)

## Integration Steps

### 1. Add Hazard Detection Unit

```systemverilog
hazard_detection_unit hazard_unit (
    .rd_MEM(EX_MEM_rd),
    .MemRd_MEM(EX_MEM_MemRd),        // From EX/MEM control
    .rs1_addr_ID(rs1_addr_ID),       // From instruction decode
    .rs2_addr_ID(rs2_addr_ID),       // From instruction decode
    .Stall(Stall),
    .PCWrite(PCWrite),
    .IF_IDWrite(IF_IDWrite),
    .ID_EX_Flush(ID_EX_Flush)
);
```

### 2. Control PC Update

```systemverilog
pc pc_module (
    .clk(clk),
    .reset(reset),
    .pc_next(PC_next),
    .pc_enable(PCWrite),    // Controlled by hazard unit
    .pc_value(PC_value)
);
```

### 3. Control IF/ID Register

```systemverilog
always_ff @(posedge clk) begin
    if (reset) begin
        IF_ID_instruction <= 32'h00000013;  // NOP
        IF_ID_PC_plus_4 <= 32'd0;
    end else if (IF_IDWrite) begin  // Controlled by hazard unit
        IF_ID_instruction <= instruction_from_imem;
        IF_ID_PC_plus_4 <= PC_value + 32'd4;
    end
    // If IF_IDWrite = 0, register holds previous value (stall)
end
```

### 4. Insert Bubble in ID/EX Register

```systemverilog
always_ff @(posedge clk) begin
    if (reset || ID_EX_Flush) begin  // Flush on hazard
        // Insert NOP: Clear all control signals
        ID_EX_rs1 <= 5'b00000;
        ID_EX_rs2 <= 5'b00000;
        ID_EX_control <= 7'b0000000;  // All control off
        ID_EX_ALUOP <= 2'b00;
        ID_EX_ALUSrc <= 1'b0;
        // ... clear all ID/EX signals
    end else begin
        // Normal pipeline propagation
        ID_EX_rs1 <= rs1_addr_ID;
        ID_EX_rs2 <= rs2_addr_ID;
        ID_EX_control <= control_from_main_cu;
        // ... propagate all ID/EX signals
    end
end
```

## Example: Load-Use Hazard Timeline

### Cycle 1: Hazard Detected
```
IF:  ADD x3, x1, x4  (entering IF)
ID:  ADD x3, x1, x4  (decoding, needs x1)
EX:  LW x1, 0(x2)    (executing, will read from memory)
MEM: Previous instruction
WB:  Previous instruction

Hazard detected: EX/MEM is LW, ID needs x1
Stall = 1
```

### Cycle 2: Pipeline Stalled
```
IF:  ADD x3, x1, x4  (STALLED - PC not updated)
ID:  ADD x3, x1, x4  (STALLED - IF/ID not updated)
EX:  NOP (BUBBLE)    (ID/EX flushed)
MEM: LW x1, 0(x2)    (reading from memory, data ready at end of cycle)
WB:  Previous instruction

Stall = 1 (still stalling)
```

### Cycle 3: Normal Operation Resumes
```
IF:  Next instruction (PC updated)
ID:  ADD x3, x1, x4  (now can forward from WB)
EX:  ADD x3, x1, x4  (executing with forwarded data)
MEM: LW x1, 0(x2)    (data now in WB stage)
WB:  LW result

Stall = 0 (hazard resolved)
Forwarding from WB can now provide data
```

## Interaction with Forwarding Unit

The hazard detection unit works **together** with the forwarding unit:

1. **Hazard Detection**: Detects load-use hazards that require stalls
2. **Forwarding Unit**: Handles other data hazards without stalls

**Priority**: Hazard detection takes precedence. If a stall is needed, forwarding signals are ignored during the stall.

## Important Notes

1. **Only for Load-Use**: This unit only detects load-use hazards. Other data hazards are handled by forwarding.

2. **One Cycle Stall**: Load-use hazards require exactly one cycle stall.

3. **x0 Register**: No hazard for x0 (hardwired to zero, cannot be loaded).

4. **Control Signals**: Make sure `MemRd_MEM` comes from the EX/MEM pipeline register, not from the Main_CU directly.

5. **NOP Instruction**: Use `32'h00000013` (ADDI x0, x0, 0) as NOP when flushing ID/EX.

## Testing

Test cases for hazard detection:
1. `LW x1, 0(x2); ADD x3, x1, x4` - Hazard detected
2. `LW x1, 0(x2); ADD x3, x5, x6` - No hazard (x1 not used)
3. `ADD x1, x2, x3; ADD x4, x1, x5` - No hazard (forwarding handles it)
4. `LW x0, 0(x2); ADD x3, x0, x4` - No hazard (x0 cannot be loaded)

## Limitations

- Only handles load-use hazards
- Does not handle control hazards (branches)
- Does not handle structural hazards (if any exist)
- Assumes single-cycle memory access

