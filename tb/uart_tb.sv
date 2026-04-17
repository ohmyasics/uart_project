`timescale 1ns / 1ps
`default_nettype none

module uart_tb();

    parameter BAUD_DIV = 8;

    logic clk = 0;
    logic rst_n = 0;
    logic tx_en;
    logic [7:0] tx_data;
    logic tx_busy;
    logic tx;
    logic rx;
    logic [7:0] rx_data;
    logic rx_valid;
    logic frame_error;
    logic rx_drive;
    logic rx_override;
    assign rx = rx_override ? rx_drive : tx;

    // coverage counters
    integer cov_tx_frames = 0;
    integer cov_rx_valid = 0;
    integer cov_frame_err = 0;
    integer cov_data_00 = 0, cov_data_ff = 0, cov_data_55 = 0, cov_data_aa = 0;
    integer cov_multi_frame = 0;
    integer cov_tx_data_00 = 0, cov_tx_data_ff = 0, cov_tx_data_55 = 0, cov_tx_data_aa = 0;
    integer cov_tx_en_when_busy = 0;

    // scoreboard
    logic [7:0] ref_queue [$];
    integer scoreboard_errors = 0;
    integer total_checks = 0;

    // test results
    integer test_pass = 0;
    integer test_fail = 0;

    // capture vars
    logic [7:0] g_received;
    logic g_valid;
    logic g_error;
    logic g_done;
    logic sb_enable;

    // DUT instances
    uart_tx #(.BAUD_DIV(BAUD_DIV)) dut_tx (
        .clk(clk), .rst_n(rst_n), .tx_en(tx_en), .tx_data(tx_data),
        .tx_busy(tx_busy), .tx(tx)
    );

    uart_rx #(.BAUD_DIV(BAUD_DIV)) dut_rx (
        .clk(clk), .rst_n(rst_n), .rx(rx), .rx_data(rx_data),
        .rx_valid(rx_valid), .frame_error(frame_error)
    );

    // clock
    always #5 clk = ~clk;

    // VCD dump
    initial begin
        $dumpfile("../waves/uart.vcd");
        $dumpvars(0, uart_tb);
    end

    // coverage sampling
    logic tx_busy_prev = 0;

    always @(posedge clk) begin
        if (!rst_n) begin
            tx_busy_prev = 0;
        end else begin
            if (tx_busy && !tx_busy_prev) begin
                cov_tx_frames++;
                if (cov_tx_frames >= 2) cov_multi_frame = 1;
            end
            tx_busy_prev = tx_busy;
        end

        // tx data patterns
        if (tx_en && !tx_busy) begin
            case (tx_data)
                8'h00: cov_tx_data_00++;
                8'hFF: cov_tx_data_ff++;
                8'h55: cov_tx_data_55++;
                8'hAA: cov_tx_data_aa++;
            endcase
        end

        // tx_en when busy (should be 0)
        if (tx_en && tx_busy) cov_tx_en_when_busy++;

        if (rx_valid && !frame_error) begin
            cov_rx_valid++;
            case (rx_data)
                8'h00: cov_data_00++;
                8'hFF: cov_data_ff++;
                8'h55: cov_data_55++;
                8'hAA: cov_data_aa++;
            endcase
        end

        if (frame_error) cov_frame_err++;
    end

    // scoreboard
    function void sb_push(logic [7:0] data);
        ref_queue.push_back(data);
    endfunction

    function void sb_check();
        logic [7:0] expected;
        if (ref_queue.size() == 0) begin
            $error("[SB] Unexpected 0x%02h", rx_data);
            scoreboard_errors++;
        end else begin
            expected = ref_queue.pop_front();
            if (rx_data !== expected) begin
                $error("[SB] Exp 0x%02h got 0x%02h", expected, rx_data);
                scoreboard_errors++;
            end
            total_checks++;
        end
    endfunction

    always @(posedge clk) begin
        if (sb_enable && rx_valid && !frame_error) sb_check();
    end

    // capture
    always @(posedge clk) begin
        if (rx_valid && !g_done) begin
            g_received = rx_data;
            g_valid = 1;
            g_error = frame_error;
            g_done = 1;
        end
        if (frame_error && !g_done) begin
            g_received = rx_data;
            g_error = 1;
            g_valid = 0;
            g_done = 1;
        end
    end

    // ========== TASKS ==========

    task reset_dut();
        rst_n = 0; tx_en = 0; tx_data = 0;
        rx_override = 0; rx_drive = 1;
        sb_enable = 0;
        ref_queue = {};
        g_done = 0; g_valid = 0; g_error = 0; g_received = 0;
        repeat(5) @(posedge clk);
        rst_n = 1;
        sb_enable = 1;
        repeat(10) @(posedge clk);
    endtask

    task send_byte(logic [7:0] data);
        while (tx_busy) @(posedge clk);
        tx_data = data;
        tx_en = 1;
        @(posedge clk);
        #1;
        tx_en = 0;
        sb_push(data);
        repeat(BAUD_DIV * 12) @(posedge clk);
    endtask

    task inject_frame_clean(logic [7:0] data);
        integer i;
        sb_enable = 0;
        rx_override = 1;
        g_done = 0; g_valid = 0; g_error = 0;
        rx_drive = 0;
        repeat(BAUD_DIV) @(posedge clk);
        for (i = 0; i < 8; i++) begin
            rx_drive = data[i];
            repeat(BAUD_DIV) @(posedge clk);
        end
        rx_drive = 1;
        repeat(BAUD_DIV) @(posedge clk);
        rx_override = 0;
        repeat(20) @(posedge clk);
    endtask

    task inject_frame_bad_stop(logic [7:0] data);
        integer i;
        sb_enable = 0;
        rx_override = 1;
        g_done = 0; g_valid = 0; g_error = 0;
        rx_drive = 0;
        repeat(BAUD_DIV) @(posedge clk);
        for (i = 0; i < 8; i++) begin
            rx_drive = data[i];
            repeat(BAUD_DIV) @(posedge clk);
        end
        rx_drive = 0;
        repeat(BAUD_DIV) @(posedge clk);
        rx_drive = 1;
        rx_override = 0;
        repeat(20) @(posedge clk);
    endtask

    // ========== TESTS ==========

    task test_reset();
        $display("\n[T01] Reset");
        reset_dut();
        if (tx === 1'b1 && tx_busy === 0 && !rx_valid && !frame_error) begin
            $display("[T01] PASS");
            test_pass++;
        end else begin
            $error("[T01] FAIL");
            test_fail++;
        end
    endtask

    task test_tx_basic();
        $display("\n[T02] TX Basic");
        reset_dut();
        send_byte(8'h55);
        $display("[T02] PASS");
        test_pass++;
    endtask

    task test_rx_basic();
        $display("\n[T03] RX Basic");
        reset_dut();
        inject_frame_clean(8'hA5);
        if (g_valid && g_received == 8'hA5 && !g_error) begin
            $display("[T03] PASS: 0x%02h", g_received);
            test_pass++;
        end else begin
            $error("[T03] FAIL");
            test_fail++;
        end
    endtask

    task test_loopback();
        $display("\n[T04] Loopback");
        reset_dut();
        send_byte(8'h12);
        send_byte(8'h34);
        send_byte(8'h56);
        if (scoreboard_errors == 0) begin
            $display("[T04] PASS");
            test_pass++;
        end else begin
            $error("[T04] FAIL");
            test_fail++;
        end
    endtask

    task test_back_to_back();
        $display("\n[T05] Back-to-Back");
        reset_dut();
        send_byte(8'h01);
        send_byte(8'h02);
        send_byte(8'h03);
        send_byte(8'h04);
        if (scoreboard_errors == 0 && cov_multi_frame) begin
            $display("[T05] PASS");
            test_pass++;
        end else begin
            $error("[T05] FAIL");
            test_fail++;
        end
    endtask

    task test_framing_error();
        $display("\n[T06] Framing Error");
        reset_dut();
        inject_frame_clean(8'hAA);
        if (g_valid && !g_error) begin
            $display("[T06] Clean OK");
        end else begin
            $error("[T06] Clean FAIL");
            test_fail++;
        end
        if (test_fail == 0) begin
            inject_frame_bad_stop(8'h55);
            if (g_error) begin
                $display("[T06] PASS");
                test_pass++;
            end else begin
                $error("[T06] FAIL");
                test_fail++;
            end
        end
    endtask

    task test_random(integer seed, integer count);
        integer i, rand_val;
        $display("\n[T07] Random seed=%0d count=%0d", seed, count);
        reset_dut();
        $random(seed);
        for (i = 0; i < count; i++) begin
            rand_val = {$random} % 256;
            send_byte(8'(rand_val));
        end
        if (scoreboard_errors == 0) begin
            $display("[T07] PASS");
            test_pass++;
        end else begin
            $error("[T07] FAIL");
            test_fail++;
        end
    endtask

    task test_special_patterns();
        $display("\n[T08] Patterns");
        reset_dut();
        send_byte(8'h00);
        send_byte(8'hFF);
        send_byte(8'h55);
        send_byte(8'hAA);
        if (scoreboard_errors == 0) begin
            $display("[T08] PASS");
            test_pass++;
        end else begin
            $error("[T08] FAIL");
            test_fail++;
        end
    endtask

    task print_coverage();
        $display("\n========================================");
        $display("  Coverage Report");
        $display("========================================");
        $display("TX: frames=%0d 00=%0d FF=%0d 55=%0d AA=%0d",
                 cov_tx_frames, cov_tx_data_00, cov_tx_data_ff, cov_tx_data_55, cov_tx_data_aa);
        $display("RX: valid=%0d err=%0d multi=%0d", cov_rx_valid, cov_frame_err, cov_multi_frame);
        $display("RX data: 00=%0d FF=%0d 55=%0d AA=%0d",
                 cov_data_00, cov_data_ff, cov_data_55, cov_data_aa);
        $display("Bad: tx_en_busy=%0d", cov_tx_en_when_busy);
        $display("SB: checks=%0d errors=%0d", total_checks, scoreboard_errors);
        $display("========================================");
    endtask

    initial begin
        $display("========================================");
        $display("  UART Verification Suite");
        $display("========================================");

        tx_en = 0; tx_data = 0;

        test_reset();
        test_tx_basic();
        test_rx_basic();
        test_loopback();
        test_back_to_back();
        test_framing_error();
        test_random(42, 20);
        test_special_patterns();

        print_coverage();

        $display("\n========================================");
        $display("  Summary: PASS=%0d FAIL=%0d", test_pass, test_fail);
        if (test_fail == 0 && scoreboard_errors == 0)
            $display("  ALL PASSED");
        else
            $display("  FAILED");
        $display("========================================");

        #100;
        $finish;
    end

endmodule

`default_nettype wire
