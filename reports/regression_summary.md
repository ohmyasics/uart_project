# UART Regression Summary

Environment used for the checked run:

- Simulator: Icarus Verilog 11.0
- Command: `make -C scripts ci`
- Wave dump: `waves/uart.vcd`

## What Was Checked

The regression covers reset behavior, basic TX shifting, manual RX frame injection, TX-to-RX loopback, back-to-back frames, bad stop-bit detection, a randomized frame stream, and common byte patterns. The scoreboard compares loopback receive data against the transmit stream.

## Current Result

```text
Summary: PASS=8 FAIL=0
SB: checks=32 errors=0
```

## Notes

This project keeps `BAUD_DIV` small so the regression runs quickly in CI. The same testbench structure can be reused with a larger divider for waveform inspection or with a real baud-rate generator in a larger SoC-level test.
