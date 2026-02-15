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
│   ├── uart_tx.sv    # Transmitter module
│   └── uart_rx.sv    # Receiver module
├── tb/
│   └── uart_tb.sv    # Testbench with scoreboard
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

## Test Results

```
========================================
  Summary: PASS=11 FAIL=0
========================================
```

## Changelog

### v1.0 - Feb 15, 2026
- Initial implementation
- TX and RX modules
- Loopback testbench
- Scoreboard verification