module keypadScanner ( input logic clk,rst, output logic [3:0] row,input logic [3:0] col,output logic key_valid,output logic [7:0] key_char);
    logic [1:0] row_index;
    logic [1:0] col_index;
    // Cycle through rows one at a time
    always_ff @(posedge clk, negedge rst) begin
        if (!rst) begin
            row_index <= 2'd0;
        end else begin
            row_index <= row_index + 2'd1;
        end
    end
    // Activate one row at a time (active HGH)
    always_comb begin
        case (row_index)
            2'd0: row = 4'b1111; // Row 0 active
            2'd1: row = 4'b1111; // Row 1 active
            2'd2: row = 4'b1111; // Row 2 active
            2'd3: row = 4'b1111; // Row 3 active
        endcase
    end
    // Check columns and decode key directly
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            key_valid <= 0;
            key_char <= 8'h00;
        end else begin
            key_valid <= 0;
            case (col)
                4'b0001: begin key_valid <= 1; col_index <= 2'd0; end
                4'b0010: begin key_valid <= 1; col_index <= 2'd1; end
                4'b0100: begin key_valid <= 1; col_index <= 2'd2; end
                4'b1000: begin key_valid <= 1; col_index <= 2'd3; end
                default: begin key_valid <= 0; col_index <= 2'd0; end
            endcase

            if (key_valid) begin
                case ({row_index, col_index})
                    4'b0000: key_char <= "1";
                    4'b0001: key_char <= "2";
                    4'b0010: key_char <= "3";
                    4'b0011: key_char <= "A"; // Optional
                    4'b0100: key_char <= "4";
                    4'b0101: key_char <= "5";
                    4'b0110: key_char <= "6";
                    4'b0111: key_char <= "B"; // Optional
                    4'b1000: key_char <= "7";
                    4'b1001: key_char <= "8";
                    4'b1010: key_char <= "9";
                    4'b1011: key_char <= "C"; // Clear
                    4'b1100: key_char <= "*"; // Optional
                    4'b1101: key_char <= "0";
                    4'b1110: key_char <= "#"; // Submit
                    4'b1111: key_char <= "D"; // Backspace
                    default: key_char <= "?";
                endcase
            end
        end
    end
endmodule