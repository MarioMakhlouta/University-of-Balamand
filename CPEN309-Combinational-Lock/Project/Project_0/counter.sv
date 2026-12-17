module counter(input logic clk, rstN, st, output logic y);

logic [3:0] r_next, r_reg;

always_ff @(posedge clk, negedge rstN)
	if(!rstN)
		r_reg <= 4'b0;
	else if(st)
		r_reg <= 4'b0;
	else
		r_reg <= r_next;

assign r_next = r_reg + 4'b0001;
		
assign y = (r_next==4'b1111)?1'b1:1'b0;

endmodule 