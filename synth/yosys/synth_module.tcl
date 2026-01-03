# Converts high-level Verilog to gate-level netlist
# Supports parameterizable bit widths via VERILOG_DEFINES:
#   WEIGHT_WIDTH, ACTIVATION_WIDTH, PARTIAL_SUM_WIDTH

# Determine optional forcing modes passed via environment variables
set force_yosys_ripple 0
if {[info exists ::env(YOSYS_FORCE_RIPPLE)] && $::env(YOSYS_FORCE_RIPPLE) ne ""} {
    set force_yosys_ripple 1
}

set force_yosys_array 0
if {[info exists ::env(YOSYS_FORCE_ARRAY)] && $::env(YOSYS_FORCE_ARRAY) ne ""} {
    set force_yosys_array 1
}

# Read the Verilog design (support space-separated list of sources)
set verilog_defines ""
if {[info exists ::env(VERILOG_DEFINES)] && $::env(VERILOG_DEFINES) ne ""} {
    set verilog_defines $::env(VERILOG_DEFINES)
}

foreach verilog_file [split $::env(INPUT_VERILOG)] {
    if {$verilog_defines eq ""} {
        yosys read_verilog $verilog_file
    } else {
        yosys read_verilog $verilog_defines $verilog_file
    }
}

# Perform high-level synthesis and optimization
yosys hierarchy -check -top $::env(TOP_MODULE)

# Override module parameters if bit widths are specified
if {[info exists ::env(WEIGHT_WIDTH)] && $::env(WEIGHT_WIDTH) ne ""} {
    yosys "chparam -set WEIGHT_WIDTH $::env(WEIGHT_WIDTH) $::env(TOP_MODULE)"
}
if {[info exists ::env(ACTIVATION_WIDTH)] && $::env(ACTIVATION_WIDTH) ne ""} {
    yosys "chparam -set ACTIVATION_WIDTH $::env(ACTIVATION_WIDTH) $::env(TOP_MODULE)"
}
if {[info exists ::env(PARTIAL_SUM_WIDTH)] && $::env(PARTIAL_SUM_WIDTH) ne ""} {
    yosys "chparam -set PARTIAL_SUM_WIDTH $::env(PARTIAL_SUM_WIDTH) $::env(TOP_MODULE)"
}

# Re-elaborate hierarchy with new parameters
yosys hierarchy -check -top $::env(TOP_MODULE)

yosys proc
yosys opt
yosys fsm
yosys opt
yosys memory
yosys opt

# Normalize arithmetic into $alu/$macc forms before custom techmap
yosys alumacc
yosys opt

# Map to simple gates and remove hierarchy
# Load library RTL required for custom arithmetic replacements, when requested
if {$force_yosys_ripple || $force_yosys_array} {
    set library_sources [list \
        "rtl/full_adder_gate.v" \
        "rtl/half_adder_gate.v" \
        "rtl/ripple_carry_adder.v" \
        "rtl/signed_array_multiplier.v"
    ]

    foreach lib_src $library_sources {
        if {[file exists $lib_src]} {
            yosys read_verilog -overwrite $lib_src
        } else {
            puts stderr "ERROR: Required library source $lib_src not found."
            exit 1
        }
    }

    # Re-run proc/opt on the freshly loaded library modules so they are in netlist form
    yosys proc
    yosys opt
}

# Optionally override arithmetic mapping before the generic techmap
if {$force_yosys_ripple} {
    yosys "techmap -map synth/yosys/force_add_map.v"
}

if {$force_yosys_array} {
    yosys "techmap -map synth/yosys/force_mul_map.v"
}

yosys techmap
yosys opt
yosys flatten
yosys clean

# Normalize logic a bit (keeps forms simple)
yosys "abc -g AND"
yosys clean

# Define X/Z so downstream doesn't see unknowns
yosys "setundef -zero"

# IMPORTANT: Do NOT split top-level ports (leads to \foo[7] identifiers)
# If you want, you can split internal nets later (without -ports), but skip for now.
# yosys "splitnets"

# Rename EVERYTHING (modules, cells, wires, ports) to safe enumerated names
# Selection matters: select the whole design first, then rename
yosys "select -clear; select -add *"
yosys "rename -enumerate"

# Emit very plain Verilog-2005 (not -sv), with simple LHS and no attributes
# yosys "write_verilog -noattr -noexpr -simple-lhs -renameprefix n_ $::env(OUTPUT_VERILOG)"
yosys "write_aiger -symbols $::env(DESIGN_AIG)"
