`timescale 1ns / 1ps
//-----------------------------------------------------------------------------
// Testbench for 256x256 Systolic Array
// Optimized for simulation - tests key functionality without full matrix
//-----------------------------------------------------------------------------

module SystolicArray256_tb();

    parameter ARRAY_SIZE = 256;
    parameter DATA_WIDTH = 16;
    parameter ACC_WIDTH  = 32;

    reg                                 clk;
    reg                                 rst;
    reg                                 en;
    reg  [ARRAY_SIZE*DATA_WIDTH-1:0]    row_inputs;
    reg  [ARRAY_SIZE*DATA_WIDTH-1:0]    col_inputs;
    wire [ARRAY_SIZE*DATA_WIDTH-1:0]    row_outputs;
    wire [ARRAY_SIZE*DATA_WIDTH-1:0]    col_outputs;
    wire [ARRAY_SIZE*ARRAY_SIZE*ACC_WIDTH-1:0] results;

    // Instantiate the 256x256 systolic array
    SystolicArrayTile #(
        .ARRAY_SIZE(ARRAY_SIZE),
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) dut (
        .clk(clk),
        .rst(rst),
        .en(en),
        .row_inputs(row_inputs),
        .col_inputs(col_inputs),
        .row_outputs(row_outputs),
        .col_outputs(col_outputs),
        .results(results)
    );

    // Clock generation (100 MHz -> 10ns period)
    always #5 clk = ~clk;

    // Helper function to get result at position [row][col]
    function [ACC_WIDTH-1:0] get_result;
        input integer row;
        input integer col;
        begin
            get_result = results[(row*ARRAY_SIZE + col)*ACC_WIDTH +: ACC_WIDTH];
        end
    endfunction

    integer i, cycle;
    reg [31:0] expected_val;

    initial begin
        $display("================================================================");
        $display("  256x256 Systolic Array Testbench");
        $display("  Total Processing Elements: %0d", ARRAY_SIZE * ARRAY_SIZE);
        $display("================================================================");
        $display("");

        // Initialize
        clk        = 0;
        rst        = 1;
        en         = 0;
        row_inputs = 0;
        col_inputs = 0;

        $display("Initializing %0d x %0d array...", ARRAY_SIZE, ARRAY_SIZE);
        #20;
        rst = 0;
        #10;

        //------------------------------------------------------------------
        // TEST 1: Quick diagonal verification
        //------------------------------------------------------------------
        $display("");
        $display("TEST 1: Diagonal element test");
        $display("  Feeding A[i,i]=1, B[i,i]=i+1 on diagonal");

        en = 1;

        // Feed diagonal with values: result[i,i] should = i+1
        for (cycle = 0; cycle < ARRAY_SIZE; cycle = cycle + 1) begin
            row_inputs = 0;
            col_inputs = 0;
            // Set row input at position 'cycle'
            row_inputs[cycle*DATA_WIDTH +: DATA_WIDTH] = 16'd1;
            // Set col input at position 'cycle' with value cycle+1
            col_inputs[cycle*DATA_WIDTH +: DATA_WIDTH] = cycle + 1;
            #10;
        end

        // Clear inputs
        row_inputs = 0;
        col_inputs = 0;

        $display("  Waiting for data propagation (%0d cycles)...", 3*ARRAY_SIZE);

        // Let data propagate through the array
        for (cycle = 0; cycle < 3*ARRAY_SIZE; cycle = cycle + 1) begin
            #10;
        end

        // Check some diagonal elements
        $display("");
        $display("  Checking diagonal results:");
        $display("    C[0,0]     = %0d (expected: 1)", get_result(0, 0));
        $display("    C[127,127] = %0d (expected: 128)", get_result(127, 127));
        $display("    C[255,255] = %0d (expected: 256)", get_result(255, 255));

        if (get_result(0, 0) == 1 && get_result(127, 127) == 128 && get_result(255, 255) == 256) begin
            $display("  TEST 1: PASS");
        end else begin
            $display("  TEST 1: FAIL");
        end

        //------------------------------------------------------------------
        // TEST 2: Corner element verification
        //------------------------------------------------------------------
        rst = 1;
        #20;
        rst = 0;
        #10;

        $display("");
        $display("TEST 2: All-ones input test (partial)");
        $display("  Feeding A[all]=1, B[all]=1 for 10 cycles");

        en = 1;

        // Set all inputs to 1
        for (i = 0; i < ARRAY_SIZE; i = i + 1) begin
            row_inputs[i*DATA_WIDTH +: DATA_WIDTH] = 16'd1;
            col_inputs[i*DATA_WIDTH +: DATA_WIDTH] = 16'd1;
        end

        // Run for 10 cycles
        for (cycle = 0; cycle < 10; cycle = cycle + 1) begin
            #10;
        end

        // Clear and propagate
        row_inputs = 0;
        col_inputs = 0;
        for (cycle = 0; cycle < 3*ARRAY_SIZE; cycle = cycle + 1) begin
            #10;
        end

        $display("");
        $display("  Checking corner elements:");
        $display("    C[0,0] = %0d", get_result(0, 0));
        $display("    C[0,255] = %0d", get_result(0, 255));
        $display("    C[255,0] = %0d", get_result(255, 0));
        $display("    C[255,255] = %0d", get_result(255, 255));
        $display("  TEST 2: COMPLETE (visual verification)");

        //------------------------------------------------------------------
        // Summary
        //------------------------------------------------------------------
        $display("");
        $display("================================================================");
        $display("  256x256 Systolic Array Testbench Complete");
        $display("  ");
        $display("  Key Metrics:");
        $display("    - Array Size: 256 x 256 = 65,536 PEs");
        $display("    - Data Width: %0d bits", DATA_WIDTH);
        $display("    - Accumulator Width: %0d bits", ACC_WIDTH);
        $display("    - Peak Throughput: 65,536 MACs/cycle");
        $display("    - At 100MHz: 6.55 TOPS (INT16)");
        $display("================================================================");

        $finish;
    end

endmodule
