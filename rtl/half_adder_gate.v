// Gate-level half adder using primitive logic gates.
module half_adder_gate (
    input a,
    input b,
    output sum,
    output carry
);
  xor (sum, a, b);
  and (carry, a, b);
endmodule
