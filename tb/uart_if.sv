`timescale 1ns / 1ps
`default_nettype none

// UART interface - handles TX and RX sides
interface uart_if #(parameter WIDTH=8);
    logic clk;
    logic rst_n;

    // TX side
    logic tx_en;
    logic [WIDTH-1:0] tx_data;
    logic tx_busy;
    logic tx_line;      // actual TX output

    // RX side
    logic rx_line;      // actual RX input
    logic [WIDTH-1:0] rx_data;
    logic rx_valid;
    logic frame_error;

    // for error injection - override rx_line
    logic rx_override;
    logic rx_drive;

    // driver modport for TX
    modport tx_driver (
        output tx_en, tx_data,
        input tx_busy, tx_line,
        input clk, rst_n
    );

    // driver modport for RX (manual inject)
    modport rx_driver (
        output rx_override, rx_drive,
        input rx_line, rx_data, rx_valid, frame_error,
        input clk, rst_n
    );

    // monitor modport
    modport monitor (
        input tx_en, tx_data, tx_busy, tx_line,
        input rx_line, rx_data, rx_valid, frame_error,
        input clk, rst_n
    );

    // TX DUT modport
    modport tx_dut (
        input clk, rst_n, tx_en, tx_data,
        output tx_busy, tx_line
    );

    // RX DUT modport
    modport rx_dut (
        input clk, rst_n, rx_line,
        output rx_data, rx_valid, frame_error
    );

    // clocking blocks
    clocking tx_cb @(posedge clk);
        default input #1 output #0;
        output tx_en, tx_data;
        input tx_busy, tx_line;
    endclocking

    clocking rx_cb @(posedge clk);
        default input #1 output #0;
        input rx_data, rx_valid, frame_error;
    endclocking

endinterface

`default_nettype wire