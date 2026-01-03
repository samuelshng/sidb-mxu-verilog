module tb_mxu_pe_forward_w4a4;
  // Inputs
  reg            load_phase;
  reg     [ 7:0] load_weight_target_y;
  reg     [ 3:0] load_weight;
  reg     [ 3:0] weight_mem;
  reg     [ 3:0] activation;
  reg     [15:0] partial_sum;

  // Outputs
  wire    [15:0] result;
  wire           phase_out;
  wire    [ 7:0] load_weight_target_y_out;
  wire    [ 3:0] activation_out;
  wire    [ 3:0] weight_out;
  wire    [ 3:0] weight_mem_out;

  // Errors counter
  integer        errors;

  // Instantiate the Device Under Test (DUT)
  mxu_pe_forward #(
      .Y_INDEX(8'd5),  // Using a arbitrary Y_INDEX value for testing
      .WEIGHT_WIDTH(4),
      .ACTIVATION_WIDTH(4),
      .PARTIAL_SUM_WIDTH(16)
  ) dut (
      .load_phase(load_phase),
      .load_weight_target_y(load_weight_target_y),
      .load_weight(load_weight),
      .weight_mem(weight_mem),
      .activation(activation),
      .partial_sum(partial_sum),
      .result(result),
      .phase_out(phase_out),
      .load_weight_target_y_out(load_weight_target_y_out),
      .activation_out(activation_out),
      .weight_out(weight_out),
      .weight_mem_out(weight_mem_out)
  );

  // Task to initialize all inputs to default values
  task init_inputs;
    begin
      load_phase = 1'b0;
      load_weight_target_y = 8'd0;
      load_weight = 4'd0;
      weight_mem = 4'd0;
      activation = 4'd0;
      partial_sum = 16'd0;
    end
  endtask

  initial begin
    $display("Starting PE_MXU_comb 4-bit testbench...");
    errors = 0;

    // Test case 1:
    // load_phase = 0 should result in phase_out = 0
    init_inputs();
    load_phase = 1'b0;
    #1;  // Wait for 1 time unit for the combinational logic to propagate

    if (phase_out !== 1'b0) begin
      $display("Error: With load_phase=0, expected phase_out=0, got %b", phase_out);
      errors++;
    end else begin
      $display("Test case 1 passed: load_phase=0 -> phase_out=0");
    end

    // Test case 2:
    // load_phase = 1 and load_weight_target_y = internal Y_INDEX should result in:
    // * phase_out = 1
    // * weight_mem_out = load_weight
    init_inputs();
    load_phase = 1'b1;
    load_weight_target_y = 8'd5;
    load_weight = 4'd5;
    weight_mem = 4'd7;
    #1;

    if (phase_out !== 1'b1) begin
      $display("Error: With load_phase=1, expected phase_out=1, got %b", phase_out);
      errors++;
    end else if (weight_mem_out !== load_weight) begin
      $display("Error: With load_phase=1, expected weight_mem_out=%d, got %d", load_weight,
               weight_mem_out);
      errors++;
    end else if (load_weight_target_y_out !== load_weight_target_y) begin
      $display("Error: Expected load_weight_target_y_out=%d, got %d", load_weight_target_y,
               load_weight_target_y_out);
      errors++;
    end else begin
      $display(
          "Test case 2 passed: load_phase=1 -> phase_out=1, weight_mem_out=load_weight, load_weight_target_y_out correct");
    end

    // Test case 3:
    // load_phase = 1 and load_weight_target_y != internal Y_INDEX should result in:
    // * phase_out = 1
    // * weight_mem_out = weight_mem
    // * weight_out = load_weight
    init_inputs();
    load_phase = 1'b1;
    load_weight_target_y = 8'd0;
    load_weight = 4'd5;
    weight_mem = 4'd6;
    #1;

    if (phase_out !== 1'b1) begin
      $display("Error: With load_phase=1, expected phase_out=1, got %b", phase_out);
      errors++;
    end else if (weight_mem_out !== weight_mem) begin
      $display("Error: With load_phase=1, expected weight_mem_out=%d, got %d", weight_mem,
               weight_mem_out);
      errors++;
    end else if (weight_out !== load_weight) begin
      $display("Error: With load_phase=1, expected weight_out=%d, got %d", load_weight, weight_out);
      errors++;
    end else if (load_weight_target_y_out !== load_weight_target_y) begin
      $display("Error: Expected load_weight_target_y_out=%d, got %d", load_weight_target_y,
               load_weight_target_y_out);
      errors++;
    end else begin
      $display(
          "Test case 3 passed: load_phase=1 -> phase_out=1, weight_mem_out=weight_mem, weight_out=load_weight, load_weight_target_y_out correct");
    end

    // Test case 4: MAC Operation - Basic positive values
    init_inputs();
    weight_mem  = 4'd3;  // Positive weight
    activation  = 4'd2;  // Positive activation
    partial_sum = 16'd10;  // Initial partial sum
    #1;

    // Expected: 3 * 2 + 10 = 16
    if (result !== 16'd16) begin
      $display("Error: MAC Test 1 failed. Expected result=%d, got %d", 16'd16, result);
      errors++;
    end else if (activation_out !== activation) begin
      $display("Error: Expected activation_out=%d, got %d", activation, activation_out);
      errors++;
    end else begin
      $display(
          "Test case 4 passed: MAC operation with positive values (3*2+10=16), activation passthrough correct");
    end

    // Test case 5: MAC Operation - Zero operands
    init_inputs();
    weight_mem  = 4'd0;  // Zero weight
    activation  = 4'd7;  // Positive activation (max 4-bit signed)
    partial_sum = 16'd15;  // Initial partial sum
    #1;

    // Expected: 0 * 7 + 15 = 15
    if (result !== 16'd15) begin
      $display("Error: MAC Test 2 failed. Expected result=%d, got %d", 16'd15, result);
      errors++;
    end else if (activation_out !== activation) begin
      $display("Error: Expected activation_out=%d, got %d", activation, activation_out);
      errors++;
    end else begin
      $display(
          "Test case 5 passed: MAC operation with zero weight (0*7+15=15), activation passthrough correct");
    end

    // Test case 6: MAC Operation - Zero activation
    init_inputs();
    weight_mem  = 4'd5;  // Positive weight
    activation  = 4'd0;  // Zero activation
    partial_sum = 16'd20;  // Initial partial sum
    #1;

    // Expected: 5 * 0 + 20 = 20
    if (result !== 16'd20) begin
      $display("Error: MAC Test 3 failed. Expected result=%d, got %d", 16'd20, result);
      errors++;
    end else if (activation_out !== activation) begin
      $display("Error: Expected activation_out=%d, got %d", activation, activation_out);
      errors++;
    end else begin
      $display(
          "Test case 6 passed: MAC operation with zero activation (5*0+20=20), activation passthrough correct");
    end

    // Test case 7: MAC Operation - Larger positive values
    init_inputs();
    weight_mem  = 4'd7;  // Max positive 4-bit signed
    activation  = 4'd7;  // Max positive 4-bit signed
    partial_sum = 16'd50;  // Initial partial sum
    #1;

    // Expected: 7 * 7 + 50 = 99
    if (result !== 16'd99) begin
      $display("Error: MAC Test 4 failed. Expected result=%d, got %d", 16'd99, result);
      errors++;
    end else if (activation_out !== activation) begin
      $display("Error: Expected activation_out=%d, got %d", activation, activation_out);
      errors++;
    end else begin
      $display(
          "Test case 7 passed: MAC operation with large values (7*7+50=99), activation passthrough correct");
    end

    // Test case 8: MAC Operation - Negative weight, positive activation
    init_inputs();
    weight_mem  = 4'hE;  // -2 in 4-bit 2's complement
    activation  = 4'd3;  // Positive activation
    partial_sum = 16'd10;  // Initial partial sum
    #1;

    // Expected: -2 * 3 + 10 = 4
    if ($signed(result) !== 16'd4) begin
      $display("Error: MAC Test 5 failed. Expected result=%d, got %d", 16'd4, $signed(result));
      errors++;
    end else if (activation_out !== activation) begin
      $display("Error: Expected activation_out=%d, got %d", activation, activation_out);
      errors++;
    end else begin
      $display(
          "Test case 8 passed: MAC operation with negative weight (-2*3+10=4), activation passthrough correct");
    end

    // Test case 9: MAC Operation - Positive weight, negative activation
    init_inputs();
    weight_mem  = 4'd4;  // Positive weight
    activation  = 4'hD;  // -3 in 4-bit 2's complement
    partial_sum = 16'd20;  // Initial partial sum
    #1;

    // Expected: 4 * -3 + 20 = 8
    if ($signed(result) !== 16'd8) begin
      $display("Error: MAC Test 6 failed. Expected result=%d, got %d", 16'd8, $signed(result));
      errors++;
    end else if (activation_out !== activation) begin
      $display("Error: Expected activation_out=%d, got %d", activation, activation_out);
      errors++;
    end else begin
      $display(
          "Test case 9 passed: MAC operation with negative activation (4*-3+20=8), activation passthrough correct");
    end

    // Test case 10: MAC Operation - Both negative values
    init_inputs();
    weight_mem  = 4'hC;  // -4 in 4-bit 2's complement
    activation  = 4'hE;  // -2 in 4-bit 2's complement
    partial_sum = 16'd5;  // Initial partial sum
    #1;

    // Expected: -4 * -2 + 5 = 13
    if (result !== 16'd13) begin
      $display("Error: MAC Test 7 failed. Expected result=%d, got %d", 16'd13, result);
      errors++;
    end else if (activation_out !== activation) begin
      $display("Error: Expected activation_out=%d, got %d", activation, activation_out);
      errors++;
    end else begin
      $display(
          "Test case 10 passed: MAC operation with both negative values (-4*-2+5=13), activation passthrough correct");
    end

    // Test case 11: MAC Operation - Extreme signed values
    init_inputs();
    weight_mem  = 4'h8;  // -8 in 4-bit 2's complement (minimum 4-bit signed)
    activation  = 4'd7;  // 7 (maximum 4-bit signed value)
    partial_sum = 16'd0;  // Zero partial sum
    #1;

    // Expected: -8 * 7 = -56
    if ($signed(result) !== -16'd56) begin
      $display("Error: MAC Test 8 failed. Expected result=%d, got %d", -16'd56, $signed(result));
      errors++;
    end else if (activation_out !== activation) begin
      $display("Error: Expected activation_out=%d, got %d", activation, activation_out);
      errors++;
    end else begin
      $display(
          "Test case 11 passed: MAC operation with extreme values (-8*7=-56), activation passthrough correct");
    end

    // Test case 12: MAC Operation - Large partial sum
    init_inputs();
    weight_mem  = 4'd6;  // Positive weight
    activation  = 4'd5;  // Positive activation
    partial_sum = 16'h7FFF;  // Large positive partial sum (max 16-bit signed)
    #1;

    // Expected: 6 * 5 + 32767 = 32797
    if (result !== 16'd32797) begin
      $display("Error: MAC Test 9 failed. Expected result=%d, got %d", 16'd32797, result);
      errors++;
    end else if (activation_out !== activation) begin
      $display("Error: Expected activation_out=%d, got %d", activation, activation_out);
      errors++;
    end else begin
      $display(
          "Test case 12 passed: MAC operation with large partial sum (6*5+32767=32797), activation passthrough correct");
    end

    // Test case 13: MAC Operation - Large negative partial sum
    init_inputs();
    weight_mem  = 4'd3;  // Positive weight
    activation  = 4'd4;  // Positive activation
    partial_sum = 16'h8000;  // Large negative partial sum (min 16-bit signed value)
    #1;

    // Expected: 3 * 4 + (-32768) = -32756
    if ($signed(result) !== -16'd32756) begin
      $display("Error: MAC Test 10 failed. Expected result=%d, got %d", -16'd32756, $signed(
                                                                                          result));
      errors++;
    end else if (activation_out !== activation) begin
      $display("Error: Expected activation_out=%d, got %d", activation, activation_out);
      errors++;
    end else begin
      $display(
          "Test case 13 passed: MAC operation with large negative partial sum (3*4-32768=-32756), activation passthrough correct");
    end

    // Summarize results
    if (errors == 0) $display("All PE_MXU_comb 4-bit tests passed!");
    else $display("%d PE_MXU_comb 4-bit tests failed.", errors);

    $display("Testbench 4-bit completed.");
    $finish;
  end
endmodule
