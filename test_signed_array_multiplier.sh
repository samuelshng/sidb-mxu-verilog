#!/bin/bash

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

echo "Starting signed_array_multiplier Verilog compilation and simulation..."

# Compile the Verilog files
echo "Compiling Verilog files..."
iverilog -o simulation_signed_multiplier \
    tb/tb_signed_array_multiplier.v \
    rtl/signed_array_multiplier.v \
    rtl/ripple_carry_adder.v \
    rtl/full_adder_gate.v \
    rtl/half_adder_gate.v

if [ $? -ne 0 ]; then
    echo -e "${RED}Compilation failed! Stopping.${NC}"
    exit 1
else
    echo -e "${GREEN}Compilation successful.${NC}"
fi

# Run the simulation
echo "Running simulation..."
vvp simulation_signed_multiplier

if [ $? -ne 0 ]; then
    echo -e "${RED}Simulation failed!${NC}"
    exit 1
else
    echo -e "${GREEN}Simulation completed.${NC}"
fi

echo "All done!"
