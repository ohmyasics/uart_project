# UART Verification Makefile

IV = iverilog
VVP = vvp
TB = ../tb/uart_tb.sv
RTL = ../rtl/uart_tx.sv ../rtl/uart_rx.sv
WAVES = ../waves
SIM = $(WAVES)/uart.out

.PHONY: all clean compile regress ci

all: compile

compile:
	@mkdir -p $(WAVES)
	$(IV) -g2012 -o $(SIM) $(TB) $(RTL)
	@echo "Compilation complete."

regress: compile
	@echo "Running full regression..."
	@echo ""
	$(VVP) $(SIM) 2>&1 | tee $(WAVES)/regress.log
	@echo ""
	@echo "Checking for failures..."
	@if grep -q "ALL PASSED" $(WAVES)/regress.log && ! grep -q "FAILED\|ERROR" $(WAVES)/regress.log; then \
		echo "REGRESSION PASSED"; \
	else \
		echo "REGRESSION FAILED"; \
		exit 1; \
	fi

ci: regress

test_smoke: compile
	@echo "Running smoke test..."
	$(VVP) $(SIM) 2>&1 | head -50

waves:
	gtkwave $(WAVES)/uart.vcd

clean:
	rm -f $(SIM) $(WAVES)/*.vcd $(WAVES)/*.log
	@echo "Cleaned."
