#!/bin/bash
# conda activate eda_tools

WORK_DIR=work
RESULT_DIR=result

if [ "$1" = "-clean" ] || [ "$1" = "--clean" ]; then
    echo "Cleaning generated files in $WORK_DIR and $RESULT_DIR (preserving originals)..."
    rm -rf "$WORK_DIR"/* 2>/dev/null || true
    rm -rf "$RESULT_DIR"/* 2>/dev/null || true
    ./sim/run_sim.sh -clean
    echo "Clean complete."
    exit 0
fi

mkdir -p "$WORK_DIR" "$RESULT_DIR"

echo "================================================="
echo " Building EDA Auto-Tuning Optimizer (Python)..."
echo "================================================="

cat << 'EOF' > "$WORK_DIR/optimize_flow.py"
import os
import re
import json
import math
import subprocess
import shutil

# Directories (kept in sync with the wrapper script)
WORK_DIR = "work"
RESULT_DIR = "result"

# Ensure directories exist when running from Python
os.makedirs(WORK_DIR, exist_ok=True)
os.makedirs(RESULT_DIR, exist_ok=True)

# ==============================================================================
# CONFIGURATION
# ==============================================================================
LIB_FILE = os.path.join("lib", "scs130lp_tt_1.62_25_nldm.lib")
ORIGINAL_RTL = os.path.join("source", "counter_async_10stage.v")
TEMP_RTL = os.path.join(WORK_DIR, "counter_async_10stage_opt.v")

# Set the safety margin ratio here (e.g., 1.5 means Req delay >= 1.5 * Datapath delay)
MARGIN_RATIO = 1.5 

# AUTO-DETECT NUM_STAGES from Verilog file
def detect_num_stages(verilog_file):
    with open(verilog_file, 'r') as f:
        content = f.read()
    
    matches = re.findall(r'mp_stage(\d+)', content)
    if matches:
        max_stage = max(int(m) for m in matches)
        print(f"Auto-detected {max_stage} stages from {verilog_file}")
        return max_stage
    else:
        raise ValueError(f"Could not detect stages from {verilog_file}")

def detect_top_module(verilog_file):
    with open(verilog_file, 'r') as f:
        content = f.read()
    
    match = re.search(r'module\s+(\w+)\s*#?\s*\(', content)
    if match:
        return match.group(1)
    else:
        raise ValueError(f"Could not detect top module from {verilog_file}")

NUM_STAGES = detect_num_stages(ORIGINAL_RTL)
TOP_MODULE = detect_top_module(ORIGINAL_RTL)

# ==============================================================================
# PHASE 0: DYNAMIC DELAY CHARACTERIZATION
# ==============================================================================
def characterize_buffer():
    print("Characterizing scs130lp_buf_4 standard cell...")
    
    with open(os.path.join(WORK_DIR, 'single_buf.v'), 'w') as f:
        f.write("""
module single_buf (input a, output x);
    (* keep = 1 *) scs130lp_buf_4 my_buf (.A(a), .X(x));
endmodule
""")

    synth_buf_ys = os.path.join(WORK_DIR, 'synth_buf.ys')
    with open(synth_buf_ys, 'w') as f:
        f.write(f"""
read_liberty -lib {LIB_FILE}
read_verilog {os.path.join(WORK_DIR,'single_buf.v')}
hierarchy -check -top single_buf
synth -top single_buf
dfflibmap -liberty {LIB_FILE}
abc -liberty {LIB_FILE}
clean
write_verilog -noattr {os.path.join(RESULT_DIR,'synth_single_buf.v')}
""")

    sta_buf_tcl = os.path.join(WORK_DIR, 'sta_buf.tcl')
    with open(sta_buf_tcl, 'w') as f:
        f.write(f"""
read_liberty {LIB_FILE}
read_verilog {os.path.join(RESULT_DIR,'synth_single_buf.v')}
link_design single_buf
set_max_delay 10.0 -from [get_ports a] -to [get_ports x]
report_checks -path_delay max -from [get_ports a] -to [get_ports x] > {os.path.join(WORK_DIR,'buf_delay.rpt')}
exit
""")

    subprocess.run(f"yosys -s {synth_buf_ys}", shell=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    subprocess.run(f"sta -no_splash {sta_buf_tcl}", shell=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    unit_delay = 0.08 # Safe fallback
    if os.path.exists(os.path.join(WORK_DIR,'buf_delay.rpt')):
        with open(os.path.join(WORK_DIR,'buf_delay.rpt'), 'r') as f:
            for line in f:
                match = re.search(r'^\s*([0-9.]+)\s+data arrival time', line)
                if match:
                    unit_delay = float(match.group(1))
                    
    print(f" -> Buffer characterized. Base delay is: {unit_delay}ns\n")
    return unit_delay


# ==============================================================================
# SCRIPT GENERATORS
# ==============================================================================
def write_yosys_script():
    synth_opt_ys = os.path.join(WORK_DIR, 'synth_opt.ys')
    with open(synth_opt_ys, 'w') as f:
        f.write(f"""
read_liberty -lib {LIB_FILE}
read_verilog {os.path.join('source','MCEL.v')} {os.path.join('source','micropipeline.v')} {TEMP_RTL}
hierarchy -check -top {TOP_MODULE}

setattr -mod -set keep_hierarchy 1 MCEL
setattr -mod -set keep_hierarchy 1 *micropipeline*

synth -top {TOP_MODULE}
dfflibmap -liberty {LIB_FILE}
abc -liberty {LIB_FILE}
clean
write_verilog -noattr {os.path.join(RESULT_DIR,'synth_counter_opt.v')}
""")

def write_sta_script():
    sta_opt_tcl = os.path.join(WORK_DIR, 'sta_opt.tcl')
    with open(sta_opt_tcl, 'w') as f:
        f.write(f"""
read_liberty {LIB_FILE}
read_verilog {os.path.join(RESULT_DIR,'synth_counter_opt.v')}
link_design {TOP_MODULE}

set_case_analysis 1 [get_ports rst_n]

# Disable timing loops
""")
        for i in range(1, NUM_STAGES + 1):
            f.write(f"""catch {{ set_disable_timing -from A -to Y [get_cells mp_stage{i}/_02_] }}
catch {{ set_disable_timing -from A -to Y [get_cells mp_stage{i}/_03_] }}
catch {{ set_disable_timing -from A2 -to Y [get_cells mp_stage{i}/left/_2_] }}
catch {{ set_disable_timing -from A2 -to Y [get_cells mp_stage{i}/left/_3_] }}
catch {{ set_disable_timing -from A2 -to Y [get_cells mp_stage{i}/right/_2_] }}
catch {{ set_disable_timing -from A2 -to Y [get_cells mp_stage{i}/right/_3_] }}

""")
        
        f.write(f"""
# Sensitize forward paths
""")
        for i in range(1, NUM_STAGES + 1):
            f.write(f"""set_case_analysis 1 [get_pins mp_stage{i}/left/b]
set_case_analysis 1 [get_pins mp_stage{i}/right/b]
set_false_path -through [get_pins mp_stage{i}/left/b]
set_false_path -through [get_pins mp_stage{i}/right/b]

""")
        
        f.write(f"""
# Control path constraints
set_max_delay 100.0 -from [get_ports req_in] -to [get_ports req_out]
set_min_delay  10.0 -from [get_ports req_in] -to [get_ports req_out]

report_checks -path_delay min -from [get_ports req_in] -to [get_ports req_out] -format full > {os.path.join(WORK_DIR,'control_path.rpt')}

# Create virtual clocks for all stages
""")
        for i in range(1, NUM_STAGES + 1):
            f.write(f"""create_clock -name clk{i} -period 100.0 [get_pins mp_stage{i}/req_pre]
""")
        
        f.write(f"""
# Set datapath constraints between consecutive stages
""")
        for i in range(1, NUM_STAGES):
            f.write(f"""set_max_delay 0.0 -from [get_clocks clk{i}] -to [get_clocks clk{i+1}]
report_checks -path_delay max -from [get_clocks clk{i}] -to [get_clocks clk{i+1}] -format full > {os.path.join(WORK_DIR, f'data_path_{i}.rpt')}

""")
        
        f.write(f"""
    # Write SDF file with timing information
    write_sdf {os.path.join(RESULT_DIR,'synth_counter_opt.sdf')}

    exit
    """)

# ==============================================================================
# FLOW RUNNER & PARSER
# ==============================================================================
def modify_verilog(buffers):
    with open(ORIGINAL_RTL, 'r') as f:
        content = f.read()
    
    for i in range(1, NUM_STAGES + 1):
        pattern = r'(\.NUM_BUFFERS\s*\(\s*)(\d+)(\s*\)[^.]*?mp_stage' + str(i) + r'\s*\()'
        
        def repl(m):
            return m.group(1) + str(buffers[i]) + m.group(3)
            
        content, num_subs = re.subn(pattern, repl, content)
        if num_subs == 0:
            print(f"  [CRITICAL WARNING] Regex failed to update mp_stage{i}!")
            
    with open(TEMP_RTL, 'w') as f:
        f.write(content)

def run_iteration(buffers):
    modify_verilog(buffers)
    subprocess.run(f"yosys -s {os.path.join(WORK_DIR,'synth_opt.ys')}", shell=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    subprocess.run(f"sta -no_splash {os.path.join(WORK_DIR,'sta_opt.tcl')}", shell=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    arrival_times = {}
    control_rpt = os.path.join(WORK_DIR, 'control_path.rpt')
    if os.path.exists(control_rpt):
        with open(control_rpt, 'r') as f:
            for line in f:
                match = re.search(r'^\s*[0-9.]+\s+([0-9.]+)\s+[v\^]\s+(mp_stage\d+|req_out)', line)
                if match:
                    stage = match.group(2)
                    if stage not in arrival_times:
                        arrival_times[stage] = float(match.group(1))

    req_delays = {}
    for i in range(1, NUM_STAGES + 1):
        if i == 1:
            prev_stage = "mp_stage1"
        else:
            prev_stage = f"mp_stage{i}"
        
        if i == NUM_STAGES:
            next_stage = "req_out"
        else:
            next_stage = f"mp_stage{i+1}"
        
        prev_time = arrival_times.get(prev_stage, 0)
        next_time = arrival_times.get(next_stage, 0)
        req_delays[i] = round(next_time - prev_time, 2)

    dp_delays = {}
    for i in range(1, NUM_STAGES):
        max_arr = 0.0
        data_rpt = os.path.join(WORK_DIR, f'data_path_{i}.rpt')
        if os.path.exists(data_rpt):
            with open(data_rpt, 'r') as f:
                for line in f:
                    match = re.search(r'^\s*([0-9.]+)\s+data arrival time', line)
                    if match and float(match.group(1)) > max_arr:
                        max_arr = float(match.group(1))
        dp_delays[i] = round(max_arr, 2)
    
    dp_delays[NUM_STAGES] = 0.0
    
    return req_delays, dp_delays


# ==============================================================================
# MAIN OPTIMIZATION LOOP
# ==============================================================================
RED = "\033[31m"
BLUE = "\033[34m"
RESET = "\033[0m"

UNIT_DELAY = characterize_buffer()
write_yosys_script()
write_sta_script()

# Stage 1 is ALWAYS 0. We only optimize stages 2 through NUM_STAGES.
buffers = {i: 0 for i in range(1, NUM_STAGES + 1)}
iteration = 0

while True:
    print(f"[Iteration {iteration}] Evaluating Timing...")
    req_delays, dp_delays = run_iteration(buffers)
    
    # -----------------------------------------------------------------
    # SAVE BASELINE (PRE-OPTIMIZED) FILES ON ITERATION 0
    # -----------------------------------------------------------------
    if iteration == 0:
        print(f"  -> Saving pre-optimized baseline files to {RESULT_DIR}...")
        shutil.copy(os.path.join(RESULT_DIR, 'synth_counter_opt.v'), os.path.join(RESULT_DIR, 'preopt_synth_counter_opt.v'))
        
        sdf_path = os.path.join(RESULT_DIR, 'synth_counter_opt.sdf')
        if os.path.exists(sdf_path):
            shutil.copy(sdf_path, os.path.join(RESULT_DIR, 'preopt_synth_counter_opt.sdf'))
    # -----------------------------------------------------------------
            
    all_passed = True
    
    # We optimize stage_idx based on the datapath delay coming FROM the previous stage.
    for stage_idx in range(2, NUM_STAGES + 1):
        
        # The datapath driving this stage comes from (stage_idx - 1)
        driving_dp_delay = dp_delays[stage_idx - 1]
        
        # Use the newly defined MARGIN_RATIO
        target = round(MARGIN_RATIO * driving_dp_delay, 2)
        
        # The request delay THROUGH this stage
        current_req_delay = req_delays[stage_idx]
        
        if current_req_delay < target:
            all_passed = False
            shortfall = target - current_req_delay
            
            needed = math.ceil(shortfall / UNIT_DELAY)
            if needed < 1: needed = 1 
            
            print(f"  Stage {stage_idx} {RED}VIOLATION{RESET}: Req ({current_req_delay}ns) < {MARGIN_RATIO} * DP_from_prev ({target}ns)")
            print(f"    -> Shortfall: {round(shortfall,2)}ns. Using unit delay ({UNIT_DELAY}ns). Inserting {needed} buffers...")
            
            buffers[stage_idx] += needed
        else:
            print(f"  Stage {stage_idx} {BLUE}PASSED{RESET}: Req ({current_req_delay}ns) >= Target ({target}ns)")

    if all_passed:
        print("\nSUCCESS: All datapaths safely bundled! Generating JSON and SDF...")
        
        stages_data = []
        for i in range(1, NUM_STAGES + 1):
            if i == 1:
                req_pre = "req_in"
                ack_pre = "ack_in"
                din = "count_in"
            else:
                req_pre = f"req_mid[{i-2}]"
                ack_pre = f"ack_mid[{i-2}]"
                din = f"count_mid[{2*(i-1)-1}]"
            
            if i == NUM_STAGES:
                req_post = "req_out"
                ack_post = "ack_out"
                dout = "count_out"
            else:
                req_post = f"req_mid[{i-1}]"
                ack_post = f"ack_mid[{i-1}]"
                dout = f"count_mid[{2*i}]"
            
            stages_data.append({
                "instance_name": f"mp_stage{i}",
                "req_pre": req_pre,
                "ack_pre": ack_pre,
                "req_post": req_post,
                "ack_post": ack_post,
                "din": din,
                "dout": dout,
                "req_delay": req_delays[i],
                "delay_inserted": buffers[i]
            })
        
        data_paths_data = []
        for i in range(1, NUM_STAGES):
            data_paths_data.append({
                "from": f"count_mid[{2*i-1}]",
                "to": f"count_mid[{2*i}]",
                "delay": f"{dp_delays[i]}ns"
            })
        
        output_data = {
          "num_stages": NUM_STAGES,
          "stages": stages_data,
          "data_paths": data_paths_data
        }
        
        with open(os.path.join(RESULT_DIR,'pipeline_structure.json'), 'w') as f:
            json.dump(output_data, f, indent=2)
        print(f"Done! Optimization complete. See {os.path.join(RESULT_DIR,'pipeline_structure.json')} and {os.path.join(RESULT_DIR,'synth_counter_opt.sdf')}")
        break
        
    iteration += 1
EOF

# Execute the optimizer loop
python3 "$WORK_DIR/optimize_flow.py"