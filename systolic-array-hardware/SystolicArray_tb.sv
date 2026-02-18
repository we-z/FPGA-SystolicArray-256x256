`timescale 1ns / 1ps
//-----------------------------------------------------------------------------
// Testbench for Systolic Array
// Parameterized to test different array sizes
// Default: 8x8 for fast simulation, can be changed to 256x256
//-----------------------------------------------------------------------------

module SystolicArray_tb();

    // Test with small array for simulation speed
    // Change to 256 for full-scale testing (will be slow)
    parameter ARRAY_SIZE = 8;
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

    // Instantiate the systolic array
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

    // Clock generation (100 MHz)
    always #5 clk = ~clk;

    // Helper function to get result at position [row][col]
    function [ACC_WIDTH-1:0] get_result;
        input integer row;
        input integer col;
        begin
            get_result = results[(row*ARRAY_SIZE + col)*ACC_WIDTH +: ACC_WIDTH];
        end
    endfunction

    // Helper task to set row input
    task set_row_input;
        input integer row;
        input [DATA_WIDTH-1:0] value;
        begin
            row_inputs[row*DATA_WIDTH +: DATA_WIDTH] = value;
        end
    endtask

    // Helper task to set column input
    task set_col_input;
        input integer col;
        input [DATA_WIDTH-1:0] value;
        begin
            col_inputs[col*DATA_WIDTH +: DATA_WIDTH] = value;
        end
    endtask

    integer i, j, cycle;
    integer errors;
    integer expected;

    initial begin
        $display("==========================================================");
        $display("  Systolic Array Testbench (%0dx%0d)", ARRAY_SIZE, ARRAY_SIZE);
        $display("==========================================================");
        $display("");

        // Initialize
        clk        = 0;
        rst        = 1;
        en         = 0;
        row_inputs = 0;
        col_inputs = 0;
        errors     = 0;

        #20;
        rst = 0;
        #10;

        //------------------------------------------------------------------
        // TEST 1: Identity-like diagonal test
        //------------------------------------------------------------------
        $display("TEST 1: Diagonal multiplication");
        $display("  A[i,i] = 1, B[i,i] = 2, expect C[i,i] = 2");
        $display("");

        en = 1;

        // Feed diagonal elements with systolic timing
        for (cycle = 0; cycle < ARRAY_SIZE; cycle = cycle + 1) begin
            row_inputs = 0;
            col_inputs = 0;
            set_row_input(cycle, 16'd1);
            set_col_input(cycle, 16'd2);
            #10;
        end

        // Clear inputs
        row_inputs = 0;
        col_inputs = 0;

        // Let data propagate
        for (cycle = 0; cycle < 2*ARRAY_SIZE; cycle = cycle + 1) begin
            #10;
        end

        // Check diagonal results
        $display("  Diagonal results:");
        for (i = 0; i < ARRAY_SIZE; i = i + 1) begin
            $display("    C[%0d,%0d] = %0d", i, i, get_result(i, i));
            if (get_result(i, i) != 2) errors = errors + 1;
        end

        if (errors == 0) $display("  PASS");
        else $display("  FAIL (%0d errors)", errors);
        $display("");

        //------------------------------------------------------------------
        // TEST 2: Reset and All-ones test
        //------------------------------------------------------------------
        rst = 1;
        #20;
        rst = 0;
        errors = 0;
        #10;

        $display("TEST 2: All-ones multiplication");
        $display("  A[all] = 1, B[all] = 1 for %0d cycles", ARRAY_SIZE);
        $display("  Each PE should accumulate based on position");
        $display("");

        en = 1;

        // Feed all ones for ARRAY_SIZE cycles
        for (i = 0; i < ARRAY_SIZE; i = i + 1) begin
            set_row_input(i, 16'd1);
            set_col_input(i, 16'd1);
        end

        for (cycle = 0; cycle < ARRAY_SIZE; cycle = cycle + 1) begin
            #10;
        end

        // Clear inputs and let propagate
        row_inputs = 0;
        col_inputs = 0;
        for (cycle = 0; cycle < 2*ARRAY_SIZE; cycle = cycle + 1) begin
            #10;
        end

        // Display some results
        $display("  Sample results:");
        $display("    C[0,0] = %0d", get_result(0, 0));
        $display("    C[%0d,%0d] = %0d", ARRAY_SIZE/2, ARRAY_SIZE/2, get_result(ARRAY_SIZE/2, ARRAY_SIZE/2));
        $display("    C[%0d,%0d] = %0d", ARRAY_SIZE-1, ARRAY_SIZE-1, get_result(ARRAY_SIZE-1, ARRAY_SIZE-1));
        $display("");

        //------------------------------------------------------------------
        // TEST 3: Known matrix multiplication
        //------------------------------------------------------------------
        rst = 1;
        #20;
        rst = 0;
        errors = 0;
        #10;

        $display("TEST 3: Simple 2x2 submatrix (top-left corner)");
        $display("  A = [[1,2],[3,4]], B = [[5,6],[7,8]]");
        $display("  Expected C = [[19,22],[43,50]]");
        $display("");

        en = 1;

        // Feed the 2x2 matrices in systolic pattern
        // Cycle 0: A[0,0]=1, B[0,0]=5
        row_inputs = 0;
        col_inputs = 0;
        set_row_input(0, 16'd1);
        set_col_input(0, 16'd5);
        #10;

        // Cycle 1: A[0,1]=2, A[1,0]=3, B[0,1]=6, B[1,0]=7
        row_inputs = 0;
        col_inputs = 0;
        set_row_input(0, 16'd2);
        set_row_input(1, 16'd3);
        set_col_input(0, 16'd7);
        set_col_input(1, 16'd6);
        #10;

        // Cycle 2: A[1,1]=4, B[1,1]=8
        row_inputs = 0;
        col_inputs = 0;
        set_row_input(1, 16'd4);
        set_col_input(1, 16'd8);
        #10;

        // Clear and propagate
        row_inputs = 0;
        col_inputs = 0;
        for (cycle = 0; cycle < 2*ARRAY_SIZE; cycle = cycle + 1) begin
            #10;
        end

        // Check 2x2 results
        $display("  Results:");
        $display("    C[0,0] = %0d (expected 19)", get_result(0, 0));
        $display("    C[0,1] = %0d (expected 22)", get_result(0, 1));
        $display("    C[1,0] = %0d (expected 43)", get_result(1, 0));
        $display("    C[1,1] = %0d (expected 50)", get_result(1, 1));

        if (get_result(0, 0) == 19 && get_result(0, 1) == 22 &&
            get_result(1, 0) == 43 && get_result(1, 1) == 50) begin
            $display("  PASS");
        end else begin
            $display("  FAIL");
            errors = errors + 1;
        end
        $display("");

        //------------------------------------------------------------------
        // Summary
        //------------------------------------------------------------------
        $display("==========================================================");
        $display("  Testbench Complete");
        $display("  Array Size: %0d x %0d = %0d PEs", ARRAY_SIZE, ARRAY_SIZE, ARRAY_SIZE*ARRAY_SIZE);
        $display("  Total Errors: %0d", errors);
        $display("==========================================================");

        $finish;
    end

endmodule
