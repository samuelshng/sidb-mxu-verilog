// Parameterizable ripple-carry adder constructed from gate-level full adders.
module ripple_carry_adder #(
    parameter WIDTH = 8
) (
    input [WIDTH-1:0] a,
    input [WIDTH-1:0] b,
    input cin,
    output [WIDTH-1:0] sum,
    output cout
);
  wire [WIDTH:0] carry;  // carry[0] is cin, carry[WIDTH] is cout

  assign carry[0] = cin;

  genvar i;
  generate
    for (i = 0; i < WIDTH; i = i + 1) begin : gen_full_adder
      full_adder_gate fa (
          .a(a[i]),
          .b(b[i]),
          .cin(carry[i]),
          .sum(sum[i]),
          .cout(carry[i + 1])
      );
    end
  endgenerate

  assign cout = carry[WIDTH];
endmodule
