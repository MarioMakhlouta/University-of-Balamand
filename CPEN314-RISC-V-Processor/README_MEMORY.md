# Memory and PC Modules for RISC-V Processor Pipeline

This document describes the Program Counter (PC), Instruction Memory (IM), and Data Memory (DM) modules.

## Created Modules

### 1. Program Counter (PC) - `pc.sv`
- **Purpose**: Holds the current instruction address
- **Features**:
  - 32-bit register
  - Increments by 4 or branches
  - Reset capability
  - Enable signal for pipeline stalls
- **Usage**: Connect `pc_next` from PC adder or branch unit

### 2. PC Adder - `pc_adder.sv`
- **Purpose**: Computes PC + 4 for sequential instruction fetching
- **Features**: Simple combinational adder
- **Usage**: Connect between PC and instruction memory

### 3. Instruction Memory (IM) - `imem.sv`
- **Purpose**: Read-only memory for storing instructions
- **Features**:
  - 1024 words (4KB) by default
  - Synchronous read (block RAM inference)
  - Word-aligned addressing
  - Initialize with NOPs or your program
- **Usage**: Load instructions in `initial` block

### 4. Data Memory (DM) - `dmem.sv`
- **Purpose**: Read/Write memory for load/store operations
- **Features**:
  - 1024 words (4KB) by default
  - Synchronous read/write (block RAM inference)
  - Word-aligned addressing
- **Usage**: Connect to pipeline for LW/SW instructions

## Design Options

### Option 1: Use SystemVerilog Arrays (Current Implementation)
**Pros:**
- Simple and easy to understand
- Good for simulation
- Quartus will infer block RAM automatically
- No IP core licensing needed

**Cons:**
- Less control over memory implementation
- May use more resources than optimized IP cores

**Best for:** Course projects, initial development, small programs

### Option 2: Use Quartus IP Cores (LPM_ROM/LPM_RAM)
**Pros:**
- Optimized for FPGA resources
- Better control over memory configuration
- Can use true dual-port RAM
- More predictable synthesis results

**Cons:**
- Requires IP core instantiation
- More complex setup
- May require additional configuration files

**Best for:** Production designs, larger memory requirements, resource-constrained designs

## How to Use Quartus IP Cores (Optional)

### For Instruction Memory (LPM_ROM):
1. Tools → IP Catalog
2. Search for "LPM_ROM"
3. Configure:
   - Memory type: Single Port ROM
   - Data width: 32 bits
   - Word count: 1024 (or your size)
   - Initialize from file (if needed)
4. Generate and instantiate in your design

### For Data Memory (LPM_RAM):
1. Tools → IP Catalog
2. Search for "LPM_RAM_DQ"
3. Configure:
   - Memory type: Single Port RAM
   - Data width: 32 bits
   - Word count: 1024 (or your size)
   - Enable separate read/write clocks if needed
4. Generate and instantiate in your design

## Integration with Pipeline

### PC Integration:
```
PC → PC_Adder → IM (address) → Instruction
  ↑       ↓
  └───────┘ (sequential)
  
For branching:
Branch MUX selects between PC+4 and branch target
```

### Memory Integration:
```
IM (Instruction Memory):
  PC → IM.addr → IM.instruction → Pipeline

DM (Data Memory):
  ALU Result → DM.addr
  Reg[rs2] → DM.write_data
  Control.MemRd → DM.mem_read
  Control.MemWr → DM.mem_write
  DM.read_data → Pipeline (for LW)
```

## Memory Address Space

Typical RISC-V address space:
- **0x00000000 - 0x00000FFF**: Instruction Memory (4KB)
- **0x00001000 - 0x00001FFF**: Data Memory (4KB)
- Adjust sizes as needed for your project

## Initialization

### Loading Instructions:
Edit `imem.sv` initial block to load your program:
```systemverilog
memory[0] = 32'h00100093;   // ADDI x1, x0, 1
memory[1] = 32'h00200113;   // ADDI x2, x0, 2
memory[2] = 32'h002081B3;   // ADD x3, x1, x2
```

### Loading Data:
Edit `dmem.sv` initial block to pre-load data:
```systemverilog
memory[0] = 32'd100;   // Initialize memory[0] with 100
memory[1] = 32'd200;   // Initialize memory[1] with 200
```

## Recommendations

For your CPEN314 project:
1. **Start with SystemVerilog arrays** (current implementation)
   - Easier to debug and test
   - Good for small programs
   - Quartus will optimize automatically

2. **Switch to IP cores if needed**:
   - If you need larger memory
   - If you want dual-port access
   - If synthesis shows timing issues

3. **Memory size**: 4KB (1024 words) is usually sufficient for course projects

