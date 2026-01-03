#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

usage() {
    local exit_code=${1:-0}
    cat <<EOF
Usage: $0 [options]
Options:
  --force-ripple-carry-adder  Use ripple_carry_adder instead of the inline add
  --force-array-multiplier    Use signed_array_multiplier instead of inline mul
  --verilog <path>            Override the default mxu_pe_forward Verilog file
  -h, --help                  Show this help message
EOF
    exit "$exit_code"
}

FORCE_RIPPLE=0
FORCE_ARRAY=0
DEFAULT_VERILOG_FILE=rtl/mxu_pe_forward.v
VERILOG_FILE="$DEFAULT_VERILOG_FILE"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --force-ripple-carry-adder)
            FORCE_RIPPLE=1
            ;;
        --force-array-multiplier)
            FORCE_ARRAY=1
            ;;
        --verilog)
            if [[ $# -lt 2 ]]; then
                echo "Error: --verilog requires a path argument"
                usage 1
            fi
            VERILOG_FILE="$2"
            shift 1
            ;;
        -h|--help)
            usage 0
            ;;
        *)
            echo "Unknown option: $1"
            usage 1
            ;;
    esac
    shift
done

DEFINE_ARGS=()
if [[ $FORCE_RIPPLE -eq 1 ]]; then
    DEFINE_ARGS+=('-DFORCE_RIPPLE_CARRY_ADDER')
fi
if [[ $FORCE_ARRAY -eq 1 ]]; then
    DEFINE_ARGS+=('-DFORCE_ARRAY_MULTIPLIER')
fi

echo "Starting Verilog compilation and simulation..."

if [[ ! -f "$VERILOG_FILE" ]]; then
    echo -e "${RED}Specified Verilog file not found: $VERILOG_FILE${NC}"
    exit 1
fi

echo "Using Verilog file: $VERILOG_FILE"

# Compile the Verilog files
echo "Compiling Verilog files..."
IVERILOG_CMD=(iverilog -o simulation)
IVERILOG_CMD+=("${DEFINE_ARGS[@]}")
IVERILOG_CMD+=(
    tb/tb_mxu_pe_forward_w4a4.v
    "$VERILOG_FILE"
    rtl/signed_array_multiplier.v
    rtl/ripple_carry_adder.v
    rtl/full_adder_gate.v
    rtl/half_adder_gate.v
)
"${IVERILOG_CMD[@]}"

# Check if compilation was successful
if [ $? -ne 0 ]; then
    echo -e "${RED}Compilation failed! Stopping.${NC}"
    exit 1
else
    echo -e "${GREEN}Compilation successful.${NC}"
fi

# Run the simulation
echo "Running simulation..."
vvp simulation

# Check if simulation was successful
if [ $? -ne 0 ]; then
    echo -e "${RED}Simulation failed!${NC}"
    exit 1
else
    echo -e "${GREEN}Simulation completed.${NC}"
fi

echo "All done!"
