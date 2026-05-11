
read_liberty lib/scs130lp_tt_1.62_25_nldm.lib
read_verilog result/synth_counter_opt.v
link_design counter_async_10stage

set_case_analysis 1 [get_ports rst_n]

# Disable timing loops
catch { set_disable_timing -from A -to Y [get_cells mp_stage1/_02_] }
catch { set_disable_timing -from A -to Y [get_cells mp_stage1/_03_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage1/left/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage1/left/_3_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage1/right/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage1/right/_3_] }

catch { set_disable_timing -from A -to Y [get_cells mp_stage2/_02_] }
catch { set_disable_timing -from A -to Y [get_cells mp_stage2/_03_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage2/left/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage2/left/_3_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage2/right/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage2/right/_3_] }

catch { set_disable_timing -from A -to Y [get_cells mp_stage3/_02_] }
catch { set_disable_timing -from A -to Y [get_cells mp_stage3/_03_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage3/left/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage3/left/_3_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage3/right/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage3/right/_3_] }

catch { set_disable_timing -from A -to Y [get_cells mp_stage4/_02_] }
catch { set_disable_timing -from A -to Y [get_cells mp_stage4/_03_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage4/left/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage4/left/_3_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage4/right/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage4/right/_3_] }

catch { set_disable_timing -from A -to Y [get_cells mp_stage5/_02_] }
catch { set_disable_timing -from A -to Y [get_cells mp_stage5/_03_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage5/left/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage5/left/_3_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage5/right/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage5/right/_3_] }

catch { set_disable_timing -from A -to Y [get_cells mp_stage6/_02_] }
catch { set_disable_timing -from A -to Y [get_cells mp_stage6/_03_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage6/left/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage6/left/_3_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage6/right/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage6/right/_3_] }

catch { set_disable_timing -from A -to Y [get_cells mp_stage7/_02_] }
catch { set_disable_timing -from A -to Y [get_cells mp_stage7/_03_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage7/left/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage7/left/_3_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage7/right/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage7/right/_3_] }

catch { set_disable_timing -from A -to Y [get_cells mp_stage8/_02_] }
catch { set_disable_timing -from A -to Y [get_cells mp_stage8/_03_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage8/left/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage8/left/_3_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage8/right/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage8/right/_3_] }

catch { set_disable_timing -from A -to Y [get_cells mp_stage9/_02_] }
catch { set_disable_timing -from A -to Y [get_cells mp_stage9/_03_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage9/left/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage9/left/_3_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage9/right/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage9/right/_3_] }

catch { set_disable_timing -from A -to Y [get_cells mp_stage10/_02_] }
catch { set_disable_timing -from A -to Y [get_cells mp_stage10/_03_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage10/left/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage10/left/_3_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage10/right/_2_] }
catch { set_disable_timing -from A2 -to Y [get_cells mp_stage10/right/_3_] }


# Sensitize forward paths
set_case_analysis 1 [get_pins mp_stage1/left/b]
set_case_analysis 1 [get_pins mp_stage1/right/b]
set_false_path -through [get_pins mp_stage1/left/b]
set_false_path -through [get_pins mp_stage1/right/b]

set_case_analysis 1 [get_pins mp_stage2/left/b]
set_case_analysis 1 [get_pins mp_stage2/right/b]
set_false_path -through [get_pins mp_stage2/left/b]
set_false_path -through [get_pins mp_stage2/right/b]

set_case_analysis 1 [get_pins mp_stage3/left/b]
set_case_analysis 1 [get_pins mp_stage3/right/b]
set_false_path -through [get_pins mp_stage3/left/b]
set_false_path -through [get_pins mp_stage3/right/b]

set_case_analysis 1 [get_pins mp_stage4/left/b]
set_case_analysis 1 [get_pins mp_stage4/right/b]
set_false_path -through [get_pins mp_stage4/left/b]
set_false_path -through [get_pins mp_stage4/right/b]

set_case_analysis 1 [get_pins mp_stage5/left/b]
set_case_analysis 1 [get_pins mp_stage5/right/b]
set_false_path -through [get_pins mp_stage5/left/b]
set_false_path -through [get_pins mp_stage5/right/b]

set_case_analysis 1 [get_pins mp_stage6/left/b]
set_case_analysis 1 [get_pins mp_stage6/right/b]
set_false_path -through [get_pins mp_stage6/left/b]
set_false_path -through [get_pins mp_stage6/right/b]

set_case_analysis 1 [get_pins mp_stage7/left/b]
set_case_analysis 1 [get_pins mp_stage7/right/b]
set_false_path -through [get_pins mp_stage7/left/b]
set_false_path -through [get_pins mp_stage7/right/b]

set_case_analysis 1 [get_pins mp_stage8/left/b]
set_case_analysis 1 [get_pins mp_stage8/right/b]
set_false_path -through [get_pins mp_stage8/left/b]
set_false_path -through [get_pins mp_stage8/right/b]

set_case_analysis 1 [get_pins mp_stage9/left/b]
set_case_analysis 1 [get_pins mp_stage9/right/b]
set_false_path -through [get_pins mp_stage9/left/b]
set_false_path -through [get_pins mp_stage9/right/b]

set_case_analysis 1 [get_pins mp_stage10/left/b]
set_case_analysis 1 [get_pins mp_stage10/right/b]
set_false_path -through [get_pins mp_stage10/left/b]
set_false_path -through [get_pins mp_stage10/right/b]


# Control path constraints
set_max_delay 100.0 -from [get_ports req_in] -to [get_ports req_out]
set_min_delay  10.0 -from [get_ports req_in] -to [get_ports req_out]

report_checks -path_delay min -from [get_ports req_in] -to [get_ports req_out] -format full > work/control_path.rpt

# Create virtual clocks for all stages
create_clock -name clk1 -period 100.0 [get_pins mp_stage1/req_pre]
create_clock -name clk2 -period 100.0 [get_pins mp_stage2/req_pre]
create_clock -name clk3 -period 100.0 [get_pins mp_stage3/req_pre]
create_clock -name clk4 -period 100.0 [get_pins mp_stage4/req_pre]
create_clock -name clk5 -period 100.0 [get_pins mp_stage5/req_pre]
create_clock -name clk6 -period 100.0 [get_pins mp_stage6/req_pre]
create_clock -name clk7 -period 100.0 [get_pins mp_stage7/req_pre]
create_clock -name clk8 -period 100.0 [get_pins mp_stage8/req_pre]
create_clock -name clk9 -period 100.0 [get_pins mp_stage9/req_pre]
create_clock -name clk10 -period 100.0 [get_pins mp_stage10/req_pre]

# Set datapath constraints between consecutive stages
set_max_delay 0.0 -from [get_clocks clk1] -to [get_clocks clk2]
report_checks -path_delay max -from [get_clocks clk1] -to [get_clocks clk2] -format full > work/data_path_1.rpt

set_max_delay 0.0 -from [get_clocks clk2] -to [get_clocks clk3]
report_checks -path_delay max -from [get_clocks clk2] -to [get_clocks clk3] -format full > work/data_path_2.rpt

set_max_delay 0.0 -from [get_clocks clk3] -to [get_clocks clk4]
report_checks -path_delay max -from [get_clocks clk3] -to [get_clocks clk4] -format full > work/data_path_3.rpt

set_max_delay 0.0 -from [get_clocks clk4] -to [get_clocks clk5]
report_checks -path_delay max -from [get_clocks clk4] -to [get_clocks clk5] -format full > work/data_path_4.rpt

set_max_delay 0.0 -from [get_clocks clk5] -to [get_clocks clk6]
report_checks -path_delay max -from [get_clocks clk5] -to [get_clocks clk6] -format full > work/data_path_5.rpt

set_max_delay 0.0 -from [get_clocks clk6] -to [get_clocks clk7]
report_checks -path_delay max -from [get_clocks clk6] -to [get_clocks clk7] -format full > work/data_path_6.rpt

set_max_delay 0.0 -from [get_clocks clk7] -to [get_clocks clk8]
report_checks -path_delay max -from [get_clocks clk7] -to [get_clocks clk8] -format full > work/data_path_7.rpt

set_max_delay 0.0 -from [get_clocks clk8] -to [get_clocks clk9]
report_checks -path_delay max -from [get_clocks clk8] -to [get_clocks clk9] -format full > work/data_path_8.rpt

set_max_delay 0.0 -from [get_clocks clk9] -to [get_clocks clk10]
report_checks -path_delay max -from [get_clocks clk9] -to [get_clocks clk10] -format full > work/data_path_9.rpt


    # Write SDF file with timing information
    write_sdf result/synth_counter_opt.sdf

    exit
    