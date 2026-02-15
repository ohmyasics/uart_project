`timescale 1ns / 1ps
`default_nettype none

// UART Receiver - 8N1 format
// Detects start bit, samples 8 data bits, checks stop bit
module uart_rx #(
    parameter BAUD_DIV = 5208  // 100MHz / 19200 baud = 5208
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        rx,        // Serial input
    output logic [7:0] rx_data,
    output logic       rx_valid,
    output logic       frame_error
);

    // State machine states
    typedef enum logic [3:0] {
        IDLE    = 4'd0,
        START   = 4'd1,
        DATA_0  = 4'd2,
        DATA_1  = 4'd3,
        DATA_2  = 4'd4,
        DATA_3  = 4'd5,
        DATA_4  = 4'd6,
        DATA_5  = 4'd7,
        DATA_6  = 4'd8,
        DATA_7  = 4'd9,
        STOP    = 4'd10
    } state_t;

    state_t state;
    logic [15:0] baud_cnt;
    logic [7:0]  shift_reg;
    logic        baud_tick;
    logic        rx_sync;       // Synchronized RX input
    logic        rx_falling;    // Falling edge detection
    logic        rx_prev;

    // Synchronize RX input (2-stage synchronizer)
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_sync <= 1'b1;
            rx_prev <= 1'b1;
        end else begin
            rx_sync <= rx;
            rx_prev <= rx_sync;
        end
    end

    // Falling edge detection (start bit)
    assign rx_falling = rx_prev && !rx_sync;

    // Baud rate generator - sample at midpoint
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            baud_cnt <= 0;
            baud_tick <= 0;
        end else if (state == START) begin
            // Wait half baud period to sample at midpoint
            if (baud_cnt == (BAUD_DIV/2) - 1) begin
                baud_cnt <= 0;
                baud_tick <= 1;
            end else begin
                baud_cnt <= baud_cnt + 1;
                baud_tick <= 0;
            end
        end else if (state != IDLE) begin
            if (baud_cnt == BAUD_DIV - 1) begin
                baud_cnt <= 0;
                baud_tick <= 1;
            end else begin
                baud_cnt <= baud_cnt + 1;
                baud_tick <= 0;
            end
        end else begin
            baud_cnt <= 0;
            baud_tick <= 0;
        end
    end

    // State machine
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
            rx_data <= 8'h00;
            rx_valid <= 1'b0;
            frame_error <= 1'b0;
            shift_reg <= 8'h00;
        end else begin
            rx_valid <= 1'b0;  // Default: no valid data
            frame_error <= 1'b0;

            case (state)
                IDLE: begin
                    if (rx_falling) begin
                        state <= START;
                    end
                end

                START: begin
                    if (baud_tick) begin
                        if (rx_sync == 1'b0)  // Verify start bit
                            state <= DATA_0;
                        else
                            state <= IDLE;  // False start
                    end
                end

                DATA_0: begin
                    if (baud_tick) begin
                        shift_reg[0] <= rx_sync;
                        state <= DATA_1;
                    end
                end

                DATA_1: begin
                    if (baud_tick) begin
                        shift_reg[1] <= rx_sync;
                        state <= DATA_2;
                    end
                end

                DATA_2: begin
                    if (baud_tick) begin
                        shift_reg[2] <= rx_sync;
                        state <= DATA_3;
                    end
                end

                DATA_3: begin
                    if (baud_tick) begin
                        shift_reg[3] <= rx_sync;
                        state <= DATA_4;
                    end
                end

                DATA_4: begin
                    if (baud_tick) begin
                        shift_reg[4] <= rx_sync;
                        state <= DATA_5;
                    end
                end

                DATA_5: begin
                    if (baud_tick) begin
                        shift_reg[5] <= rx_sync;
                        state <= DATA_6;
                    end
                end

                DATA_6: begin
                    if (baud_tick) begin
                        shift_reg[6] <= rx_sync;
                        state <= DATA_7;
                    end
                end

                DATA_7: begin
                    if (baud_tick) begin
                        shift_reg[7] <= rx_sync;
                        state <= STOP;
                    end
                end

                STOP: begin
                    if (baud_tick) begin
                        if (rx_sync == 1'b1) begin
                            // Valid frame
                            rx_data <= shift_reg;
                            rx_valid <= 1'b1;
                        end else begin
                            // Framing error - stop bit not high
                            frame_error <= 1'b1;
                        end
                        state <= IDLE;
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end

    // Assertions
    always @(posedge clk) begin
        if (rst_n && rx_valid && frame_error)
            $error("ASSERT FAIL: rx_valid and frame_error cannot both be high");
    end

endmodule

`default_nettype wire
