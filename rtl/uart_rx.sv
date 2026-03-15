`timescale 1ns / 1ps
`default_nettype none

// UART Receiver - 8N1
module uart_rx #(
    parameter BAUD_DIV = 5208
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        rx,
    output logic [7:0] rx_data,
    output logic       rx_valid,
    output logic       frame_error
);

    typedef enum logic [3:0] {
        IDLE, START, DATA_0, DATA_1, DATA_2, DATA_3,
        DATA_4, DATA_5, DATA_6, DATA_7, STOP
    } state_t;

    state_t state, next_state;
    logic [15:0] baud_cnt;
    logic [7:0]  shift_reg;
    logic        baud_tick;
    logic        rx_sync, rx_falling, rx_prev;
    logic        frame_active;

    // rx synchronizer
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_sync <= 1'b1;
            rx_prev <= 1'b1;
        end else begin
            rx_sync <= rx;
            rx_prev <= rx_sync;
        end
    end

    assign rx_falling = rx_prev && !rx_sync;
    assign frame_active = (state != IDLE);

    // baud generator
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            baud_cnt <= 0;
            baud_tick <= 0;
        end else if (state == START) begin
            if (baud_cnt == (BAUD_DIV/2) - 1) begin
                baud_cnt <= 0;
                baud_tick <= 1;
            end else begin
                baud_cnt <= baud_cnt + 1;
                baud_tick <= 0;
            end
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

    // next state
    always_comb begin
        next_state = state;
        case (state)
            IDLE:    if (rx_falling) next_state = START;
            START:   if (baud_tick) begin
                         if (rx_sync == 1'b0) next_state = DATA_0;
                         else next_state = IDLE;
                     end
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

    // state reg and outputs
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            rx_data <= 8'h00;
            rx_valid <= 1'b0;
            frame_error <= 1'b0;
            shift_reg <= 8'h00;
        end else begin
            rx_valid <= 1'b0;
            frame_error <= 1'b0;
            state <= next_state;
            case (state)
                DATA_0: if (baud_tick) shift_reg[0] <= rx_sync;
                DATA_1: if (baud_tick) shift_reg[1] <= rx_sync;
                DATA_2: if (baud_tick) shift_reg[2] <= rx_sync;
                DATA_3: if (baud_tick) shift_reg[3] <= rx_sync;
                DATA_4: if (baud_tick) shift_reg[4] <= rx_sync;
                DATA_5: if (baud_tick) shift_reg[5] <= rx_sync;
                DATA_6: if (baud_tick) shift_reg[6] <= rx_sync;
                DATA_7: if (baud_tick) shift_reg[7] <= rx_sync;
                STOP: begin
                    if (baud_tick) begin
                        if (rx_sync == 1'b1) begin
                            rx_data <= shift_reg;
                            rx_valid <= 1'b1;
                        end else begin
                            frame_error <= 1'b1;
                        end
                    end
                end
                default: ;
            endcase
        end
    end

    // =====================================================
    // ASSERTIONS - check stable conditions
    // =====================================================

    // rx_valid and frame_error mutually exclusive
    always @(posedge clk) begin
        if (rst_n && rx_valid && frame_error)
            $error("ASSERT: rx_valid and frame_error both set");
    end

endmodule

`default_nettype wire
