module keyController(input logic clk,rst,
    input logic valid_press,
    input logic [7:0] ascii_in,
    output logic [3:0] data_out,
    output logic [2:0] write_index,
    output logic write_enable,
    output logic clear_all,
    output logic lock_flag
);
    typedef enum logic [2:0] { IDLE, INPUT, STORE, DELETE, CLEAR, LOCK } state_t;
    state_t state, next;
    logic [2:0] index;

    always_ff @(posedge clk or posedge rst)
        if (rst) state <= IDLE;
        else state <= next;

    always_comb begin
        next = state;
        write_enable = 0;
        clear_all = 0;
        lock_flag = 0;
        data_out = 0;

        case (state)
            IDLE: if (valid_press) next = INPUT;
            INPUT: begin
                case (ascii_in)
                    "D": next = DELETE;
                    "C": next = CLEAR;
                    "#": next = LOCK;
                    default: if (ascii_in >= "0" && ascii_in <= "9") next = STORE;
                endcase
            end
            STORE: begin write_enable = 1; next = IDLE; end
            DELETE: begin if (index > 0) index = index - 1; write_enable = 1; next = IDLE; end
            CLEAR: begin clear_all = 1; index = 0; next = IDLE; end
            LOCK: begin lock_flag = 1; next = LOCK; end
        endcase
    end

    always_ff @(posedge clk or posedge rst)
        if (rst) index <= 0;
        else if (state == STORE) index <= index + 1;

    assign write_index = index;
endmodule 