read_liberty lib/nangate45_typ.lib
read_verilog build/sync_fifo_write_oh_nangate45.v
link_design sync_fifo
read_sdc constraints/sync_fifo.sdc

puts "========== TOP 10 SETUP PATHS =========="
report_checks -path_delay max -group_path_count 10

puts "========== TOP 10 HOLD PATHS =========="
report_checks -path_delay min -group_path_count 10
