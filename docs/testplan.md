# UART Verification Test Plan

## Overview

This document describes the verification plan for a UART (Universal Asynchronous Receiver-Transmitter) implementation using SystemVerilog.

## UART Frame Format (8N1)

```
Idle (High) | Start (Low) | D0 | D1 | D2 | D3 | D4 | D5 | D6 | D7 | Stop (High) | Idle
```

- **Start bit**: 1 bit, logic 0 (falling edge)
- **Data bits**: 8 bits, LSB first
- **Parity**: None (for v1)
- **Stop bit**: 1 bit, logic 1
- **Idle line**: Logic 1 (high)

## DUT Architecture

```
          +------------+
    clk   |            |
    rst_n |   uart_tx  |-----> tx (serial out)
   tx_en  |            |
  tx_data |            |
  tx_busy |            |
          +------------+

          +------------+
    clk   |            |
    rst_n |   uart_rx  |<----- rx (serial in)
   rx     |            |
  rx_data |            |
  rx_valid|            |
rx_error  |            |
          +------------+

Loopback test: tx -----> rx
```

## Configuration (v1)

| Parameter | Value |
|-----------|-------|
| Data bits | 8 |
| Parity | None |
| Stop bits | 1 |
| Baud rate | Fixed (via BAUD_DIV parameter) |
| Clock | System clock |

## Test Scenarios

| ID | Test Name | Goal |
|----|-----------|------|
| T01 | test_reset | Verify idle state, flags cleared after reset |
| T02 | test_tx_basic | Transmit one byte, verify frame structure |
| T03 | test_rx_basic | Receive one clean frame, verify rx_valid and data |
| T04 | test_loopback_basic | TX->RX loopback, scoreboard verifies bytes |
| T05 | test_back_to_back | Multiple bytes without gaps |
| T06 | test_framing_error | Corrupt stop bit, expect frame_error |
| T07 | test_random_stream | Random bytes through loopback |
| T08 | test_special_patterns | 0x00, 0xFF, 0x55, 0xAA |

## Corner Cases

### 1. Framing Error
- Stop bit is low instead of high
- Should assert `frame_error`
- `rx_valid` should not assert

### 2. Back-to-Back Frames
- No idle time between frames
- Verify receiver handles continuous data

### 3. Special Data Patterns
- 0x00: All zeros (max consecutive 0s in data)
- 0xFF: All ones (max consecutive 1s in data)
- 0x55: Alternating 01010101
- 0xAA: Alternating 10101010

## Assertions

| Assertion | Description |
|-----------|-------------|
| tx_idle_high | TX line high when not transmitting |
| tx_busy_during_frame | tx_busy asserted during transmission |
| start_bit_low | Frame starts with falling edge |
| stop_bit_high | Stop bit must be high for valid frame |
| rx_valid_exclusive | rx_valid and frame_error mutually exclusive |

## Functional Coverage

| Coverpoint | Bins |
|------------|------|
| Data patterns | 0x00, 0xFF, 0x55, 0xAA, random |
| Operation | TX only, RX only, loopback |
| Frame status | valid, frame_error |
| Consecutive frames | single, back-to-back |

## Pass Criteria

1. All assertions pass
2. Scoreboard: all loopback bytes match
3. Coverage > 80% on all bins
4. Framing error detected correctly
5. No false positives on rx_valid

## Build Order

1. uart_tx.sv - transmitter module
2. uart_rx.sv - receiver module  
3. uart_tb.sv - testbench with scoreboard
4. Makefile - regression flow
