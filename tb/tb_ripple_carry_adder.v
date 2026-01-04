module tb_ripple_carry_adder;
  localparam WIDTH = 8;

  // Inputs
  reg [WIDTH-1:0] a;
  reg [WIDTH-1:0] b;
  reg             cin;

  // Outputs
  wire [WIDTH-1:0] sum;
  wire             cout;

  integer errors;
  reg [WIDTH:0] expected;

  // Device Under Test
  ripple_carry_adder #(
      .WIDTH(WIDTH)
  ) dut (
      .a(a),
      .b(b),
      .cin(cin),
      .sum(sum),
      .cout(cout)
  );

  // Task to apply and check a single vector
  task run_test(
      input [WIDTH-1:0] a_in,
      input [WIDTH-1:0] b_in,
      input             cin_in
  );
    begin
      a   = a_in;
      b   = b_in;
      cin = cin_in;
      #1;

      expected = a_in + b_in + cin_in;
      if ({cout, sum} !== expected) begin
        $display(
            "Error: a=%0d b=%0d cin=%0d -> expected sum=%0d cout=%0d, got sum=%0d cout=%0d",
            a_in, b_in, cin_in, expected[WIDTH-1:0], expected[WIDTH], sum, cout);
        errors = errors + 1;
      end else begin
        $display("Pass: a=%0d b=%0d cin=%0d -> sum=%0d cout=%0d", a_in, b_in, cin_in, sum,
                 cout);
      end
    end
  endtask

  integer i;

  initial begin
    $display("Starting ripple_carry_adder testbench...");
    errors = 0;

    // Basic cases
    run_test({WIDTH{1'b0}}, {WIDTH{1'b0}}, 1'b0);
    run_test({WIDTH{1'b0}}, {WIDTH{1'b0}}, 1'b1);
    run_test({WIDTH{1'b1}}, {WIDTH{1'b0}}, 1'b0);
    run_test({WIDTH{1'b1}}, {WIDTH{1'b0}}, 1'b1);
    run_test({WIDTH{1'b1}}, {WIDTH{1'b1}}, 1'b0);
    run_test({WIDTH{1'b1}}, {WIDTH{1'b1}}, 1'b1);

    // Alternating pattern inputs
    run_test(8'hAA, 8'h55, 1'b0);
    run_test(8'hAA, 8'h55, 1'b1);

    // Sequential sweep of lower values
    for (i = 0; i < 16; i = i + 1) begin
      run_test(i[WIDTH-1:0], ~i[WIDTH-1:0], i[0]);
    end

    // Randomized tests for broader coverage
    for (i = 0; i < 32; i = i + 1) begin
      run_test($random, $random, $random);
    end

    if (errors == 0) begin
      $display("All ripple_carry_adder tests passed!");
    end else begin
      $display("%0d ripple_carry_adder tests failed.", errors);
    end

    $finish;
  end
endmodule
