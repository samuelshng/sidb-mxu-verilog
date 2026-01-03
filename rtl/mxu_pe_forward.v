module mxu_pe_forward #(
    parameter Y_INDEX = 0,  // Internal y-index for this processing element
    parameter WEIGHT_WIDTH = 8,  // Width of weight values
    parameter ACTIVATION_WIDTH = 8,  // Width of activation values
    parameter PARTIAL_SUM_WIDTH = 24  // Width of partial sum
) (
    // Control signals
    input wire load_phase,  // 0 = No-op, 1 = Preload
    input wire [7:0] load_weight_target_y,  // Target y-index processing element for weight load
    input wire [WEIGHT_WIDTH-1:0] load_weight,  // Load weight input
    // Core MAC I/O
    input wire [WEIGHT_WIDTH-1:0] weight_mem,  // Weight from delay line memory
    input wire [ACTIVATION_WIDTH-1:0] activation,  // Activation input
    input wire [PARTIAL_SUM_WIDTH-1:0] partial_sum,  // Incoming partial sum
    output wire [PARTIAL_SUM_WIDTH-1:0] result,  // MAC result: partial_sum + (weight * activation)
    // Passthroughs
    output wire phase_out,  // Passthrough of phase
    output wire [7:0] load_weight_target_y_out,  // Passthrough of target y-index processing element for weight load
    output wire [ACTIVATION_WIDTH-1:0] activation_out,  // Passthrough of activation
    output wire [WEIGHT_WIDTH-1:0] weight_out,  // Passthrough of weight
    // Weight out for delay line memory
    output wire [WEIGHT_WIDTH-1:0] weight_mem_out  // Weight out for delay line memory
);

  // Phase constants defining the operation modes of the PE
  localparam NO_OP_PHASE = 1'b0;
  localparam PRELOAD_PHASE = 1'b1;

  // Signed versions of operands for the gate-level multiplier.
  wire signed [WEIGHT_WIDTH-1:0] weight_mem_signed = weight_mem;
  wire signed [ACTIVATION_WIDTH-1:0] activation_signed = activation;

  // Compute the signed multiplication. Gate-level multiplier is optional.
  // Product width is sum of input widths
  localparam PRODUCT_WIDTH = WEIGHT_WIDTH + ACTIVATION_WIDTH;
  wire signed [PRODUCT_WIDTH-1:0] product;
`ifdef FORCE_ARRAY_MULTIPLIER
  signed_array_multiplier #(
      .WIDTH(WEIGHT_WIDTH)  // Assuming weight and activation have same width for array multiplier
  ) mac_multiplier (
      .a(weight_mem_signed),
      .b(activation_signed),
      .product(product)
  );
`else
  assign product = $signed(weight_mem) * $signed(activation);
`endif

  // Extend the product to partial sum width with sign extension for accumulation.
  wire [PARTIAL_SUM_WIDTH-1:0] product_ext;
  assign product_ext = {{(PARTIAL_SUM_WIDTH-PRODUCT_WIDTH){product[PRODUCT_WIDTH-1]}}, product};

  // Accumulate the product into the partial sum. Gate-level adder is optional.
`ifdef FORCE_RIPPLE_CARRY_ADDER
  wire [PARTIAL_SUM_WIDTH-1:0] mac_sum;
  ripple_carry_adder #(
      .WIDTH(PARTIAL_SUM_WIDTH)
  ) mac_adder (
      .a(partial_sum),
      .b(product_ext),
      .cin(1'b0),
      .sum(mac_sum),
      .cout()
  );

  assign result = mac_sum;
`else
  assign result = partial_sum + product_ext;
`endif

  // Top-down passthroughs
  assign phase_out = load_phase;
  assign load_weight_target_y_out = load_weight_target_y;
  assign weight_out = load_weight;

  // Left-right passthroughs
  assign activation_out = activation;

  // Delay line memory behavior
  // If phase = 1 (preload) and load_weight_target_y == Y_INDEX: set weight_mem_out = load_weight
  // Otherwise: weight_mem_out = weight_mem
  assign weight_mem_out = (load_phase == PRELOAD_PHASE && load_weight_target_y == Y_INDEX) ? load_weight : weight_mem;

endmodule
