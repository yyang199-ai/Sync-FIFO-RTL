read_liberty lib/nangate45_typ.lib
read_verilog build/sync_fifo_nangate45.v
link_design sync_fifo
read_sdc constraints/sync_fifo.sdc

puts "========== BINARY SETUP =========="
report_checks -path_delay max -digits 4

puts "========== BINARY HOLD =========="
report_checks -path_delay min -digits 4
