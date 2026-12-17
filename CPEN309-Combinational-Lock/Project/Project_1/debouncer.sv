module debouncer(
    input logic clk,
    input logic rstN,
	 input logic press_raw,
    output logic [3:0] row
);
    typedef enum logic [2:0] {
        S0, S1, S2, S3
    } state_t;

    state_t current_state, next_state;

    always_ff @(posedge clk or negedge rstN) begin
        if (!rstN)
            current_state <= S0;
        else if(press_raw)
				current_state <= current_state;
		  else
            current_state <= next_state;
    end

    always_comb begin
	 
        case (current_state)
            S0: begin row = 4'b0111; next_state = S1; end
            S1: begin row = 4'b1011; next_state = S2; end
            S2: begin row = 4'b1101; next_state = S3; end
            S3: begin row = 4'b1110; next_state = S0; end
        endcase
    end
endmodule 