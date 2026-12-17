module keypadSystem (
    input logic clk,                 // 50 MHz clock
    input logic rst,                 // Synchronous reset
    input logic [3:0] col,           // Keypad column input
    output logic [3:0] row,          // Keypad row output
    output logic correct_password,  
	 output logic key_detected_LED,
    output logic wrong_password,     // High if the password is wrong
    output logic backspace_flag,     // High if backspace was pressed
    output logic locked_flag,        // High if the password is locked
    output logic debouncing_flag,     // High if debouncing is active
	 output logic [3:0] key_debug
);

    // Internal signals
    logic tick_20ms;
    logic key_valid, debounced_key;
    logic [7:0] key_char;
    logic st_deb, y_deb;

    // For counter-debouncer
    logic debounced_tick;

    // FSM <-> Buffer connections
    logic [3:0] data_out;
    logic [2:0] index, pointer;
    logic write_en, clear_all, locked;
    logic [31:0] buffer_out; // Internal, no longer an output

    // Instantiate clock divider (generates tick every 2ms)
    clockDivider clk_div (
        .clk(clk),
        .rstN(rst),
        .tick_20ms(tick_20ms)
    );

    // Instantiate keypad scanner
    keypadScanner scanner (
        .clk(tick_20ms),
        .rst(rst),
        .row(row),
        .col(col),
        .key_valid(key_valid),
        .key_char(key_char)
    );

    // Instantiate counter for debouncer
    counter c1 (
        .clk(tick_20ms),
        .rstN(rst),
        .st(st_deb),
        .y(debounced_tick)
    );

    // Instantiate debouncer
    debouncer deb (
        .pressed(key_valid),
        .ctr(debounced_tick),
        .clk(tick_20ms),
        .rstN(rst),
        .y(y_deb),
        .st(st_deb)
    );

    // Output the debouncing status
    assign debouncing_flag = st_deb;

    // Instantiate controller (FSM)
    keypadController controller (
        .clk(tick_20ms),
        .rst(rst),
        .y(y_deb),
        .key_char(key_char),
        .data_out(data_out),
        .index(index),
        .write_en(write_en),
        .clear_all(clear_all),
        .locked(locked),
        .pointer(pointer),
        .backspace_flag(backspace_flag)
    );

    // Instantiate buffer
    pssword_buffer buffer_inst (
        .clk(tick_20ms),
        .rst(rst),
        .data_in(data_out),
        .index(index),
        .write_en(write_en),
        .clear_all(clear_all),
        .buffer_out(buffer_out)
    );

    // Password check logic
    assign correct_password = (buffer_out == 32'h1234);  // Example password
    assign wrong_password = (buffer_out != 32'h1234) && locked;
    assign locked_flag = locked;
	 assign key_detected_LED = key_valid;
	 
	 // Debug output for pressed key (to LEDR[9:6])
    assign key_debug = data_out;

endmodule
