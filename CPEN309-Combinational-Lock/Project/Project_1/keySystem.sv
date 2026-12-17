module keySystem(
    input logic clk,
    input logic rst,
    input logic [3:0] row_in,
    input logic [3:0] col_in,
    output logic [3:0] row_out,
    output logic pwd_match_flag,
    output logic error_flag,
    output logic lock_flag
);
    logic tick, valid, debounced;
    logic [7:0] ascii;
    logic [3:0] data;
    logic [2:0] index;
    logic we, clr;
    logic [31:0] pwd;

	 clockDivider clkdiv(.clk(clk), .rst(rst), .tick(tick));
		
    cycleSelectorF rowsel(.clk(tick), .rst(rst), .active_row(row_out));
	 
    keyScanner scanner(.row(row_out), .col(col_in), .key_ascii(ascii), .key_valid(valid));
	 
     debouncer db (
        .clk(clk_scan),
        .rstN(rstn),
        .row(row_out),
		  .press_raw(raw_b)
    );
	 
    keyController controller(.clk(clk), .rst(rst), .valid_press(debounced), .ascii_in(ascii),
                      .data_out(data), .write_index(index), .write_enable(we), .clear_all(clr), .lock_flag(lock_flag));
							 
    passwordbuffer buffer(.clk(clk), .rst(rst), .data(data), .index(index), .we(we), .clr(clr), .pwd_out(pwd));

    assign pwd_match_flag = (pwd == 32'h1234);
    assign error_flag = (pwd != 32'h1234) && lock_flag;
endmodule 