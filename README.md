# SiDB MXU Implemented in Verilog

This repository contains the Verilog implementation of a processing element of the TPUv1's Matrix Multiply Unit (MXU). The codebase accompanies the manuscript, [Building a Machine Learning Accelerator with Silicon Dangling Bonds: From Verilog to Quantum Dot Layout](https://ieeexplore.ieee.org/abstract/document/11113747), which was presented at IEEE NANO 2025 and was honored with the Best Student Paper Award at the conference.

Please check the [Releases](https://github.com/samuelshng/sidb-mxu-verilog/releases) page for logic networks and layouts that were produced for the submitted paper.

A journal extension has been submitted and is undergoing peer review. Relevant new code can be reviewed under this PR: https://github.com/samuelshng/sidb-mxu-verilog/pull/1

## Dependencies

**To test and synthesize the Verilog:**

- Icarus Verilog (simulation)
- Yosys (synthesis)
- Graphviz (generating diagrams)

**To convert to SQD:**

- [fiction](https://fiction.readthedocs.io/en/latest/getting_started.html)

## Running Testbenches

Testing the combinatorial component:

```bash
./test_mxu_pe_forward.sh
```

Testing the 4-stage processing element:

```bash
./test_mxu_pe_rtl.sh
```

## Running Synthesis

### HLS to Gate-level

Use [`synth_module.sh`](./synth_module.sh):

```bash
# mxu_pe_forward module
./synth_module.sh -m mxu_pe_forward -i rtl/mxu_pe_forward.v -o synth_out/mxu_pe_forward_synth.aig
# Specifying bit-width and forcing Yosys to use SiDB-optimized ALUs
./synth_module.sh -m mxu_pe_forward -i rtl/mxu_pe_forward.v -o synth_out/mxu_pe_forward_yosys_force_custom_synth_w8a8.aig --weight-width 8 --activation-width 8 --partial-sum-width 24 --force-yosys-ripple-carry-adder --force-yosys-array-multiplier
```

### Gate-level to hex

[`synth_hex.sh`](./synth_hex.sh) does all the different combinations of gate-level to hex synthesis that this paper needs. Directly `tee`ing the log output to a file causes repetitive progress strings to be logged, so use the following command which filters out those lines.

```bash
./synth_hex.sh 2>&1 | grep --line-buffered -v "^.*\[G\[i\]" | tee collab/fiction_synth_out/fiction_synth.log
```
