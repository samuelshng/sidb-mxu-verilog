// Gate-level full adder built from logic primitives only.
module full_adder_gate (
    input a,
    input b,
    input cin,
    output sum,
    output cout
);
  wire axb;
  wire axb_and_cin;
  wire a_and_b;

  xor (axb, a, b);
  xor (sum, axb, cin);
  and (axb_and_cin, axb, cin);
  and (a_and_b, a, b);
  or (cout, axb_and_cin, a_and_b);
endmodule
