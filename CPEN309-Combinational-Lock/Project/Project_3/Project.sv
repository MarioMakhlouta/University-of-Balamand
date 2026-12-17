//==================== clockDivider.sv ====================
module clockDivider (
    input logic clk,
    input logic rstN,
    output logic tick_2ms
);
    logic [16:0] counter;  // Enough for 100,000 cycles

    always_ff @(posedge clk or negedge rstN) begin
        if (!rstN) begin
            counter <= 0;
            tick_2ms <= 0;
        end else if (counter == 17'd99999) begin
            counter <= 0;
            tick_2ms <= 1;
        end else begin
            counter <= counter + 1;
            tick_2ms <= 0;
        end
    end
endmodule


//==================== KeyPad.sv ====================
module KeyPad (
    input  logic clk,
    input  logic rstN,
    output logic [3:0] row,
    input  logic [3:0] col,
    output logic [3:0] char
);
    logic [1:0] row_index;

    always_ff @(posedge clk or negedge rstN) begin
        if (!rstN)
            row_index <= 0;
        else
            row_index <= row_index + 1;
    end

    always_comb begin
        case (row_index)
            2'd0: row = 4'b0001;
            2'd1: row = 4'b0010;
            2'd2: row = 4'b0100;
            2'd3: row = 4'b1000;
        endcase
    end

    always_comb begin
        char = 4'd0;
        unique case ({row, col})
            8'b0001_1110: char = 4'd1;
            8'b0001_1101: char = 4'd2;
            8'b0001_1011: char = 4'd3;
            8'b0010_1110: char = 4'd4;
            8'b0010_1101: char = 4'd5;
            8'b0010_1011: char = 4'd6;
            8'b0100_1110: char = 4'd7;
            8'b0100_1101: char = 4'd8;
            8'b0100_1011: char = 4'd9;
            8'b1000_1101: char = 4'd0;
            8'b1000_1011: char = 4'd15; // #
            8'b1000_0111: char = 4'd13; // D (backspace)
            8'b0001_0111: char = 4'd10; // A
            8'b0010_0111: char = 4'd11; // B
            8'b0100_0111: char = 4'd12; // C (clear)
            default: char = 4'd0;
        endcase
    end
endmodule


//==================== keypadController.sv ====================
module keypadController (
    input logic clk,
    input logic rst,
    input logic [3:0] char,
    output logic [3:0] data_out,
    output logic [2:0] index,
    output logic write_en,
    output logic clear_all,
    output logic locked,
    output logic backspace_flag
);
    typedef enum logic [2:0] { IDLE, WAIT, STORE, DELETE, CLEAR, LOCK } state_t;
    state_t state, next;

    logic [2:0] ptr;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) state <= IDLE;
        else     state <= next;
    end

    always_comb begin
        next = state;
        case (state)
            IDLE:        next = WAIT;
            WAIT: begin
                if (char == 4'd13) next = DELETE;
                else if (char == 4'd12) next = CLEAR;
                else if (char == 4'd15) next = LOCK;
                else if (char <= 4'd9 && ptr < 8 && !locked) next = STORE;
            end
            STORE, DELETE, CLEAR: next = WAIT;
            LOCK: next = LOCK;
        endcase
    end

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            ptr <= 0; write_en <= 0; clear_all <= 0;
            locked <= 0; backspace_flag <= 0; data_out <= 0;
        end else begin
            write_en <= 0; clear_all <= 0; backspace_flag <= 0;
            case (state)
                STORE: begin
                    data_out <= char;
                    index <= ptr;
                    write_en <= 1;
                    ptr <= ptr + 1;
                end
                DELETE: if (ptr > 0) begin
                    ptr <= ptr - 1;
                    index <= ptr - 1;
                    data_out <= 0;
                    write_en <= 1;
                    backspace_flag <= 1;
                end
                CLEAR: begin
                    clear_all <= 1;
                    ptr <= 0;
                end
                LOCK: locked <= 1;
            endcase
        end
    end
endmodule


//==================== passwordBuffer.sv ====================
module passwordBuffer (
    input logic clk,
    input logic rstN,
    input logic [3:0] data_in,
    input logic [2:0] index,
    input logic write_en,
    input logic clear_all,
    output logic [31:0] buffer_out
);
    always_ff @(posedge clk or negedge rstN) begin
        if (!rstN)
				buffer_out <= 0;
		  else if (clear_all)
            buffer_out <= 0;
        else if (write_en) begin
            case (index)
                3'd0: buffer_out[3:0]    <= data_in;
                3'd1: buffer_out[7:4]    <= data_in;
                3'd2: buffer_out[11:8]   <= data_in;
                3'd3: buffer_out[15:12]  <= data_in;
                3'd4: buffer_out[19:16]  <= data_in;
                3'd5: buffer_out[23:20]  <= data_in;
                3'd6: buffer_out[27:24]  <= data_in;
                3'd7: buffer_out[31:28]  <= data_in;
            endcase
        end
    end
endmodule

//==================== passwordBuffer.sv ====================

module debouncer (
    input logic clk,        // tick_2ms clock
    input logic rst,
    input logic [3:0] char_in,
    output logic [3:0] char_out,
    output logic key_valid
);

    logic [3:0] char_reg, stable_char;
    logic stable;

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            char_reg <= 4'd0;
            stable_char <= 4'd0;
            key_valid <= 0;
        end else begin
            if (char_in == char_reg && char_in != stable_char) begin
                stable_char <= char_in;
                key_valid <= 1;  // one-cycle pulse
            end else begin
                key_valid <= 0;
            end
            char_reg <= char_in;
        end
    end

    assign char_out = stable_char;
endmodule


//==================== Project.sv ====================
module Project (
    input  logic clk,
    input  logic rstN,
    input  logic [3:0] col,
    output logic [3:0] row,
    output logic correct_password,
    output logic wrong_password,
    output logic backspace_flag,
    output logic locked_flag
);
	logic [3:0] char, data_out;
	logic [2:0] index;
	logic write_en, clear_all, locked;
	logic [31:0] buffer_out;
	logic tick_2ms;

	logic [3:0] debounced_char;
	logic key_valid;

	debouncer db (
	.clk(tick_2ms),
	.rst(!rstN),
	.char_in(char),
	.char_out(debounced_char),
	.key_valid(key_valid)
	);

	clockDivider clkdiv (.clk(clk), .rstN(rstN), .tick_2ms(tick_2ms));
	KeyPad pad (.clk(tick_2ms), .rstN(rstN), .row(row), .col(col), .char(char));
	keypadController ctrl (
	.clk(tick_2ms), .rst(!rstN),
	.char(char),
	.data_out(data_out), .index(index), .write_en(write_en),
	.clear_all(clear_all), .locked(locked), .backspace_flag(backspace_flag)
	);
	passwordBuffer buff (
	.clk(clk), .rstN(rstN),
	.data_in(data_out), .index(index), .write_en(write_en),
	.clear_all(clear_all), .buffer_out(buffer_out)
	);

	assign correct_password = (buffer_out == 32'hA1B2C3D4);
	assign wrong_password   = (buffer_out != 32'hA1B2C3D4) && locked;
	assign locked_flag = locked;
endmodule
