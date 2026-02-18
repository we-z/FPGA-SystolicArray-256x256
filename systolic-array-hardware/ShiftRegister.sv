`timescale 1ns / 1ps
//-----------------------------------------------------------------------------
// Parameterized Shift Register for Systolic Array Data Feeding
// Supports both parallel load and serial shift operations
//-----------------------------------------------------------------------------

module ShiftRegister #(
    parameter DEPTH      = 256,
    parameter DATA_WIDTH = 16
)(
    input  wire                     clk,
    input  wire                     rst,
    input  wire                     en,

    // Control
    input  wire                     load,       // Parallel load
    input  wire                     shift,      // Shift operation

    // Parallel data interface
    input  wire [DEPTH*DATA_WIDTH-1:0]  data_in,
    output wire [DEPTH*DATA_WIDTH-1:0]  data_out,

    // Serial interface
    input  wire [DATA_WIDTH-1:0]    serial_in,
    output wire [DATA_WIDTH-1:0]    serial_out,

    // Index-based write
    input  wire [$clog2(DEPTH)-1:0] write_idx,
    input  wire [DATA_WIDTH-1:0]    write_data,
    input  wire                     write_en
);

    reg [DATA_WIDTH-1:0] registers [0:DEPTH-1];

    integer i;

    // Shift and load operations
    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < DEPTH; i = i + 1) begin
                registers[i] <= {DATA_WIDTH{1'b0}};
            end
        end else if (en) begin
            if (load) begin
                // Parallel load
                for (i = 0; i < DEPTH; i = i + 1) begin
                    registers[i] <= data_in[i*DATA_WIDTH +: DATA_WIDTH];
                end
            end else if (shift) begin
                // Shift right, serial_in enters at position 0
                registers[0] <= serial_in;
                for (i = 1; i < DEPTH; i = i + 1) begin
                    registers[i] <= registers[i-1];
                end
            end else if (write_en) begin
                // Index-based write
                registers[write_idx] <= write_data;
            end
        end
    end

    // Parallel output
    genvar g;
    generate
        for (g = 0; g < DEPTH; g = g + 1) begin : gen_out
            assign data_out[g*DATA_WIDTH +: DATA_WIDTH] = registers[g];
        end
    endgenerate

    // Serial output (last element)
    assign serial_out = registers[DEPTH-1];

endmodule
