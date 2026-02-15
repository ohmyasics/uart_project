`timescale 1ns / 1ps
`default_nettype none

// UART Transmitter - 8N1 format
module uart_tx #(
    parameter BAUD_DIV = 5208  // 100MHz / 19200 baud
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        tx_en,
    input  wire [7:0]  tx_data,
    output logic       tx_busy,
    output logic       tx
);

    typedef enum logic [3:0] {
        IDLE, START, DATA_0, DATA_1, DATA_2, DATA_3,
        DATA_4, DATA_5, DATA_6, DATA_7, STOP
    } state_t;

    state_t state, next_state;
    logic [15:0] baud_cnt;
    logic [7:0]  shift_reg;
    logic        baud_tick;
    logic        frame_active;

    // Baud generator
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            baud_cnt <= 0;
            baud_tick <= 0;
        end else if (frame_active && baud_cnt == BAUD_DIV - 1) begin
            baud_cnt <= 0;
            baud_tick <= 1;
        end else if (frame_active) begin
            baud_cnt <= baud_cnt + 1;
            baud_tick <= 0;
        end else begin
            baud_cnt <= 0;
            baud_tick <= 0;
        end
    end

    // Frame active flag
    assign frame_active = (state != IDLE);

    // Next state logic
    always_comb begin
        next_state = state;
        case (state)
            IDLE:    if (tx_en) next_state = START;
            START:   if (baud_tick) next_state = DATA_0;
            DATA_0:  if (baud_tick) next_state = DATA_1;
            DATA_1:  if (baud_tick) next_state = DATA_2;
            DATA_2:  if (baud_tick) next_state = DATA_3;
            DATA_3:  if (baud_tick) next_state = DATA_4;
            DATA_4:  if (baud_tick) next_state = DATA_5;
            DATA_5:  if (baud_tick) next_state = DATA_6;
            DATA_6:  if (baud_tick) next_state = DATA_7;
            DATA_7:  if (baud_tick) next_state = STOP;
            STOP:    if (baud_tick) next_state = IDLE;
            default: next_state = IDLE;
        endcase
    end

    // State register and outputs
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            tx <= 1'b1;
            tx_busy <= 1'b0;
            shift_reg <= 8'h00;
        end else begin
            state <= next_state;
            
            case (state)
                IDLE: begin
                    tx <= 1'b1;
                    tx_busy <= 1'b0;
                    if (tx_en) shift_reg <= tx_data;
                end
                START: begin
                    tx <= 1'b0;
                    tx_busy <= 1'b1;
                end
                DATA_0: begin
                    tx <= shift_reg[0];
                    tx_busy <= 1'b1;
                end
                DATA_1: begin
                    tx <= shift_reg[1];
                    tx_busy <= 1'b1;
                end
                DATA_2: begin
                    tx <= shift_reg[2];
                    tx_busy <= 1'b1;
                end
                DATA_3: begin
                    tx <= shift_reg[3];
                    tx_busy <= 1'b1;
                end
                DATA_4: begin
                    tx <= shift_reg[4];
                    tx_busy <= 1'b1;
                end
                DATA_5: begin
                    tx <= shift_reg[5];
                    tx_busy <= 1'b1;
                end
                DATA_6: begin
                    tx <= shift_reg[6];
                    tx_busy <= 1'b1;
                end
                DATA_7: begin
                    tx <= shift_reg[7];
                    tx_busy <= 1'b1;
                end
                STOP: begin
                    tx <= 1'b1;
                    tx_busy <= 1'b1;
                end
                default: begin
                    tx <= 1'b1;
                    tx_busy <= 1'b0;
                end
            endcase
        end
    end

    // ========== ASSERTIONS ==========
    
    // Assertion: TX idle high when not busy
    always @(posedge clk) begin
        if (rst_n && !tx_busy && tx !== 1'b1)
            $error("ASSERT FAIL: TX must be high when idle");
    end

endmodule

`default_nettype wire
