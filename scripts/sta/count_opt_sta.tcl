read_liberty lib/nangate45_typ.lib
read_verilog build/sync_fifo_count_opt_nangate45.v
link_design sync_fifo
read_sdc constraints/sync_fifo.sdc

puts "========== V2 TOGGLE COUNTER SETUP =========="
report_checks -path_delay max

puts "========== V2 TOGGLE COUNTER HOLD =========="
report_checks -path_delay min
