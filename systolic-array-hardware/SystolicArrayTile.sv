`timescale 1ns / 1ps
//-----------------------------------------------------------------------------
// Parameterized Systolic Array Tile
// Default: 256x256 = 65,536 Processing Elements
// Uses generate statements for scalable instantiation
//-----------------------------------------------------------------------------

module SystolicArrayTile #(
    parameter ARRAY_SIZE  = 256,
    parameter DATA_WIDTH  = 16,
    parameter ACC_WIDTH   = 32
)(
    input  wire                                 clk,
    input  wire                                 rst,
    input  wire                                 en,

    // Row inputs (Matrix A) - one per row
    input  wire [ARRAY_SIZE*DATA_WIDTH-1:0]     row_inputs,

    // Column inputs (Matrix B / Weights) - one per column
    input  wire [ARRAY_SIZE*DATA_WIDTH-1:0]     col_inputs,

    // Row outputs (data exiting right side)
    output wire [ARRAY_SIZE*DATA_WIDTH-1:0]     row_outputs,

    // Column outputs (data exiting bottom)
    output wire [ARRAY_SIZE*DATA_WIDTH-1:0]     col_outputs,

    // Result matrix (all accumulators) - optional for large arrays
    // For 256x256, this would be 256*256*32 = 2M bits, may need to read selectively
    output wire [ARRAY_SIZE*ARRAY_SIZE*ACC_WIDTH-1:0] results
);

    // Internal wires for horizontal (A) connections
    wire [DATA_WIDTH-1:0] h_wire [0:ARRAY_SIZE-1][0:ARRAY_SIZE];

    // Internal wires for vertical (B) connections
    wire [DATA_WIDTH-1:0] v_wire [0:ARRAY_SIZE][0:ARRAY_SIZE-1];

    // Accumulator outputs
    wire [ACC_WIDTH-1:0] acc_out [0:ARRAY_SIZE-1][0:ARRAY_SIZE-1];

    // Generate the 2D array of PEs
    genvar row, col;
    generate
        for (row = 0; row < ARRAY_SIZE; row = row + 1) begin : gen_row
            for (col = 0; col < ARRAY_SIZE; col = col + 1) begin : gen_col
                PE #(
                    .DATA_WIDTH(DATA_WIDTH),
                    .ACC_WIDTH(ACC_WIDTH)
                ) pe_inst (
                    .clk(clk),
                    .rst(rst),
                    .en(en),

                    // Horizontal input: from left neighbor or row input
                    .A_in(h_wire[row][col]),

                    // Vertical input: from top neighbor or column input
                    .B_in(v_wire[row][col]),

                    // Horizontal output: to right neighbor
                    .A_out(h_wire[row][col+1]),

                    // Vertical output: to bottom neighbor
                    .B_out(v_wire[row+1][col]),

                    // Accumulator output
                    .C_out(acc_out[row][col])
                );
            end
        end
    endgenerate

    // Connect row inputs to left edge
    generate
        for (row = 0; row < ARRAY_SIZE; row = row + 1) begin : gen_row_in
            assign h_wire[row][0] = row_inputs[row*DATA_WIDTH +: DATA_WIDTH];
        end
    endgenerate

    // Connect column inputs to top edge
    generate
        for (col = 0; col < ARRAY_SIZE; col = col + 1) begin : gen_col_in
            assign v_wire[0][col] = col_inputs[col*DATA_WIDTH +: DATA_WIDTH];
        end
    endgenerate

    // Connect row outputs from right edge
    generate
        for (row = 0; row < ARRAY_SIZE; row = row + 1) begin : gen_row_out
            assign row_outputs[row*DATA_WIDTH +: DATA_WIDTH] = h_wire[row][ARRAY_SIZE];
        end
    endgenerate

    // Connect column outputs from bottom edge
    generate
        for (col = 0; col < ARRAY_SIZE; col = col + 1) begin : gen_col_out
            assign col_outputs[col*DATA_WIDTH +: DATA_WIDTH] = v_wire[ARRAY_SIZE][col];
        end
    endgenerate

    // Connect all accumulator results
    generate
        for (row = 0; row < ARRAY_SIZE; row = row + 1) begin : gen_res_row
            for (col = 0; col < ARRAY_SIZE; col = col + 1) begin : gen_res_col
                assign results[(row*ARRAY_SIZE + col)*ACC_WIDTH +: ACC_WIDTH] = acc_out[row][col];
            end
        end
    endgenerate

endmodule
