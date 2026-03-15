# UART Project

UART transmitter and receiver implementation in SystemVerilog with verification suite.

## Frame Format (8N1)

```
Idle (High) | Start (Low) | D0 | D1 | D2 | D3 | D4 | D5 | D6 | D7 | Stop (High) | Idle
```

- 1 start bit (low)
- 8 data bits (LSB first)
- 1 stop bit (high)
- No parity

## Files

```
uart_project/
├── rtl/
│   ├── uart_tx.sv    # Transmitter with SVA assertions
│   └── uart_rx.sv    # Receiver with SVA assertions
├── tb/
│   ├── uart_if.sv    # SystemVerilog interface
│   └── uart_tb.sv    # Testbench with coverage
├── docs/
│   └── testplan.md
├── scripts/
│   └── Makefile
└── waves/
    └── uart.gtkw     # GTKWave save file
```

## Running Simulation

```bash
cd tb
iverilog -g2012 -o uart_sim ../rtl/uart_tx.sv ../rtl/uart_rx.sv uart_tb.sv
vvp uart_sim
```

## Module Interfaces

### uart_tx
| Signal | Direction | Description |
|--------|-----------|-------------|
| tx_en | input | Start transmission |
| tx_data[7:0] | input | Data to send |
| tx_busy | output | Transmission active |
| tx | output | Serial output line |

### uart_rx
| Signal | Direction | Description |
|--------|-----------|-------------|
| rx | input | Serial input line |
| rx_data[7:0] | output | Received byte |
| rx_valid | output | Valid data pulse |
| frame_error | output | Stop bit mismatch |

## SystemVerilog Interface

`uart_if.sv` provides:
- TX and RX driver modports
- Monitor modport for observation
- Clocking blocks for cycle-accurate timing
- Error injection signals for frame_error test

## SVA Assertions (RTL)

| Module | Assertion | Property |
|--------|-----------|----------|
| uart_tx | tx_idle_high | TX high when stable in IDLE |
| uart_tx | tx_en_exclusive | tx_en ignored when busy |
| uart_rx | rx_valid_exclusive | rx_valid and frame_error never both high |

## Test Suite

| ID | Test | Description |
|----|------|-------------|
| T01 | test_reset | Reset state verification |
| T02 | test_tx_basic | Single byte TX |
| T03 | test_rx_basic | Manual frame injection |
| T04 | test_loopback | TX->RX with scoreboard |
| T05 | test_back_to_back | Consecutive frames |
| T06 | test_framing_error | Bad stop bit detection |
| T07 | test_random | Random data stream |
| T08 | test_special_patterns | Corner case data |

## Functional Coverage

| Coverpoint | Description |
|------------|-------------|
| TX frames | Total transmissions |
| TX data patterns | 0x00, 0xFF, 0x55, 0xAA |
| RX valid bytes | Successful receptions |
| RX data patterns | Received corner cases |
| Frame errors | Bad stop bit count |
| Multi-frame | Back-to-back sequences |
| tx_en_when_busy | Should stay at 0 |

## Test Results

```
========================================
  Summary: PASS=8 FAIL=0
  ALL PASSED
========================================
TX: frames=32 00=1 FF=1 55=2 AA=3
RX: valid=34 err=1 multi=1
RX data: 00=1 FF=1 55=2 AA=3
SB: checks=32 errors=0
```

## Changelog

### v1.2 - Mar 15, 2026
- Added SystemVerilog interface with clocking blocks
- Expanded functional coverage (TX data patterns)
- Added SVA-style assertions with proper disable conditions
- Cleaner testbench structure

### v1.1 - Feb 16, 2026
- Added GTKWave save file with signal grouping

### v1.0 - Feb 15, 2026
- Initial TX/RX implementation
- 8 directed tests with scoreboard
- Frame error injection
- Basic coverage counters
