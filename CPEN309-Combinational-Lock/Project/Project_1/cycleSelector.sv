module cycleSelector(
    input logic clk,
    input logic rst,
    output logic [3:0] active_row
);
    logic [1:0] count;
    always_ff @(posedge clk or posedge rst)
        if (rst) count <= 0;
        else count <= count + 1;

    always_comb begin
        case (count)
            2'd0: active_row = 4'b0001;
            2'd1: active_row = 4'b0010;
            2'd2: active_row = 4'b0100;
            2'd3: active_row = 4'b1000;
        endcase
    end
endmodule