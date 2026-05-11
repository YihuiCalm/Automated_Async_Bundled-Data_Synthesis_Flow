#!/bin/bash
# run_sim.sh - gate-level simulation with elaboration-time SDF annotation.
# Run from the sim/ directory.
#
# Usage:
#   ./run_sim.sh -preopt    # iteration-0 (pre-buffer-insertion) netlist + SDF
#   ./run_sim.sh -postopt   # final optimized netlist + SDF

set -e

usage() {
        cat <<USAGE
Usage: $0 {-preopt | -postopt | -clean}
    -preopt   Simulate the iteration-0 (pre-buffer-insertion) netlist + SDF.
    -postopt  Simulate the final optimized netlist + SDF.
    -clean    Remove all files inside the local work/ directory.

Outputs and temporary files are placed under the local work/ directory
so runs do not clutter the sim/ directory. Tagged outputs:
    work/sdf_annotate_<tag>.log   - SDF annotator's report
    work/timingdump_<tag>.log     - delays Xcelium actually applied
    work/tb_counter_async_10stage_<tag>.trn - waveform DB
USAGE
        exit 1
}

# ---- parse args ----
# Absolute sim directory (script may be invoked from elsewhere)
SIM_DIR="$(cd "$(dirname "$0")" && pwd)"
WORK_DIR="${SIM_DIR}/work"
case "$1" in
    -clean)
        if [ -z "${WORK_DIR}" ]; then
            echo "Refusing to run clean: WORK_DIR is empty" >&2
            exit 1
        fi
        if [ -d "${WORK_DIR}" ]; then
            echo "Cleaning work directory: ${WORK_DIR}/*"
            rm -rf "${WORK_DIR:?}"/*
        else
            echo "Work directory does not exist: ${WORK_DIR}"
        fi

        # Also remove common simulator logs and auxiliary dirs in sim/
        echo "Removing simulator logs and aux dirs in ${SIM_DIR}"
        rm -f "${SIM_DIR}/xmsdfc.log" "${SIM_DIR}/xmverilog.log" "${SIM_DIR}/xmverilog.history"
        rm -rf "${SIM_DIR}/xcelium.d" "${SIM_DIR}/waveform"

        exit 0
        ;;
    -preopt)
        TAG="preopt"
        NETLIST_BASE="preopt_synth_counter_opt"
        ;;
    -postopt)
        TAG="postopt"
        NETLIST_BASE="synth_counter_opt"
        ;;
    *)
        usage
        ;;
esac

# ---- paths ----
RESULT_DIR="../result"
NETLIST="${RESULT_DIR}/${NETLIST_BASE}.v"
SDF="${RESULT_DIR}/${NETLIST_BASE}.sdf"
PDK_CELLS_DIR="/export1/pdk/cadskywaterpdk/S130IP/DIG/current/scs130lp/verilog"
TB="tb_counter_async_10stage.v"
TOPMODULE="tb_counter_async_10stage"
DUT_SCOPE="${TOPMODULE}.DUT_counter"

# Work / temp directory
mkdir -p "${WORK_DIR}"

# ---- tagged output filenames ----
SDF_CMD="${WORK_DIR}/sdf_${TAG}.cmd"
SDF_LOG="${WORK_DIR}/sdf_annotate_${TAG}.log"
TIMING_LOG="${WORK_DIR}/timingdump_${TAG}.log"
TRN="${WORK_DIR}/${TOPMODULE}_${TAG}.trn"

echo "********** Variant: ${TAG} **********"
echo "  netlist: ${NETLIST}"
echo "  sdf:     ${SDF}"

# ---- 1. Pre-compile the SDF -> .X file alongside the source ----
echo "********** Pre-compiling SDF **********"
xmsdfc "${SDF}"

# Move compiled SDF (.X) into work dir so temporary files stay in one place
COMPILED_SDF_SRC="${SDF}.X"
if [ -e "${COMPILED_SDF_SRC}" ]; then
    COMPILED_SDF_BNAME="$(basename "${COMPILED_SDF_SRC}")"
    COMPILED_SDF_DST="${WORK_DIR}/${COMPILED_SDF_BNAME}"
    mv "${COMPILED_SDF_SRC}" "${COMPILED_SDF_DST}"
else
    echo "Warning: compiled SDF file not found: ${COMPILED_SDF_SRC}" >&2
fi

# ---- 2. Write the SDF command file ----
echo "********** Generating ${SDF_CMD} **********"
COMPILED_SDF_FILE_PATH="${COMPILED_SDF_DST:-${SDF}.X}"
cat > "${SDF_CMD}" <<EOF
COMPILED_SDF_FILE = "${COMPILED_SDF_FILE_PATH}",
SCOPE = ${DUT_SCOPE},
MTM_CONTROL = "MAXIMUM",
LOG_FILE = "${SDF_LOG}";
EOF

# ---- 3. Compile cells + netlist into worklib (no testbench, no elab) ----
echo "********** Compiling cells + netlist **********"
xmverilog -clean -compile \
    "${PDK_CELLS_DIR}"/*.v \
    "${NETLIST}"

# ---- 4. Elaborate testbench with SDF annotation, then simulate ----
echo "********** Elaborating + simulating **********"
xmverilog \
    -access +rwc \
    -mess \
    -sdf_cmd_file "${SDF_CMD}" \
    -dumptiming "${TIMING_LOG}" \
    -timescale 1ns/1ps \
    "${TB}"

# ---- 5. Tag the waveform DB so preopt vs postopt don't collide ----
# The testbench writes a fixed name via $recordfile; rename after the run.
DEFAULT_TRN="${TOPMODULE}.trn"
if [ -e "${DEFAULT_TRN}" ]; then
    rm -rf "${TRN}"
    mv "${DEFAULT_TRN}" "${TRN}"
fi

echo
echo "Done [${TAG}]."
echo "  SDF annotation log: ${SDF_LOG}"
echo "  Applied timings:    ${TIMING_LOG}"
echo "  Waveform:           simvision ${TRN} &"