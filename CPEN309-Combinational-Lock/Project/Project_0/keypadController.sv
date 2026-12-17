module keypadController (
    input logic clk,
    input logic rst,
    input logic y,           
    input logic [7:0] key_char,      // From keypad_scanner

    output logic [3:0] data_out,     // 4-bit digit to write into buffer
    output logic [2:0] index,        // Which 4-bit segment in 32-bit buffer
    output logic write_en,           // Enable writing to the buffer
    output logic clear_all,  
	 output logic write_en_debug,	 // Clear the buffer
    output logic locked,             // Lock input after '#' is pressed
    output logic [2:0] pointer,      // Current writing index
    output logic backspace_flag      // Flag for backspace operation
);

    typedef enum logic [2:0] {
        IDLE,
        WAIT_INPUT,
        STORE,
        DELETE,
        CLEAR,
        LOCK
    } state_t;

    state_t state, next_state;
    logic [2:0] ptr;
	 assign write_en_debug = write_en;

    // FSM: state register
    always_ff @(posedge clk, negedge rst) begin
        if (!rst)
            state <= IDLE;
        else
            state <= next_state;
    end

    // FSM: next state logic
    always_comb begin
        next_state = state;
        case (state)
            IDLE:
                if (y)
                    next_state = WAIT_INPUT;
            WAIT_INPUT: begin
                if (key_char == "D") next_state = DELETE;
                else if (key_char == "C") next_state = CLEAR;
                else if (key_char == "#") next_state = LOCK;
                else if (key_char >= "0" && key_char <= "9" && ptr < 8 && !locked)
                    next_state = STORE;
                else
                    next_state = WAIT_INPUT;
            end
            STORE:  next_state = WAIT_INPUT;
            DELETE: next_state = WAIT_INPUT;
            CLEAR:  next_state = WAIT_INPUT;
            LOCK:   next_state = LOCK;
        endcase
    end

    // FSM: output logic
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            ptr <= 0;
            data_out <= 4'd0;
            write_en <= 0;
            clear_all <= 0;
            locked <= 0;
            backspace_flag <= 0;
        end else begin
            write_en <= 0;
            clear_all <= 0;
            backspace_flag <= 0;

            case (state)
                STORE: begin
                    data_out <= key_char - "0"; // Convert ASCII to binary
                    index <= ptr;
                    write_en <= 1;
                    ptr <= ptr + 1;
                end
                DELETE: begin
                    if (ptr > 0) begin
                        ptr <= ptr - 1;
                        index <= ptr - 1;
                        data_out <= 4'd0;   // Clear the last digit
                        write_en <= 1;
                        backspace_flag <= 1; // Activate backspace flag
                    end
                end
                CLEAR: begin
                    clear_all <= 1;
                    ptr <= 0;
                end
                LOCK: begin
                    locked <= 1;
                end
            endcase
        end
    end

    assign pointer = ptr;
endmodule 