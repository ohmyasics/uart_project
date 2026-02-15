`timescale 1ns / 1ps
`default_nettype none

module uart_tb();

    parameter BAUD_DIV = 8;  // Very small for fast sim

    logic        clk;
    logic        rst_n;
    logic        tx_en;
    logic [7:0]  tx_data;
    logic        tx_busy;
    logic        tx;
    logic        rx;
    logic [7:0]  rx_data;
    logic        rx_valid;
    logic        frame_error;

    assign rx = tx;  // Loopback

    integer test_pass = 0;
    integer test_fail = 0;

    uart_tx #(.BAUD_DIV(BAUD_DIV)) dut_tx (
        .clk(clk), .rst_n(rst_n), .tx_en(tx_en), .tx_data(tx_data),
        .tx_busy(tx_busy), .tx(tx)
    );

    uart_rx #(.BAUD_DIV(BAUD_DIV)) dut_rx (
        .clk(clk), .rst_n(rst_n), .rx(rx), .rx_data(rx_data),
        .rx_valid(rx_valid), .frame_error(frame_error)
    );

    initial begin
        clk = 0;
        forever #5 clk = ~clk;
    end

    initial begin
        $dumpfile("../waves/uart.vcd");
        $dumpvars(0, uart_tb);
    end

    task reset_dut();
        rst_n = 0; tx_en = 0; tx_data = 0;
        repeat(5) @(posedge clk);
        rst_n = 1;
        repeat(5) @(posedge clk);
        $display("[%0t] Reset done", $time);
    endtask

    task send_and_check(input [7:0] data);
        integer timeout;
        logic [7:0] received;
        
        // Send byte
        while (tx_busy) @(posedge clk);
        tx_data = data;
        tx_en = 1;
        @(posedge clk);
        tx_en = 0;
        
        // Wait for RX (with timeout)
        received = 8'hXX;
        timeout = 0;
        while (!rx_valid && timeout < BAUD_DIV * 20) begin
            @(posedge clk);
            timeout++;
        end
        
        if (rx_valid) begin
            received = rx_data;
            if (received == data) begin
                $display("[%0t] PASS: TX 0x%02h -> RX 0x%02h", $time, data, received);
                test_pass++;
            end else begin
                $error("[%0t] FAIL: TX 0x%02h -> RX 0x%02h", $time, data, received);
                test_fail++;
            end
        end else begin
            $error("[%0t] FAIL: Timeout waiting for RX (data=0x%02h)", $time, data);
            test_fail++;
        end
        
        // Wait for frame to complete
        repeat(BAUD_DIV * 2) @(posedge clk);
    endtask

    initial begin
        $display("========================================");
        $display("  UART Verification Suite");
        $display("========================================");

        tx_en = 0;
        tx_data = 0;

        // T01: Reset test
        $display("\n[T01] Reset Test");
        reset_dut();
        if (tx === 1'b1 && tx_busy === 0) begin
            $display("[T01] PASS: TX idle high, tx_busy clear");
            test_pass++;
        end else begin
            $error("[T01] FAIL: Reset state wrong");
            test_fail++;
        end

        // T02: Single byte loopback
        $display("\n[T02] Single Byte Loopback");
        reset_dut();
        send_and_check(8'hA5);

        // T03: Multiple bytes
        $display("\n[T03] Multiple Bytes");
        reset_dut();
        send_and_check(8'h00);
        send_and_check(8'hFF);
        send_and_check(8'h55);
        send_and_check(8'hAA);

        // T04: Sequential bytes
        $display("\n[T04] Sequential 0-9");
        reset_dut();
        send_and_check(8'h00);
        send_and_check(8'h01);
        send_and_check(8'h02);
        send_and_check(8'h03);
        send_and_check(8'h04);

        $display("\n========================================");
        $display("  Summary: PASS=%0d FAIL=%0d", test_pass, test_fail);
        $display("========================================");
        
        #100;
        $finish;
    end

endmodule

`default_nettype wire
