read_liberty lib/nangate45_typ.lib
read_verilog build/sync_fifo_onehot_nangate45.v
link_design sync_fifo
read_sdc constraints/sync_fifo.sdc

puts "========== ONEHOT SETUP =========="
report_checks -path_delay max -digits 4

puts "========== ONEHOT HOLD =========="
report_checks -path_delay min -digits 4
