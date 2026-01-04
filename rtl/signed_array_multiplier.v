// Parameterizable signed array multiplier constructed from gate-level adders.
module signed_array_multiplier #(
    parameter WIDTH = 8
) (
    input  signed [WIDTH-1:0] a,
    input  signed [WIDTH-1:0] b,
    output signed [(2*WIDTH)-1:0] product
);
  localparam PROD_WIDTH = 2 * WIDTH;

  wire [WIDTH-1:0] a_bits = a;
  wire [WIDTH-1:0] b_bits = b;

  wire sign_a = a_bits[WIDTH-1];
  wire sign_b = b_bits[WIDTH-1];
  wire sign_out = sign_a ^ sign_b;

  // Absolute value of "a"
  wire [WIDTH-1:0] a_inverted = ~a_bits;
  wire [WIDTH-1:0] a_abs_neg;
  ripple_carry_adder #(
      .WIDTH(WIDTH)
  ) a_to_abs (
      .a(a_inverted),
      .b({WIDTH{1'b0}}),
      .cin(1'b1),
      .sum(a_abs_neg),
      .cout()
  );
  wire [WIDTH-1:0] abs_a = sign_a ? a_abs_neg : a_bits;

  // Absolute value of "b"
  wire [WIDTH-1:0] b_inverted = ~b_bits;
  wire [WIDTH-1:0] b_abs_neg;
  ripple_carry_adder #(
      .WIDTH(WIDTH)
  ) b_to_abs (
      .a(b_inverted),
      .b({WIDTH{1'b0}}),
      .cin(1'b1),
      .sum(b_abs_neg),
      .cout()
  );
  wire [WIDTH-1:0] abs_b = sign_b ? b_abs_neg : b_bits;

  // Accumulate partial products using gate-level ripple adders.
  wire [PROD_WIDTH-1:0] stage_sum [0:WIDTH];
  assign stage_sum[0] = {PROD_WIDTH{1'b0}};

  genvar j;
  generate
    for (j = 0; j < WIDTH; j = j + 1) begin : gen_partial_rows
      wire [PROD_WIDTH-1:0] row_bits;
      wire [PROD_WIDTH-1:0] add_sum;
      wire [PROD_WIDTH:0]   carry_chain;

      assign row_bits = ({{WIDTH{1'b0}}, (abs_a & {WIDTH{abs_b[j]}})}) << j;
      assign carry_chain[0] = 1'b0;

      // Least-significant bit uses a half adder (cin = 0).
      half_adder_gate ha (
          .a(stage_sum[j][0]),
          .b(row_bits[0]),
          .sum(add_sum[0]),
          .carry(carry_chain[1])
      );

      genvar k;
      for (k = 1; k < PROD_WIDTH; k = k + 1) begin : gen_column_add
        full_adder_gate fa (
            .a(stage_sum[j][k]),
            .b(row_bits[k]),
            .cin(carry_chain[k]),
            .sum(add_sum[k]),
            .cout(carry_chain[k + 1])
        );
      end

      assign stage_sum[j + 1] = add_sum;
      // carry_chain[PROD_WIDTH] is overflow beyond expected range and is ignored;
      // product fits within PROD_WIDTH bits for the supplied magnitudes.
    end
  endgenerate

  wire [PROD_WIDTH-1:0] unsigned_product = stage_sum[WIDTH];

  // Apply sign back to the magnitude result using two's complement when needed.
  wire [PROD_WIDTH-1:0] product_inverted = ~unsigned_product;
  wire [PROD_WIDTH-1:0] product_neg;
  ripple_carry_adder #(
      .WIDTH(PROD_WIDTH)
  ) product_to_signed (
      .a(product_inverted),
      .b({PROD_WIDTH{1'b0}}),
      .cin(1'b1),
      .sum(product_neg),
      .cout()
  );

  assign product = sign_out ? product_neg : unsigned_product;
endmodule
