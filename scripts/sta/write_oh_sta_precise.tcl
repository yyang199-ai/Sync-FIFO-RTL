read_liberty lib/nangate45_typ.lib

read_verilog build/sync_fifo_write_oh_nangate45.v

link_design sync_fifo

read_sdc constraints/sync_fifo.sdc

puts "========== WRITE ONE-HOT SETUP =========="
report_checks -path_delay max -digits 4

puts "========== WRITE ONE-HOT HOLD =========="
report_checks -path_delay min -digits 4
