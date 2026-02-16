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
│   ├── uart_tx.sv    # Transmitter module with assertions
│   └── uart_rx.sv    # Receiver module with assertions
├── tb/
│   └── uart_tb.sv    # Testbench with scoreboard & coverage
├── docs/
│   └── testplan.md   # Verification test plan
├── scripts/
│   └── Makefile      # Regression runner
└── waves/            # Simulation output
```

## Running Simulation

```bash
cd scripts
make compile
make regress
make waves
```

## Modules

### uart_tx
- `tx_en` - Start transmission
- `tx_data[7:0]` - Data to send
- `tx_busy` - Transmission in progress
- `tx` - Serial output

### uart_rx
- `rx` - Serial input
- `rx_data[7:0]` - Received data
- `rx_valid` - Data valid pulse
- `frame_error` - Stop bit error

## Assertions

| Module | Assertion | Description |
|--------|-----------|-------------|
| uart_tx | tx_idle_high | TX line high when not busy |
| uart_rx | rx_valid_exclusive | rx_valid and frame_error mutually exclusive |

## Test Suite

| ID | Test | Description |
|----|------|-------------|
| T01 | test_reset | Reset state verification |
| T02 | test_tx_basic | Single byte transmission |
| T03 | test_rx_basic | Single byte reception |
| T04 | test_loopback_basic | TX->RX loopback verification |
| T05 | test_back_to_back | Multiple consecutive frames |
| T06 | test_framing_error | Bad stop bit detection |
| T07 | test_random_stream | Random data verification |
| T08 | test_special_patterns | 0x00, 0xFF, 0x55, 0xAA patterns |

## Functional Coverage

- TX frame count
- RX valid byte count
- Frame error detection
- Multi-frame sessions
- Special data patterns (0x00, 0xFF, 0x55, 0xAA)

## Test Results

```
========================================
  Summary: PASS=8 FAIL=0
  ALL TESTS PASSED
========================================
Scoreboard:      32 checks
TX frames:       32
RX valid bytes:  34
Frame errors:    1
```

## Changelog

### v1.1 - Feb 16, 2026
- Added GTKWave save file with pre-configured signals

### v1.0 - Feb 15, 2026
- Initial implementation
- TX and RX modules with FSM
- 8 directed tests
- Scoreboard verification
- Frame error injection and detection
- Functional coverage counters
- RTL assertions