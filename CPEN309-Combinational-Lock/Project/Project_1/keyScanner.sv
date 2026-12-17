module keyScanner( input logic [3:0] row,[3:0] col, output logic [7:0] key_ascii, output logic key_valid);
    logic [1:0] row_idx;
    logic [1:0] col_idx;

    always_comb begin
        key_valid = 0;
        key_ascii = 8'h00;
        unique case (col)
            4'b0001: col_idx = 2'd0;
            4'b0010: col_idx = 2'd1;
            4'b0100: col_idx = 2'd2;
            4'b1000: col_idx = 2'd3;
            default: col_idx = 2'd0;
        endcase

        unique case (row)
            4'b0001: row_idx = 2'd0;
            4'b0010: row_idx = 2'd1;
            4'b0100: row_idx = 2'd2;
            4'b1000: row_idx = 2'd3;
            default: row_idx = 2'd0;
        endcase

        if (col != 4'b0000 && row != 4'b0000) begin
            key_valid = 1;
            unique case ({row_idx, col_idx})
                4'b0000: key_ascii = "1";
                4'b0001: key_ascii = "2";
                4'b0010: key_ascii = "3";
                4'b0011: key_ascii = "A";
                4'b0100: key_ascii = "4";
                4'b0101: key_ascii = "5";
                4'b0110: key_ascii = "6";
                4'b0111: key_ascii = "B";
                4'b1000: key_ascii = "7";
                4'b1001: key_ascii = "8";
                4'b1010: key_ascii = "9";
                4'b1011: key_ascii = "C";
                4'b1100: key_ascii = "*";
                4'b1101: key_ascii = "0";
                4'b1110: key_ascii = "#";
                4'b1111: key_ascii = "D";
                default: key_ascii = "?";
            endcase
        end
    end
endmodule 