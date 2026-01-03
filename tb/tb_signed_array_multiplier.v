module tb_signed_array_multiplier;
  localparam WIDTH = 8;
  localparam PROD_WIDTH = 2 * WIDTH;

  reg  signed [WIDTH-1:0] a;
  reg  signed [WIDTH-1:0] b;
  wire signed [PROD_WIDTH-1:0] product;

  integer errors;

  signed_array_multiplier #(
      .WIDTH(WIDTH)
  ) dut (
      .a(a),
      .b(b),
      .product(product)
  );

  function signed [WIDTH-1:0] to_width;
    input integer value;
    begin
      to_width = value;
    end
  endfunction

  task run_test(
      input signed [WIDTH-1:0] a_in,
      input signed [WIDTH-1:0] b_in
  );
    reg signed [PROD_WIDTH-1:0] expected;
    begin
      a = a_in;
      b = b_in;
      #1;
      expected = a_in * b_in;
      if (product !== expected) begin
        $display("Error: a=%0d b=%0d -> expected product=%0d, got %0d", a_in, b_in, expected,
                 product);
        errors = errors + 1;
      end else begin
        $display("Pass: a=%0d b=%0d -> product=%0d", a_in, b_in, product);
      end
    end
  endtask

  integer i;

  initial begin
    $display("Starting signed_array_multiplier testbench...");
    errors = 0;

    // Basic deterministic tests
    run_test(0, 0);
    run_test(1, 1);
    run_test(-1, 1);
    run_test(1, -1);
    run_test(-1, -1);
    run_test(12, 7);
    run_test(-12, 7);
    run_test(12, -7);
    run_test(-12, -7);

    // Boundary tests
    run_test($signed({1'b0, {(WIDTH-1){1'b1}}}), $signed({1'b0, {(WIDTH-1){1'b1}}}));  // (2^{WIDTH-1}-1)^2
    run_test($signed({1'b1, {(WIDTH-1){1'b0}}}), $signed({1'b0, {(WIDTH-1){1'b1}}}));  // min * max
    run_test($signed({1'b1, {(WIDTH-1){1'b0}}}), $signed({1'b1, {(WIDTH-1){1'b0}}}));  // min * min

    // Sequential sweep near limits
    for (i = -8; i < 8; i = i + 1) begin
      run_test(to_width(i), to_width(i - 3));
    end

    // Randomized tests
    for (i = 0; i < 64; i = i + 1) begin
      run_test($random, $random);
    end

    if (errors == 0) begin
      $display("All signed_array_multiplier tests passed!");
    end else begin
      $display("%0d signed_array_multiplier tests failed.", errors);
    end

    $finish;
  end
endmodule
