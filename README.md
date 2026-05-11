# Automated Async Bundled-Data Synthesis Flow

Final project for **ENEE759U: CAD of Digital Design** (UMD, Spring 2026), taught by **Prof. Cunxi Yu** ([website](https://ycunxi.github.io/cunxiyu/)).

This flow automatically analyzes an asynchronous micropipeline design, inserts delay buffers where needed, synthesizes the result, and produces timing-aware outputs (optimized Verilog, SDF, and a JSON description of the pipeline).

---

## Table of Contents

1. [How It Works](#how-it-works)
2. [Project Structure](#project-structure)
3. [Prerequisites](#prerequisites)
4. [Verilog Input Requirements](#verilog-input-requirements)
5. [Usage](#usage)
6. [PDK / Buffer Cell Configuration](#pdk--buffer-cell-configuration)
7. [Output Files](#output-files)
8. [Simulation and Comparison](#simulation-and-comparison)
9. [Example Run (10-Stage Demo)](#example-run-10-stage-demo)
10. [Troubleshooting](#troubleshooting)
11. [License & Contact](#license--contact)

---

## How It Works

1. **Autodetect topology** — counts `mp_stageN` instances in the top module.
2. **Characterize the buffer cell** — synthesizes a tiny wrapper and runs STA so the unit delay adapts to the PDK/liberty.
3. **Iteratively optimize** — modifies a temporary Verilog copy, runs synthesis + STA, computes Request and Datapath delays, and inserts buffer cells until every stage meets the safety target (`Req >= 1.5 * DP`).
4. **Emit results** — final synthesized Verilog and SDF go into `result/`, along with `pipeline_structure.json` describing stages and inserted delays.

---

## Project Structure

```
Automated_Async_Bundled-Data_Synthesis_Flow/
├── README.md                          # This file
├── run_flow.sh                        # Main flow wrapper script
│
├── source/                            # User-provided Verilog source files
│   ├── MCEL.v                         # Memory cell abstraction
│   ├── micropipeline.v                # Micropipeline stage module
│   └── counter_async_10stage.v        # Top-level async counter design
│
├── lib/                               # PDK Liberty and cell definitions
│   ├── scs130lp_buf_4.v               # Buffer cell Verilog model
│   └── scs130lp_tt_1.62_25_nldm.lib   # Liberty timing library (sky130_lp)
│
├── sim/                               # Simulation files and testbench
│   ├── tb_counter_async_10stage.v     # Testbench module
│   ├── run_sim.sh                     # Simulation runner script
│   ├── result/                        # Pre/post-optimization simulation outputs
│   ├── waveform/                      # Generated waveform files (.trn, .vcd)
│   ├── xcelium.d/                     # Xcelium simulator internals
│   ├── work/                          # Simulation compilation artifacts
│   └── xmverilog.log                  # Simulator log
│
├── work/                              # Auto-generated temporary working directory
│   ├── optimize_flow.py               # Generated Python flow script
│   ├── synth_opt.ys                   # Yosys synthesis script
│   ├── sta_opt.tcl                    # STA tool script
│   ├── *.rpt                          # Timing analysis reports
│   ├── *_opt.v                        # Intermediate Verilog iterations
│   └── CMake* / Makefile              # Build artifacts (if applicable)
│
└── result/                            # Final output directory (auto-generated)
    ├── synth_counter_opt.v            # Final synthesized Verilog (with buffers)
    ├── synth_counter_opt.sdf          # Final SDF timing data
    ├── preopt_synth_counter_opt.v     # Pre-optimization Verilog (0 buffers)
    ├── preopt_synth_counter_opt.sdf   # Pre-optimization SDF
    ├── synth_single_buf.v             # Buffer characterization synthesis output
    └── pipeline_structure.json        # JSON description of pipeline stages & delays
```

### Key Files

| Path | Role |
|------|------|
| `run_flow.sh` | Main wrapper. Creates `work/` and `result/`, supports `-clean`, generates `work/optimize_flow.py`, and runs it. |
| `source/` | **User-provided.** Place original Verilog sources here (e.g. `MCEL.v`, `micropipeline.v`, top-level RTL). |
| `lib/` | **User-provided.** Place the PDK Liberty `.lib` file(s) here. |
| `work/` | Auto-generated. Holds the generated `optimize_flow.py`, `*.ys`, `*.tcl`, RTL copies, and reports. |
| `result/` | Auto-generated. Holds final synthesized Verilog, SDF, and `pipeline_structure.json`. |

---

## Prerequisites

- **Python 3** (uses standard library modules only: `json`, `re`, `os`, `subprocess`, `math`).
- **Yosys** — synthesis tool, must support `-s` script usage. Install from <https://yosyshq.net/yosys/>.
- **`sta`** — a static timing analysis binary on `PATH` (the script invokes `sta -no_splash`).
- **Conda (optional)** — `run_flow.sh` references `conda activate eda_tools`. Not required if `yosys` and `sta` are already on your `PATH`.

---

## Verilog Input Requirements

The script auto-detects stages by searching for instance names matching `mp_stageN` (e.g. `mp_stage1`, `mp_stage2`, ...). Each `mp_stageX` instance must include a `.NUM_BUFFERS(<number>)` parameter so the regex can locate and update it.

Example pattern:

```verilog
micropipeline #(
    .DATA_WIDTH(BIT_WIDTH),
    .NUM_BUFFERS(0)
) mp_stage1 (
    .rst_n(rst_n),
    .req_pre(req_in),
    .ack_pre(ack_in),
    .req_post(req_mid[0]),
    .ack_post(ack_mid[0]),
    .din(count_in),
    .dout(count_mid[0])
);
```

> Keep `.NUM_BUFFERS(...)` near the instance so the regex can match it. If your coding style differs, adjust the regex in `work/optimize_flow.py` after the first run.

---

## Usage

1. Place your original Verilog files in `source/` and the Liberty file in `lib/`.
2. Make the wrapper executable:

   ```bash
   chmod +x run_flow.sh
   ```

3. Run the flow:

   ```bash
   ./run_flow.sh
   ```

4. To clean generated outputs (only removes `work/*` and `result/*`):

   ```bash
   ./run_flow.sh -clean
   ```

The script creates `work/` (temporary) and `result/` (final) directories. To change PDK details, edit `work/optimize_flow.py` after the first run or replace files in `lib/` / `source/`.

### Manually Overriding Buffer Counts

The tool predicts buffer counts and writes them into the temporary RTL copy at `work/counter_async_10stage_opt.v`. To override:

- Edit that file directly before running the Python script, **or**
- Modify the dictionary initialization in `work/optimize_flow.py` (the line `buffers = {i: 0 for i in ...}`).

---

## PDK / Buffer Cell Configuration

By default the flow uses:

- **Buffer cell:** `scs130lp_buf_4`
- **Liberty file:** `lib/scs130lp_tt_1.62_25_nldm.lib` (sky130_lp standard cells)

To switch PDKs or buffer cells:

1. Place the new Liberty file in `lib/`.
2. Update `LIB_FILE` in `work/optimize_flow.py`.
3. Edit the `single_buf.v` wrapper inside `work/optimize_flow.py` to instantiate your preferred buffer cell.
4. Re-run the flow — it will re-characterize the unit delay against the new PDK.

---

## Output Files

### `result/` (final)

| File | Description |
|------|-------------|
| `preopt_synth_counter_opt.v` | Synthesized Verilog **before** buffer optimization (iteration 0, zero buffers) |
| `preopt_synth_counter_opt.sdf` | SDF timing data before optimization |
| `synth_counter_opt.v` | Synthesized Verilog **after** buffer optimization |
| `synth_counter_opt.sdf` | SDF timing data after optimization |
| `pipeline_structure.json` | JSON describing stage delays and inserted buffers |

### `work/` (intermediate)

| File | Description |
|------|-------------|
| `synth_opt.ys`, `sta_opt.tcl` | Generated scripts used by Yosys and STA |
| `data_path_*.rpt`, `control_path.rpt` | Per-iteration timing reports |
| `*_opt.v` | Intermediate RTL copies updated each iteration |

---

## Simulation and Comparison

The `sim/` folder contains gate-level simulation infrastructure for comparing pre- and post-optimization designs. `run_sim.sh` automates SDF annotation and gate-level simulation using Xcelium.

### Key Files

- `sim/tb_counter_async_10stage.v` — testbench for the async counter design.
- `sim/run_sim.sh` — automated simulation wrapper.
- `sim/work/` — temporary working directory for compilation/simulation artifacts.
- `sim/waveform/` — generated waveform databases (`.trn` files for SimVision).

### Usage

```bash
cd sim/
./run_sim.sh {-preopt | -postopt | -clean}
```

| Option | Action |
|--------|--------|
| `-preopt` | Simulate the iteration-0 (pre-buffer-insertion) netlist with its SDF. |
| `-postopt` | Simulate the final optimized netlist with its SDF. |
| `-clean` | Remove `sim/work/`, simulator logs, and waveform directories. |

### What `run_sim.sh` Does

1. Pre-compiles the SDF file into Xcelium-compatible format (`.X` file).
2. Compiles the PDK standard cells and the target netlist (gates only — no behavioral modules).
3. Elaborates the testbench with SDF annotation at elaboration time.
4. Runs gate-level simulation with timing delays from the SDF applied.
5. Captures timing info to a log and tags the waveform output.
6. Saves the waveform as `work/tb_counter_async_10stage_<tag>.trn` (`<tag>` = `preopt` or `postopt`).

### Per-Run Output Files

| File | Description |
|------|-------------|
| `work/sdf_annotate_<tag>.log` | SDF annotation report (shows how delays were applied) |
| `work/timingdump_<tag>.log` | Timing delays actually applied by the simulator |
| `work/tb_counter_async_10stage_<tag>.trn` | Waveform database for SimVision |

### Viewing Waveforms

```bash
simvision work/tb_counter_async_10stage_preopt.trn &    # Pre-optimization
simvision work/tb_counter_async_10stage_postopt.trn &   # Post-optimization
```

### Example Workflow

```bash
cd sim/

# Clean any prior runs
./run_sim.sh -clean

# Simulate pre-optimization version (zero buffers inserted)
./run_sim.sh -preopt
simvision work/tb_counter_async_10stage_preopt.trn &

# Simulate post-optimization version (with buffers)
./run_sim.sh -postopt
simvision work/tb_counter_async_10stage_postopt.trn &

# Compare waveforms to see timing improvements
```

### Simulation Prerequisites

- **Xcelium** simulator (provides `xmverilog`, `xmsdfc`).
- **SimVision** waveform viewer (shipped with Xcelium).
- PDK standard cell Verilog models (path configured via `PDK_CELLS_DIR` in `run_sim.sh`).
- Synthesized netlists and SDF files from the main flow (in `result/`).

### Notes

- The script assumes PDK cells live at `/export1/pdk/cadskywaterpdk/S130IP/DIG/current/scs130lp/verilog/`. If yours differs, edit `PDK_CELLS_DIR` in `run_sim.sh`.
- Each run tags outputs with `-preopt` or `-postopt` to avoid collisions.
- Use `./run_sim.sh -clean` to reset between iterations.

---

## Example Run (10-Stage Demo)

Below is the actual terminal transcript from running `./run_flow.sh` on the included 10-stage demo inside the `eda_tools` conda environment. The flow auto-detected 10 stages and iteratively inserted buffers until timing closed.

```
=================================================
 Building EDA Auto-Tuning Optimizer (Python)...
=================================================
Auto-detected 10 stages from source/counter_async_10stage.v
Characterizing scs130lp_buf_4 standard cell...
 -> Buffer characterized. Base delay is: 0.08ns

[Iteration 0] Evaluating Timing...
  Stage 1 VIOLATION: Req (0.27ns) < 1.5 * DP (1.81ns)
    -> Shortfall: 1.54ns. Using unit delay (0.08ns). Inserting 20 buffers...
  Stage 2 VIOLATION: Req (0.28ns) < 1.5 * DP (1.91ns)
    -> Shortfall: 1.63ns. Using unit delay (0.08ns). Inserting 21 buffers...
  Stage 3 VIOLATION: Req (0.28ns) < 1.5 * DP (1.91ns)
    -> Shortfall: 1.63ns. Using unit delay (0.08ns). Inserting 21 buffers...
  Stage 4 VIOLATION: Req (0.28ns) < 1.5 * DP (1.91ns)
    -> Shortfall: 1.63ns. Using unit delay (0.08ns). Inserting 21 buffers...
  Stage 5 VIOLATION: Req (0.27ns) < 1.5 * DP (1.91ns)
    -> Shortfall: 1.64ns. Using unit delay (0.08ns). Inserting 21 buffers...
  Stage 6 VIOLATION: Req (0.28ns) < 1.5 * DP (1.91ns)
    -> Shortfall: 1.63ns. Using unit delay (0.08ns). Inserting 21 buffers...
  Stage 7 VIOLATION: Req (0.28ns) < 1.5 * DP (1.91ns)
    -> Shortfall: 1.63ns. Using unit delay (0.08ns). Inserting 21 buffers...
  Stage 8 VIOLATION: Req (0.28ns) < 1.5 * DP (1.91ns)
    -> Shortfall: 1.63ns. Using unit delay (0.08ns). Inserting 21 buffers...
  Stage 9 VIOLATION: Req (0.28ns) < 1.5 * DP (1.91ns)
    -> Shortfall: 1.63ns. Using unit delay (0.08ns). Inserting 21 buffers...
[Iteration 1] Evaluating Timing...
  Stage 1 VIOLATION: Req (1.48ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.36ns. Using unit delay (0.08ns). Inserting 5 buffers...
  Stage 2 VIOLATION: Req (1.55ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.29ns. Using unit delay (0.08ns). Inserting 4 buffers...
  Stage 3 VIOLATION: Req (1.56ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.28ns. Using unit delay (0.08ns). Inserting 4 buffers...
  Stage 4 VIOLATION: Req (1.55ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.29ns. Using unit delay (0.08ns). Inserting 4 buffers...
  Stage 5 VIOLATION: Req (1.56ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.28ns. Using unit delay (0.08ns). Inserting 4 buffers...
  Stage 6 VIOLATION: Req (1.55ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.29ns. Using unit delay (0.08ns). Inserting 4 buffers...
  Stage 7 VIOLATION: Req (1.56ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.28ns. Using unit delay (0.08ns). Inserting 4 buffers...
  Stage 8 VIOLATION: Req (1.55ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.29ns. Using unit delay (0.08ns). Inserting 4 buffers...
  Stage 9 VIOLATION: Req (1.59ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.25ns. Using unit delay (0.08ns). Inserting 4 buffers...
[Iteration 2] Evaluating Timing...
  Stage 1 VIOLATION: Req (1.77ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.07ns. Using unit delay (0.08ns). Inserting 1 buffers...
  Stage 2 VIOLATION: Req (1.79ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.05ns. Using unit delay (0.08ns). Inserting 1 buffers...
  Stage 3 VIOLATION: Req (1.79ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.05ns. Using unit delay (0.08ns). Inserting 1 buffers...
  Stage 4 VIOLATION: Req (1.79ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.05ns. Using unit delay (0.08ns). Inserting 1 buffers...
  Stage 5 PASSED: Req (1.79ns) >= Target (1.77ns)
  Stage 6 VIOLATION: Req (1.79ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.05ns. Using unit delay (0.08ns). Inserting 1 buffers...
  Stage 7 VIOLATION: Req (1.79ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.05ns. Using unit delay (0.08ns). Inserting 1 buffers...
  Stage 8 VIOLATION: Req (1.79ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.05ns. Using unit delay (0.08ns). Inserting 1 buffers...
  Stage 9 VIOLATION: Req (1.82ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.02ns. Using unit delay (0.08ns). Inserting 1 buffers...
[Iteration 3] Evaluating Timing...
  Stage 1 VIOLATION: Req (1.83ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.01ns. Using unit delay (0.08ns). Inserting 1 buffers...
  Stage 2 PASSED: Req (1.85ns) >= Target (1.84ns)
  Stage 3 PASSED: Req (1.85ns) >= Target (1.84ns)
  Stage 4 PASSED: Req (1.85ns) >= Target (1.84ns)
  Stage 5 VIOLATION: Req (1.78ns) < 1.5 * DP (1.84ns)
    -> Shortfall: 0.06ns. Using unit delay (0.08ns). Inserting 1 buffers...
  Stage 6 PASSED: Req (1.85ns) >= Target (1.84ns)
  Stage 7 PASSED: Req (1.85ns) >= Target (1.84ns)
  Stage 8 PASSED: Req (1.85ns) >= Target (1.84ns)
  Stage 9 PASSED: Req (1.88ns) >= Target (1.84ns)
[Iteration 4] Evaluating Timing...
  Stage 1 PASSED: Req (1.89ns) >= Target (1.84ns)
  Stage 2 PASSED: Req (1.85ns) >= Target (1.84ns)
  Stage 3 PASSED: Req (1.85ns) >= Target (1.84ns)
  Stage 4 PASSED: Req (1.84ns) >= Target (1.84ns)
  Stage 5 PASSED: Req (1.85ns) >= Target (1.84ns)
  Stage 6 PASSED: Req (1.85ns) >= Target (1.84ns)
  Stage 7 PASSED: Req (1.85ns) >= Target (1.84ns)
  Stage 8 PASSED: Req (1.85ns) >= Target (1.84ns)
  Stage 9 PASSED: Req (1.88ns) >= Target (1.84ns)

SUCCESS: All datapaths safely bundled! Generating JSON and SDF...
Done! Optimization complete. See result/pipeline_structure.json and result/synth_counter_opt.sdf
```

### Notes on the Example

- The printed stage numbers and delays are the human-readable summary produced by `optimize_flow.py`. Your run will show the actual numbers from your PDK and design.
- If a stage violates the target, the script prints a `VIOLATION` line along with the number of buffer unit delays it plans to insert; it iterates until all stages pass.
- This demo uses the sky130_lp standard cell library (`scs130lp_*`). To switch PDKs, change the buffer cell name and `LIB_FILE` in `work/optimize_flow.py` so the characterization step measures the correct buffer delay for your technology.

---

## Troubleshooting

| Problem | Solution |
|---------|----------|
| `yosys` or `sta` missing | Install Yosys from <https://yosyshq.net/yosys/> and an STA tool providing the `sta` binary (or update the script to call your STA binary). |
| Stage detection fails | Verify your RTL uses instance names `mp_stage1..mp_stageN`. If your style differs, adjust `detect_num_stages()` and its regex in `work/optimize_flow.py`. |
| Wrong buffer cell / liberty file | Update `LIB_FILE` and the `single_buf.v` wrapper inside `work/optimize_flow.py`. |

---

## License & Contact

This repository contains a student final project for **ENEE759U** at UMD. Use and modify for academic purposes; consult the author for reuse beyond coursework.

For questions about using this flow or changing PDK settings, edit `work/optimize_flow.py` or open an issue in the project's GitHub repo.
