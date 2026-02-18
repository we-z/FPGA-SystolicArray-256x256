`timescale 1ns / 1ps
//-----------------------------------------------------------------------------
// Testbench for Processing Element (PE)
//-----------------------------------------------------------------------------

module PE_tb();

    parameter DATA_WIDTH = 16;
    parameter ACC_WIDTH  = 32;

    reg                     clk;
    reg                     rst;
    reg                     en;
    reg  [DATA_WIDTH-1:0]   A_in;
    reg  [DATA_WIDTH-1:0]   B_in;
    wire [DATA_WIDTH-1:0]   A_out;
    wire [DATA_WIDTH-1:0]   B_out;
    wire [ACC_WIDTH-1:0]    C_out;

    // Instantiate PE
    PE #(
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) dut (
        .clk(clk),
        .rst(rst),
        .en(en),
        .A_in(A_in),
        .B_in(B_in),
        .A_out(A_out),
        .B_out(B_out),
        .C_out(C_out)
    );

    // Clock generation (100 MHz)
    always #5 clk = ~clk;

    integer i;
    integer expected_acc;

    initial begin
        $display("================================================");
        $display("  Processing Element (PE) Testbench");
        $display("================================================");
        $display("");

        // Initialize
        clk  = 0;
        rst  = 1;
        en   = 0;
        A_in = 0;
        B_in = 0;

        #20;
        rst = 0;
        #10;

        // Test 1: Single multiplication
        $display("TEST 1: Single multiplication (3 * 4 = 12)");
        en   = 1;
        A_in = 16'd3;
        B_in = 16'd4;
        #10;
        A_in = 0;
        B_in = 0;
        #10;
        $display("  C_out = %d (expected: 12)", C_out);
        if (C_out == 12) $display("  PASS");
        else $display("  FAIL");
        $display("");

        // Test 2: Accumulation
        $display("TEST 2: Accumulation (5 * 5 + 12 = 37)");
        A_in = 16'd5;
        B_in = 16'd5;
        #10;
        A_in = 0;
        B_in = 0;
        #10;
        $display("  C_out = %d (expected: 37)", C_out);
        if (C_out == 37) $display("  PASS");
        else $display("  FAIL");
        $display("");

        // Test 3: Data pass-through
        $display("TEST 3: Data pass-through");
        A_in = 16'd100;
        B_in = 16'd200;
        #10;
        $display("  A_out = %d (expected: 100)", A_out);
        $display("  B_out = %d (expected: 200)", B_out);
        if (A_out == 100 && B_out == 200) $display("  PASS");
        else $display("  FAIL");
        $display("");

        // Test 4: Reset
        $display("TEST 4: Reset clears accumulator");
        en = 0;         // Disable before reset
        A_in = 0;       // Clear inputs
        B_in = 0;
        #10;
        rst = 1;
        #10;
        rst = 0;
        #10;
        $display("  C_out = %d (expected: 0)", C_out);
        if (C_out == 0) $display("  PASS");
        else $display("  FAIL");
        $display("");

        // Test 5: Multiple accumulations
        $display("TEST 5: 8 accumulations of (2 * 3 = 6)");
        en = 1;         // Re-enable
        expected_acc = 0;
        A_in = 16'd2;
        B_in = 16'd3;
        for (i = 0; i < 8; i = i + 1) begin
            #10;
            expected_acc = expected_acc + 6;
        end
        A_in = 0;
        B_in = 0;
        #10;
        $display("  C_out = %d (expected: %d)", C_out, expected_acc);
        if (C_out == expected_acc) $display("  PASS");
        else $display("  FAIL");
        $display("");

        $display("================================================");
        $display("  PE Testbench Complete");
        $display("================================================");

        $finish;
    end

endmodule
