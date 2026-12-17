module debouncer(input logic pressed, ctr, clk, rstN, output logic y, st);

typedef enum logic[2:0] {S0,S1,S2,S3,S4} state_t;
state_t state_reg, state_next;

always_ff @(posedge clk, negedge rstN)
	if(!rstN)
		state_reg<=S0;
	else
		state_reg<=state_next;

	always_comb begin
	state_next=state_reg;
	y=1'b0;
	st=1'b0;
	
	unique case(state_reg)
		S0:
		if(pressed) begin
			st=1'b1;
			state_next=S1;
		end
		
		S1: 
		if(~pressed & ctr)
			state_next=S0;
		else if(pressed & ctr)
			state_next=S2;
			
		S2: begin
		y=1'b1;
		state_next= S3;
		end
		
		S3:
		if(~pressed) begin
			st=1'b1;
			state_next=S4;
		end
		
		S4:
		if(ctr)
			state_next=S0;
		endcase
end	
	
endmodule 