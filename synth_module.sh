#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

# Default values
TOP_MODULE=""
INPUT_VERILOG=""
OUTPUT_AIG=""
SYNTH_SCRIPT="synth/yosys/synth_module.tcl"
DIAGRAM_PREFIX=""
GENERATE_DIAGRAM=false
FORCE_VERILOG_RIPPLE=0
FORCE_VERILOG_ARRAY=0
FORCE_YOSYS_RIPPLE=0
FORCE_YOSYS_ARRAY=0
# Bit width parameters with defaults
WEIGHT_WIDTH=8
ACTIVATION_WIDTH=8
PARTIAL_SUM_WIDTH=24

# Function to print usage information
print_usage() {
    local exit_code=${1:-0}
    echo "Usage: $0 [options]"
    echo "Options:"
    echo "  -m MODULE  Top module name (required)"
    echo "  -i FILE    Input Verilog file (required)"
    echo "  -o FILE    Output synthesized AIG file"
    echo "  -s FILE    Synthesis TCL script to use (default: synth/yosys/synth_module.tcl)"
    echo "  -d PREFIX  Diagram file prefix"
    echo "  -g         Enable diagram generation (default: disabled)"
    echo "  --weight-width WIDTH         Set weight bit width (default: 8)"
    echo "  --activation-width WIDTH     Set activation bit width (default: 8)"
    echo "  --partial-sum-width WIDTH    Set partial sum bit width (default: 24)"
    echo "  --force-verilog-ripple-carry-adder  Use ripple_carry_adder at RTL"
    echo "  --force-verilog-array-multiplier    Use signed_array_multiplier at RTL"
    echo "  --force-yosys-ripple-carry-adder    Replace $add/$alu via techmap ripple"
    echo "  --force-yosys-array-multiplier      Replace $mul via techmap array"
    echo "  -h, --help                  Display this help message"
    exit "$exit_code"
}

# Parse command-line options
while [[ $# -gt 0 ]]; do
    case "$1" in
        -m)
            if [[ -z "$2" || "$2" == -* ]]; then
                echo -e "${RED}Error: -m requires a module name.${NC}"
                print_usage 1
            fi
            TOP_MODULE="$2"
            shift 2
            ;;
        -i)
            if [[ -z "$2" || "$2" == -* ]]; then
                echo -e "${RED}Error: -i requires an input file.${NC}"
                print_usage 1
            fi
            INPUT_VERILOG="$2"
            shift 2
            ;;
        -o)
            if [[ -z "$2" || "$2" == -* ]]; then
                echo -e "${RED}Error: -o requires an output file.${NC}"
                print_usage 1
            fi
            OUTPUT_AIG="$2"
            shift 2
            ;;
        -s)
            if [[ -z "$2" || "$2" == -* ]]; then
                echo -e "${RED}Error: -s requires a script path.${NC}"
                print_usage 1
            fi
            SYNTH_SCRIPT="$2"
            shift 2
            ;;
        -d)
            if [[ -z "$2" || "$2" == -* ]]; then
                echo -e "${RED}Error: -d requires a prefix.${NC}"
                print_usage 1
            fi
            DIAGRAM_PREFIX="$2"
            shift 2
            ;;
        -g)
            GENERATE_DIAGRAM=true
            shift
            ;;
        --weight-width)
            if [[ -z "$2" || "$2" == -* ]]; then
                echo -e "${RED}Error: --weight-width requires a numeric value.${NC}"
                print_usage 1
            fi
            WEIGHT_WIDTH="$2"
            shift 2
            ;;
        --activation-width)
            if [[ -z "$2" || "$2" == -* ]]; then
                echo -e "${RED}Error: --activation-width requires a numeric value.${NC}"
                print_usage 1
            fi
            ACTIVATION_WIDTH="$2"
            shift 2
            ;;
        --partial-sum-width)
            if [[ -z "$2" || "$2" == -* ]]; then
                echo -e "${RED}Error: --partial-sum-width requires a numeric value.${NC}"
                print_usage 1
            fi
            PARTIAL_SUM_WIDTH="$2"
            shift 2
            ;;
        --force-verilog-ripple-carry-adder)
            FORCE_VERILOG_RIPPLE=1
            shift
            ;;
        --force-verilog-array-multiplier)
            FORCE_VERILOG_ARRAY=1
            shift
            ;;
        --force-yosys-ripple-carry-adder)
            FORCE_YOSYS_RIPPLE=1
            shift
            ;;
        --force-yosys-array-multiplier)
            FORCE_YOSYS_ARRAY=1
            shift
            ;;
        -h|--help)
            print_usage 0
            ;;
        --)
            shift
            break
            ;;
        *)
            echo -e "${RED}Error: Unknown option $1${NC}"
            print_usage 1
            ;;
    esac
done

# Prevent conflicting technology-selection flags
if [[ $FORCE_VERILOG_RIPPLE -eq 1 && $FORCE_YOSYS_RIPPLE -eq 1 ]]; then
    echo -e "${RED}Error: Cannot combine --force-verilog-ripple-carry-adder with --force-yosys-ripple-carry-adder.${NC}"
    exit 1
fi

if [[ $FORCE_VERILOG_ARRAY -eq 1 && $FORCE_YOSYS_ARRAY -eq 1 ]]; then
    echo -e "${RED}Error: Cannot combine --force-verilog-array-multiplier with --force-yosys-array-multiplier.${NC}"
    exit 1
fi

# Check for required arguments
if [ -z "$TOP_MODULE" ] || [ -z "$INPUT_VERILOG" ]; then
    echo -e "${RED}Error: Top module name (-m) and input Verilog file (-i) are required.${NC}"
    print_usage 1
fi

# Set default values for optional arguments if not provided
if [ -z "$OUTPUT_AIG" ]; then
    OUTPUT_AIG="synth/yosys/${TOP_MODULE}_synth.aig"
fi

if [ -z "$DIAGRAM_PREFIX" ]; then
    DIAGRAM_PREFIX="synth/diagrams/${TOP_MODULE}_diagram"
fi

echo -e "${BLUE}Starting Yosys Gate-Level Synthesis...${NC}"
echo -e "${YELLOW}Module: $TOP_MODULE${NC}"
echo -e "${YELLOW}Input: $INPUT_VERILOG${NC}"
echo -e "${YELLOW}Output: $OUTPUT_AIG${NC}"
echo -e "${YELLOW}Bit widths: Weight=$WEIGHT_WIDTH, Activation=$ACTIVATION_WIDTH, Partial Sum=$PARTIAL_SUM_WIDTH${NC}"

VERILOG_DEFINE_OPTS=()
if [[ $FORCE_VERILOG_RIPPLE -eq 1 ]]; then
    VERILOG_DEFINE_OPTS+=('-DFORCE_RIPPLE_CARRY_ADDER')
fi
if [[ $FORCE_VERILOG_ARRAY -eq 1 ]]; then
    VERILOG_DEFINE_OPTS+=('-DFORCE_ARRAY_MULTIPLIER')
fi
# Add bit width parameters as defines
VERILOG_DEFINE_OPTS+=("-DWEIGHT_WIDTH=$WEIGHT_WIDTH")
VERILOG_DEFINE_OPTS+=("-DACTIVATION_WIDTH=$ACTIVATION_WIDTH")
VERILOG_DEFINE_OPTS+=("-DPARTIAL_SUM_WIDTH=$PARTIAL_SUM_WIDTH")

if [[ ${#VERILOG_DEFINE_OPTS[@]} -gt 0 ]]; then
    echo -e "${YELLOW}Verilog defines:${NC} ${VERILOG_DEFINE_OPTS[*]}"
    export VERILOG_DEFINES="${VERILOG_DEFINE_OPTS[*]}"
else
    unset VERILOG_DEFINES
fi

if [[ $FORCE_YOSYS_RIPPLE -eq 1 ]]; then
    export YOSYS_FORCE_RIPPLE=1
else
    unset YOSYS_FORCE_RIPPLE
fi

if [[ $FORCE_YOSYS_ARRAY -eq 1 ]]; then
    export YOSYS_FORCE_ARRAY=1
else
    unset YOSYS_FORCE_ARRAY
fi

# Check if input file exists
if [ ! -f "$INPUT_VERILOG" ]; then
    echo -e "${RED}Error: Input file $INPUT_VERILOG not found!${NC}"
    exit 1
fi

# Collect additional Verilog sources in the same directory as the primary input
INPUT_DIR=$(dirname "$INPUT_VERILOG")
ALL_VERILOG_SOURCES="$INPUT_VERILOG"

if [ -d "$INPUT_DIR" ]; then
    while IFS= read -r dependency; do
        if [ "$dependency" != "$INPUT_VERILOG" ]; then
            ALL_VERILOG_SOURCES="$ALL_VERILOG_SOURCES $dependency"
        fi
    done < <(find "$INPUT_DIR" -maxdepth 1 -type f -name '*.v' -print | sort)
fi

echo -e "${YELLOW}Resolving additional RTL sources:${NC}"
for src in $ALL_VERILOG_SOURCES; do
    if [ ! -f "$src" ]; then
        echo -e "  ${RED}Missing: $src${NC}"
        exit 1
    else
        echo -e "  ${GREEN}$src${NC}"
    fi
done

# Check if synthesis script exists
if [ ! -f "$SYNTH_SCRIPT" ]; then
    echo -e "${RED}Error: Synthesis script $SYNTH_SCRIPT not found!${NC}"
    exit 1
fi

# Create output directories if they don't exist
mkdir -p "$(dirname "$OUTPUT_AIG")"
mkdir -p "$(dirname "$DIAGRAM_PREFIX")"

# Export environment variables for the Yosys TCL script
export TOP_MODULE
export INPUT_VERILOG="$ALL_VERILOG_SOURCES"
export DESIGN_AIG="$OUTPUT_AIG"
export DIAGRAM_PREFIX
# Export bit width parameters
export WEIGHT_WIDTH
export ACTIVATION_WIDTH
export PARTIAL_SUM_WIDTH

# Run Yosys with the TCL script
echo -e "${YELLOW}Running Yosys synthesis with TCL script...${NC}"
yosys -Q -q -c $SYNTH_SCRIPT

# Check if synthesis was successful
if [ $? -ne 0 ]; then
    echo -e "${RED}Synthesis failed!${NC}"
    exit 1
else
    echo -e "${GREEN}Synthesis completed successfully.${NC}"
    echo -e "${GREEN}AIG design written to $OUTPUT_AIG${NC}"
fi

# Generate visual diagram if graphviz is installed and flag is enabled
if [ "$GENERATE_DIAGRAM" = true ]; then
    DOT_FILE="${DIAGRAM_PREFIX}.dot"
    PNG_FILE="${DIAGRAM_PREFIX}.png"
    if command -v dot &> /dev/null && [ -f "$DOT_FILE" ]; then
        echo -e "${BLUE}Generating visual diagram...${NC}"
        dot -Tpng "$DOT_FILE" -o "$PNG_FILE"
        echo -e "${GREEN}Diagram generated: $PNG_FILE${NC}"
    else
        echo -e "${YELLOW}Note: Graphviz not installed or DOT file not found. Could not generate diagram.${NC}"
    fi
else
    echo -e "${YELLOW}Diagram generation is disabled. Use -g flag to enable.${NC}"
fi

echo -e "${BLUE}Synthesis Statistics:${NC}"
echo -e "${YELLOW}----------------------------------------${NC}"
grep -A 20 "Printing statistics" yosys.log || echo -e "${YELLOW}Statistics not available${NC}"
echo -e "${YELLOW}----------------------------------------${NC}"

echo -e "${GREEN}All done!${NC}" 
