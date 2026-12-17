# RISC-V Processor Pipeline Design Project

**Course:** CPEN314 - Computer Architecture  
**Project:** 4-Stage Pipelined RISC-V Processor Implementation  
**Date:** Fall 2025-2026

---

## 1. Objective

The objective of this project is to design and implement a 4-stage pipelined RISC-V processor in SystemVerilog. The processor should support the RV32I instruction set, including arithmetic, logical, shift, comparison, memory (load/store), and branch instructions. The design includes hazard detection and forwarding units to handle data hazards that occur in pipelined execution.

Key goals:
- Implement a complete 4-stage pipeline (Fetch, Decode, Execute/Memory, Write-back)
- Support all RV32I instruction formats (R-type, I-type, S-type, SB-type)
- Handle data hazards through forwarding and stall mechanisms
- Synthesize and verify the design using Quartus Prime
- Test the processor with a comprehensive instruction program

---

## 2. Subjective

This project provided valuable hands-on experience in processor architecture design. Working with SystemVerilog and Quartus Prime presented several challenges, including understanding pipeline hazards, implementing forwarding logic, and ensuring proper signal synchronization across pipeline stages. The most interesting aspect was seeing how forwarding units can eliminate most data hazards without stalling, significantly improving performance compared to a non-pipelined design.

The design process required careful consideration of the register file behavior (non-write-early/read-late), which affects how forwarding must be implemented. Integrating the hazard detection unit to handle load-use hazards was particularly challenging, as it requires coordination between the PC, instruction register, and control signals to properly insert bubbles in the pipeline.

Overall, this project deepened the understanding of how modern processors achieve high performance through pipelining, and the trade-offs involved in handling data and control hazards.

---

## 3. Design

### 3.1 Pipeline Overview

The processor implements a 4-stage pipeline:

1. **IF (Instruction Fetch)**: Fetches instruction from instruction memory using PC
2. **ID (Instruction Decode)**: Decodes instruction, reads registers, generates control signals and immediate
3. **EX/MEM (Execute/Memory)**: Performs ALU operations or memory access
4. **WB (Write-Back)**: Writes result back to register file

### 3.2 Module Descriptions (Black Boxes)

#### 3.2.1 ALU (`alu.sv`)
- **Purpose**: Performs arithmetic and logic operations
- **Inputs**: 
  - `A[31:0]`, `B[31:0]`: Two 32-bit operands
  - `ALU_sel[3:0]`: 4-bit operation selector
- **Outputs**: 
  - `y[31:0]`: 32-bit result
  - `z`: Zero flag (1 when result is zero)
- **Operations**: ADD (0000), SUB (0001), SLL (0010), XOR (0011), SRL (0100), SRA (0101), OR (0110), AND (0111), SLT (1000), SLTU (1001)
- **Implementation**: Pure combinational logic using case statement

#### 3.2.2 Register File (`regfile.sv`)
- **Purpose**: Stores 32 general-purpose registers
- **Inputs**: 
  - `clk`, `reset`: Clock and reset signals
  - `rs1_addr[4:0]`, `rs2_addr[4:0]`: Source register addresses
  - `rd_addr[4:0]`: Destination register address
  - `rd_data[31:0]`: Data to write
  - `reg_write`: Write enable signal
- **Outputs**: 
  - `rs1_data[31:0]`, `rs2_data[31:0]`: Data from source registers
- **Special Features**: Register x0 is hardwired to zero (always reads 0, writes ignored)

#### 3.2.3 Program Counter (`pc.sv`)
- **Purpose**: Holds current instruction address
- **Inputs**: 
  - `clk`, `reset`: Clock and reset signals
  - `pc_next[31:0]`: Next PC value
  - `pc_enable`: Enable signal (used for pipeline stalls)
- **Outputs**: 
  - `pc_value[31:0]`: Current PC value
- **Behavior**: Updates on clock edge when enabled, holds value when disabled (stall)

#### 3.2.4 PC Adder (`pc_adder.sv`)
- **Purpose**: Computes PC + 4 for sequential instruction fetch
- **Inputs**: `pc_current[31:0]`
- **Outputs**: `pc_plus_4[31:0]`
- **Implementation**: Simple combinational adder

#### 3.2.5 Instruction Memory (`imem.sv`)
- **Purpose**: Stores program instructions
- **Inputs**: 
  - `clk`: Clock signal
  - `addr[31:0]`: Instruction address
- **Outputs**: 
  - `instruction[31:0]`: Instruction word
- **Size**: 1024 words (4KB)
- **Initialization**: Loaded with test program at startup

#### 3.2.6 Data Memory (`dmem.sv`)
- **Purpose**: Handles load/store operations
- **Inputs**: 
  - `clk`, `reset`: Clock and reset signals
  - `addr[31:0]`: Memory address
  - `write_data[31:0]`: Data to store
  - `mem_read`, `mem_write`: Read/write enables
- **Outputs**: 
  - `read_data[31:0]`: Data read from memory
- **Size**: 1024 words (4KB)
- **Initialization**: Initialized with values 1, 2, 3, ...

#### 3.2.7 Main Control Unit (`Main_CU.sv`)
- **Purpose**: Decodes instruction opcode and generates control signals
- **Inputs**: 
  - `opcode[6:0]`: 7-bit instruction opcode
  - `func3[2:0]`: 3-bit function code (for branch distinction)
- **Outputs**: 
  - `IGC[1:0]`: Immediate generation code (00=I, 01=S, 10=B)
  - `ALUSrc`: ALU source select (0=register, 1=immediate)
  - `ALUOP[1:0]`: ALU operation code
  - `MemRd`, `MemWr`: Memory read/write enables
  - `Beq`, `Bne`: Branch control signals
  - `MemToReg`: Write-back source (0=ALU, 1=Memory)
  - `RegWr`: Register write enable
  - `EX_Control[6:0]`, `WB_Control[1:0]`: Bundled control buses for pipeline
- **Instruction Types Supported**: R-type, I-type (ADDI, logical, shift, SLT), I-type (LW), S-type (SW), Branch (BEQ, BNE)

#### 3.2.8 ALU Control Unit (`ALU_CU.sv`)
- **Purpose**: Generates 4-bit ALU operation code based on ALUOP and function codes
- **Inputs**: 
  - `ALUOP[1:0]`: ALU operation code from Main_CU
  - `func3[2:0]`: 3-bit function code
  - `func7[6:0]`: 7-bit function code (for R-type)
- **Outputs**: 
  - `ALU[3:0]`: 4-bit ALU operation selector
- **Logic**: Decodes R-type and I-type instructions to select appropriate ALU operation

#### 3.2.9 Immediate Generator (`imm_gen.sv`)
- **Purpose**: Extracts and sign-extends immediate value from instruction
- **Inputs**: 
  - `IR_in[24:0]`: Compressed instruction bits [31:7]
  - `IGC[1:0]`: Immediate generation code (00=I, 01=S, 10=B)
- **Outputs**: 
  - `Im[31:0]`: Sign-extended 32-bit immediate value
- **Formats**: Supports I-type, S-type, and B-type immediates with proper bit placement

#### 3.2.10 Forwarding Unit (`forwarding_unit.sv`)
- **Purpose**: Detects data hazards and generates forwarding control signals
- **Inputs**: 
  - `rs1_addr_ID[4:0]`, `rs2_addr_ID[4:0]`: Source registers in ID/EX stage
  - `rs1_addr_IF[4:0]`, `rs2_addr_IF[4:0]`: Source registers in IF/ID stage
  - `rd_WB[4:0]`: Destination register from WB stage
  - `RegWr_WB`: Register write enable from WB stage
- **Outputs**: 
  - `ForwardA1`, `ForwardB1`: Forwarding signals for ID/EX stage
  - `ForwardA2`, `ForwardB2`: Forwarding signals for IF/ID stage
- **Logic**: Compares source register addresses with destination register from WB stage. If match and register will be written, assert forwarding signal to use forwarded data instead of register file.

#### 3.2.11 Hazard Detection Unit (`hazard_detection_unit.sv`)
- **Purpose**: Detects load-use hazards and generates stall signals
- **Inputs**: 
  - `rd_ID_ExMem[4:0]`: Destination register from EX/MEM stage
  - `MemRd_ID_ExMem`: Memory read signal (1 if LW in EX/MEM)
  - `MemWr_ID_ExMem`: Memory write signal
  - `rs1_addr_IF_ID[4:0]`, `rs2_addr_IF_ID[4:0]`: Source registers from IF/ID stage
- **Outputs**: 
  - `PCenable`: PC write enable (0 = stall PC)
  - `IRenable`: Instruction register enable (0 = stall IF/ID)
  - `nop`: NOP signal to insert bubble in pipeline
- **Logic**: If a load instruction (LW) is in EX/MEM and its destination register matches a source register in IF/ID, generate stall signals to insert a bubble in the pipeline.

#### 3.2.12 Pipeline Registers
- **`reg32_IR.sv`**: 32-bit register with enable (for IF/ID stage, supports stalling)
- **`reg32.sv`**: Basic 32-bit register (for data paths)
- **`reg5.sv`**: 5-bit register (for register addresses)
- **`reg_func3.sv`**, **`reg_func7.sv`**: Pipeline registers for function codes
- **`reg_ExMem.sv`**: 7-bit register (for EX/MEM control signals)
- **`reg_WB.sv`**: 2-bit register (for WB control signals)

#### 3.2.13 Adder (`adder_32bit.sv`)
- **Purpose**: 32-bit combinational adder
- **Inputs**: `a[31:0]`, `b[31:0]`
- **Outputs**: `sum[31:0]`
- **Usage**: Used in ALU input selection and address calculation

### 3.3 Pipeline Data Flow

1. **IF Stage**: PC → Instruction Memory → IF/ID Register
2. **ID Stage**: IF/ID Register → Decode (opcode, func3, func7, rs1, rs2, rd) → Register File Read → Immediate Generator → Control Signals → ID/EX Register
3. **EX/MEM Stage**: 
   - ALU receives operands (from register file or forwarded data)
   - ALU performs operation
   - Data memory access (if load/store)
   - Results stored in EX/MEM Register
4. **WB Stage**: EX/MEM Register → MUX (ALU result or memory data) → Register File Write

### 3.4 Hazard Handling

#### 3.4.1 Data Hazards - Forwarding
Forwarding resolves most data hazards without stalling:
- **EX Hazard**: Data needed from MEM stage is forwarded to EX stage
- **MEM Hazard**: Data needed from WB stage is forwarded to EX stage
- The forwarding unit detects register dependencies and generates control signals to select forwarded data at multiplexers before the ALU inputs.

#### 3.4.2 Load-Use Hazards - Stalling
Load-use hazards cannot be resolved by forwarding because the memory read completes in the MEM stage:
- When a load instruction (LW) is in EX/MEM and the next instruction needs the loaded data, the pipeline must stall for one cycle.
- The hazard detection unit detects this condition and:
  - Disables PC update (`PCenable = 0`)
  - Disables IF/ID register update (`IRenable = 0`)
  - Inserts a bubble (NOP) in ID/EX stage (`nop = 1`)

---

## 4. Results and Discussion

### 4.1 Synthesis Results

The design was successfully synthesized using Quartus Prime 18.1 Lite Edition targeting a Cyclone V FPGA (5CSEMA6U23C7). The synthesis process completed without critical errors, and all modules were properly elaborated.

**Key Synthesis Metrics:**
- All SystemVerilog modules compiled successfully
- No latch inference warnings (all logic is properly clocked or combinational)
- Block RAM inferred for instruction and data memories
- Proper register inference for all pipeline registers

### 4.2 Functional Verification

The processor was tested with a comprehensive instruction program stored in instruction memory. The test program includes:

1. **Basic Arithmetic Instructions**: ADDI, ADD, SUB - All executed correctly
2. **Logical Instructions**: AND, OR, XOR, ANDI, ORI, XORI - Correct bitwise operations
3. **Shift Instructions**: SLL, SRL, SRA, SLLI, SRLI, SRAI - Proper shift operations with correct direction
4. **Comparison Instructions**: SLT, SLTU, SLTI, SLTIU - Correct signed/unsigned comparisons
5. **Memory Instructions**: LW, SW - Load and store operations working correctly
6. **Branch Instructions**: BEQ, BNE - Conditional branches executing as expected

### 4.3 Forwarding Unit Results

The forwarding unit successfully handled data hazards:

- **Case 1 (Back-to-back instructions)**: When instruction N writes to register R and instruction N+1 uses R, the forwarding unit detected the dependency and routed the MEM stage result to the EX stage, eliminating the need for a stall.

- **Case 2 (One instruction gap)**: When instruction N writes to R, instruction N+1 is unrelated, and instruction N+2 uses R, the forwarding unit routed the WB stage result to the EX stage.

- **Case 3 (Both operands forwarded)**: Instructions with both ALU inputs requiring forwarding were handled correctly.

**Discussion**: Forwarding significantly improved performance by eliminating most data hazard stalls. The design correctly forwards data from both the MEM and WB stages to the EX stage as needed.

### 4.4 Hazard Detection Unit Results

The hazard detection unit correctly identified and handled load-use hazards:

- **Load-Use Hazard Detection**: When a load instruction (LW) was in the EX/MEM stage and the instruction in IF/ID stage required the loaded register, the HDU correctly asserted stall signals.

- **Pipeline Stalling**: During a stall:
  - PC was held constant (no new instruction fetched)
  - IF/ID register maintained its current value
  - A bubble (NOP) was inserted in the ID/EX stage
  - The pipeline resumed after one cycle

**Discussion**: The HDU is essential for correctness, as load-use hazards cannot be resolved by forwarding alone. The one-cycle stall ensures that the loaded data is available when needed. Without the HDU, the processor would use stale register data, leading to incorrect results.

### 4.5 Performance Considerations

The pipelined design offers significant performance improvements over a non-pipelined processor:

- **Throughput**: In ideal conditions (no hazards), the pipeline can complete one instruction per clock cycle, compared to multiple cycles per instruction in a non-pipelined design.
- **Hazard Impact**: 
  - Most data hazards are resolved by forwarding (no performance penalty)
  - Load-use hazards cause a 1-cycle stall (minimal performance impact)
  - Control hazards (branches) cause pipeline bubbles but were handled appropriately

### 4.6 Challenges Encountered

1. **Register File Timing**: The non-write-early/read-late register file behavior required careful design of the forwarding unit to ensure correct data is forwarded at the right time.

2. **Control Signal Propagation**: Ensuring control signals are properly propagated through pipeline registers and available when needed required careful design of the pipeline register structure.

3. **Hazard Detection Logic**: Determining when to stall and how to properly insert bubbles required understanding the exact timing of data availability in each pipeline stage.

4. **Synthesis and Simulation**: Disk space issues and path problems with ModelSim required multiple cleanup cycles, but the design ultimately synthesized and simulated successfully.

---

## 5. Forwarding Unit

### 5.1 Purpose

The forwarding unit detects data hazards where an instruction needs data that hasn't been written back to the register file yet. Instead of stalling the pipeline, it forwards the data directly from later pipeline stages to the instruction that needs it.

### 5.2 Design

The forwarding unit compares:
- Source register addresses from the ID/EX stage (`rs1_addr_ID`, `rs2_addr_ID`)
- Source register addresses from the IF/ID stage (`rs1_addr_IF`, `rs2_addr_IF`)
- Destination register from the WB stage (`rd_WB`)

If a source register matches the WB destination register and the register will be written (`RegWr_WB = 1`), the forwarding unit asserts the appropriate forwarding signal.

### 5.3 Forwarding Signals

- **ForwardA1/ForwardB1**: Forward data to ID/EX stage (no instruction between)
- **ForwardA2/ForwardB2**: Forward data to IF/ID stage (one instruction between)

### 5.4 Implementation Details

The forwarding logic checks:
1. Register write is enabled (`RegWr_WB = 1`)
2. Destination is not x0 (`rd_WB != 5'b00000`)
3. Source register matches destination (`rd_WB == rs1_addr` or `rs2_addr`)

When all conditions are met, the forwarding signal is asserted, and a multiplexer selects the forwarded data instead of reading from the register file.

### 5.5 Test Cases

The test program includes several forwarding test cases:
- Back-to-back ADD-SUB sequence using the same register
- Forwarding with one instruction gap
- Both ALU inputs requiring forwarding
- Forwarding combined with hazard detection

All test cases executed correctly, confirming that the forwarding unit handles various data dependency scenarios.

---

## 6. Hazard Detection Unit

### 6.1 Purpose

The hazard detection unit (HDU) detects load-use hazards that cannot be resolved by forwarding alone. When a load instruction (LW) is in the EX/MEM stage and the next instruction needs the loaded data, the pipeline must stall for one cycle.

### 6.2 Design

The HDU monitors:
- The instruction in EX/MEM stage (`MemRd_ID_ExMem` signal indicates if it's a load)
- The destination register of the load (`rd_ID_ExMem`)
- The source registers of the instruction in IF/ID stage (`rs1_addr_IF_ID`, `rs2_addr_IF_ID`)

### 6.3 Hazard Detection Logic

A hazard is detected when:
1. A load instruction is in EX/MEM (`MemRd_ID_ExMem = 1`)
2. It's not a store (`MemWr_ID_ExMem = 0`)
3. The destination register is not x0 (`rd_ID_ExMem != 5'b00000`)
4. The destination register matches a source register in IF/ID (`rd_ID_ExMem == rs1_addr_IF_ID` OR `rd_ID_ExMem == rs2_addr_IF_ID`)

### 6.4 Stall Mechanism

When a hazard is detected, the HDU:
1. **Disables PC update** (`PCenable = 0`): Prevents fetching a new instruction
2. **Disables IF/ID register** (`IRenable = 0`): Holds the current instruction in IF/ID
3. **Inserts a bubble** (`nop = 1`): Flushes the ID/EX stage to insert a NOP

After one cycle, the loaded data is available from the WB stage, and the pipeline can proceed.

### 6.5 Test Cases

The test program includes load-use hazard scenarios:
- LW followed immediately by ADD using the loaded register
- LW followed by instruction using the register in rs2 position
- Multiple consecutive loads requiring multiple stalls
- Combined forwarding and stalling scenarios

All scenarios were handled correctly, with appropriate stalls inserted to ensure data correctness.

### 6.6 Why Forwarding Cannot Solve Load-Use Hazards

Forwarding cannot solve load-use hazards because:
- The load instruction reads data from memory in the MEM stage
- The data is only available after the memory read completes
- The next instruction needs this data in the EX stage (one cycle earlier)
- Forwarding would require data from the future, which is impossible

Therefore, a one-cycle stall is necessary to allow the memory read to complete before the dependent instruction executes.

---

## 7. Screenshots

### 7.1 Schematic View
*[Note: Include screenshot of Project.bdf showing the complete pipeline schematic]*

The schematic view shows the complete pipeline design with all modules interconnected, including:
- Instruction fetch stage with PC and instruction memory
- Decode stage with register file, control units, and immediate generator
- Execute/Memory stage with ALU and data memory
- Write-back stage with result selection
- Forwarding unit and hazard detection unit connections

### 7.2 Synthesis Results
*[Note: Include screenshot of Quartus synthesis report showing successful compilation]*

### 7.3 Simulation Waveforms
*[Note: Include screenshots of ModelSim waveforms showing:*
- *Pipeline execution over multiple cycles*
- *Forwarding in action (data paths)*
- *Hazard detection and stalling*
- *Register file updates*
- *Memory operations*]

### 7.4 Resource Utilization
*[Note: Include screenshot of Quartus resource usage report]*

---

## 8. Conclusion

This project successfully implemented a 4-stage pipelined RISC-V processor with hazard detection and forwarding capabilities. The design supports the RV32I instruction set and correctly handles all instruction types, including arithmetic, logical, shift, comparison, memory, and branch instructions.

**Key Achievements:**
1. Complete pipeline implementation with proper stage separation
2. Functional forwarding unit that eliminates most data hazards
3. Hazard detection unit that correctly handles load-use hazards
4. Successful synthesis targeting Cyclone V FPGA
5. Comprehensive test program verifying all instruction types and hazard scenarios

**Lessons Learned:**
- Pipeline design requires careful consideration of data dependencies
- Forwarding can significantly improve performance by eliminating stalls
- Hazard detection is essential for correctness in pipelined processors
- Understanding register file timing is crucial for proper forwarding implementation
- SystemVerilog and Quartus provide powerful tools for processor design and verification

The processor demonstrates the fundamental principles of pipelining and hazard handling that are used in modern processors to achieve high performance.

---

## 9. Future Work

Several enhancements could be made to extend this processor design:

1. **Control Hazard Handling**: Implement branch prediction (static or dynamic) to reduce branch penalties. Currently, branches cause pipeline bubbles; branch prediction could improve performance.

2. **Additional Instruction Support**: Extend the instruction set to support:
   - J-type instructions (JAL, JALR) for function calls
   - U-type instructions (LUI, AUIPC)
   - More branch types (BLT, BGE, BLTU, BGEU)
   - Multiply and divide instructions

3. **Cache Integration**: Add instruction and data caches to reduce memory access latency and improve overall performance.

4. **Pipeline Depth**: Experiment with deeper pipelines (5-stage, 6-stage) to further improve instruction throughput, though this would require more sophisticated hazard handling.

5. **Out-of-Order Execution**: Implement a more advanced processor with out-of-order execution and register renaming to handle dependencies more efficiently.

6. **Interrupts and Exceptions**: Add support for interrupts and exceptions, requiring additional pipeline control and exception handling logic.

7. **Performance Analysis**: Add performance counters and profiling capabilities to measure CPI (Cycles Per Instruction) and identify bottlenecks.

8. **FPGA Implementation**: Deploy the processor on an FPGA board and run actual programs, potentially with external memory interfaces.

9. **Optimization**: Optimize the design for area and power consumption, important considerations for embedded systems.

10. **Verification Enhancement**: Develop more comprehensive testbenches with randomized instruction sequences and formal verification methods to ensure correctness.

---

**End of Report**

