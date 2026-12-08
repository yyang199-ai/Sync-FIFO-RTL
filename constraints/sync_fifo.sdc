# =========================================
# Sync FIFO Timing Constraints
# Target Clock: 100 MHz
# =========================================

# 1. Clock definition
create_clock -name core_clk -period 10.000 [get_ports clk]

# 2. Clock uncertainty
set_clock_uncertainty 0.100 [get_clocks core_clk]

# 3. Input delays
set_input_delay -clock core_clk -max 1.000 \
[get_ports {rst wr_en rd_en din[*]}]

set_input_delay -clock core_clk -min 0.200 \
[get_ports {rst wr_en rd_en din[*]}]

# 4. Output delays
set_output_delay -clock core_clk -max 1.000 \
[get_ports {dout[*] full empty}]

set_output_delay -clock core_clk -min 0.200 \
[get_ports {dout[*] full empty}]

# 5. Output load (pF)
set_load 0.050 [get_ports {dout[*] full empty}]
