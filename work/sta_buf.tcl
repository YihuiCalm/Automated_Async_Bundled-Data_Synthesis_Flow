
read_liberty lib/scs130lp_tt_1.62_25_nldm.lib
read_verilog result/synth_single_buf.v
link_design single_buf
set_max_delay 10.0 -from [get_ports a] -to [get_ports x]
report_checks -path_delay max -from [get_ports a] -to [get_ports x] > work/buf_delay.rpt
exit
