`timescale 1ns / 1ps
`default_nettype none

// UART Transmitter - 8N1 format
// Idle line high, start bit low, 8 data bits (LSB first), stop bit high
module uart_tx #(
    parameter BAUD_DIV = 5208  // 100MHz / 19200 baud = 5208
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        tx_en,
    input  wire [7:0]  tx_data,
    output logic       tx_busy,
    output logic       tx          // Serial output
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

    // Baud rate generator
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            baud_cnt <= 0;
            baud_tick <= 0;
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
            tx <= 1'b1;  // Idle high
            tx_busy <= 1'b0;
            shift_reg <= 8'h00;
        end else begin
            case (state)
                IDLE: begin
                    tx <= 1'b1;
                    tx_busy <= 1'b0;
                    if (tx_en) begin
                        shift_reg <= tx_data;
                        state <= START;
                        tx_busy <= 1'b1;
                    end
                end

                START: begin
                    tx <= 1'b0;  // Start bit = low
                    if (baud_tick) state <= DATA_0;
                end

                DATA_0: begin
                    tx <= shift_reg[0];
                    if (baud_tick) begin
                        shift_reg <= {1'b0, shift_reg[7:1]};
                        state <= DATA_1;
                    end
                end

                DATA_1: begin
                    tx <= shift_reg[0];
                    if (baud_tick) begin
                        shift_reg <= {1'b0, shift_reg[7:1]};
                        state <= DATA_2;
                    end
                end

                DATA_2: begin
                    tx <= shift_reg[0];
                    if (baud_tick) begin
                        shift_reg <= {1'b0, shift_reg[7:1]};
                        state <= DATA_3;
                    end
                end

                DATA_3: begin
                    tx <= shift_reg[0];
                    if (baud_tick) begin
                        shift_reg <= {1'b0, shift_reg[7:1]};
                        state <= DATA_4;
                    end
                end

                DATA_4: begin
                    tx <= shift_reg[0];
                    if (baud_tick) begin
                        shift_reg <= {1'b0, shift_reg[7:1]};
                        state <= DATA_5;
                    end
                end

                DATA_5: begin
                    tx <= shift_reg[0];
                    if (baud_tick) begin
                        shift_reg <= {1'b0, shift_reg[7:1]};
                        state <= DATA_6;
                    end
                end

                DATA_6: begin
                    tx <= shift_reg[0];
                    if (baud_tick) begin
                        shift_reg <= {1'b0, shift_reg[7:1]};
                        state <= DATA_7;
                    end
                end

                DATA_7: begin
                    tx <= shift_reg[0];
                    if (baud_tick) state <= STOP;
                end

                STOP: begin
                    tx <= 1'b1;  // Stop bit = high
                    if (baud_tick) state <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end

    // Assertions
    always @(posedge clk) begin
        if (rst_n && state == IDLE && tx !== 1'b1)
            $error("ASSERT FAIL: TX must be high when idle");
    end

endmodule

`default_nettype wire
