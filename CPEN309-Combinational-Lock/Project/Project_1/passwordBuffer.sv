module passwordBuffer(
    input logic clk,
    input logic rst,
    input logic [3:0] data,
    input logic [2:0] index,
    input logic we,
    input logic clr,
    output logic [31:0] pwd_out
);
    always_ff @(posedge clk or posedge rst)
        if (rst || clr) pwd_out <= 0;
        else if (we) begin
            case (index)
                3'd0: pwd_out[3:0]    <= data;
                3'd1: pwd_out[7:4]    <= data;
                3'd2: pwd_out[11:8]   <= data;
                3'd3: pwd_out[15:12]  <= data;
                3'd4: pwd_out[19:16]  <= data;
                3'd5: pwd_out[23:20]  <= data;
                3'd6: pwd_out[27:24]  <= data;
                3'd7: pwd_out[31:28]  <= data;
            endcase
        end
endmodule