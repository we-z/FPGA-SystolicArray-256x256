`timescale 1ns / 1ps
//-----------------------------------------------------------------------------
// Register File for Systolic Array
// Manages input data distribution to the systolic array
// Contains shift registers for each row and column input
//-----------------------------------------------------------------------------

module RegisterFile #(
    parameter ARRAY_SIZE = 256,
    parameter DATA_WIDTH = 16
)(
    input  wire                     clk,
    input  wire                     rst,
    input  wire                     en,

    // Control signals
    input  wire                     load_row,       // Load data into row registers
    input  wire                     load_col,       // Load data into column registers
    input  wire                     shift_row,      // Shift row registers
    input  wire                     shift_col,      // Shift column registers

    // Write interface for individual elements
    input  wire [7:0]               row_idx,
    input  wire [7:0]               col_idx,
    input  wire [DATA_WIDTH-1:0]    write_data,
    input  wire                     write_row_en,
    input  wire                     write_col_en,

    // Read interface for individual elements
    input  wire [7:0]               read_row_idx,
    input  wire [7:0]               read_col_idx,
    output wire [DATA_WIDTH-1:0]    read_row_data,
    output wire [DATA_WIDTH-1:0]    read_col_data,

    // Output to systolic array (active data being fed)
    output wire [ARRAY_SIZE*DATA_WIDTH-1:0] row_outputs,
    output wire [ARRAY_SIZE*DATA_WIDTH-1:0] col_outputs
);

    // Row registers (one shift register per row)
    reg [DATA_WIDTH-1:0] row_regs [0:ARRAY_SIZE-1][0:ARRAY_SIZE-1];

    // Column registers (one shift register per column)
    reg [DATA_WIDTH-1:0] col_regs [0:ARRAY_SIZE-1][0:ARRAY_SIZE-1];

    // Current output position counters
    reg [8:0] row_out_idx [0:ARRAY_SIZE-1];
    reg [8:0] col_out_idx [0:ARRAY_SIZE-1];

    integer i, j;

    // Row register operations
    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < ARRAY_SIZE; i = i + 1) begin
                for (j = 0; j < ARRAY_SIZE; j = j + 1) begin
                    row_regs[i][j] <= {DATA_WIDTH{1'b0}};
                end
                row_out_idx[i] <= 9'd0;
            end
        end else if (en) begin
            if (write_row_en) begin
                row_regs[row_idx][col_idx] <= write_data;
            end

            if (shift_row) begin
                for (i = 0; i < ARRAY_SIZE; i = i + 1) begin
                    if (row_out_idx[i] < ARRAY_SIZE) begin
                        row_out_idx[i] <= row_out_idx[i] + 1;
                    end
                end
            end

            if (load_row) begin
                for (i = 0; i < ARRAY_SIZE; i = i + 1) begin
                    row_out_idx[i] <= 9'd0;
                end
            end
        end
    end

    // Column register operations
    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < ARRAY_SIZE; i = i + 1) begin
                for (j = 0; j < ARRAY_SIZE; j = j + 1) begin
                    col_regs[i][j] <= {DATA_WIDTH{1'b0}};
                end
                col_out_idx[i] <= 9'd0;
            end
        end else if (en) begin
            if (write_col_en) begin
                col_regs[row_idx][col_idx] <= write_data;
            end

            if (shift_col) begin
                for (i = 0; i < ARRAY_SIZE; i = i + 1) begin
                    if (col_out_idx[i] < ARRAY_SIZE) begin
                        col_out_idx[i] <= col_out_idx[i] + 1;
                    end
                end
            end

            if (load_col) begin
                for (i = 0; i < ARRAY_SIZE; i = i + 1) begin
                    col_out_idx[i] <= 9'd0;
                end
            end
        end
    end

    // Generate row outputs
    genvar r;
    generate
        for (r = 0; r < ARRAY_SIZE; r = r + 1) begin : gen_row_out
            assign row_outputs[r*DATA_WIDTH +: DATA_WIDTH] =
                (row_out_idx[r] < ARRAY_SIZE) ? row_regs[r][row_out_idx[r]] : {DATA_WIDTH{1'b0}};
        end
    endgenerate

    // Generate column outputs
    genvar c;
    generate
        for (c = 0; c < ARRAY_SIZE; c = c + 1) begin : gen_col_out
            assign col_outputs[c*DATA_WIDTH +: DATA_WIDTH] =
                (col_out_idx[c] < ARRAY_SIZE) ? col_regs[col_out_idx[c]][c] : {DATA_WIDTH{1'b0}};
        end
    endgenerate

    // Read interface
    assign read_row_data = row_regs[read_row_idx][read_col_idx];
    assign read_col_data = col_regs[read_row_idx][read_col_idx];

endmodule
