`timescale 1ns / 1ps
//-----------------------------------------------------------------------------
// Processing Element (PE) for Systolic Array
// Performs: ACC <= ACC + (A * B)
// Data flows: A passes right, B passes down
//-----------------------------------------------------------------------------

module PE #(
    parameter DATA_WIDTH = 16,
    parameter ACC_WIDTH  = 32    // Wider accumulator to prevent overflow
)(
    input  wire                    clk,
    input  wire                    rst,
    input  wire                    en,

    // Input data
    input  wire [DATA_WIDTH-1:0]   A_in,
    input  wire [DATA_WIDTH-1:0]   B_in,

    // Output data (passed to neighbors)
    output reg  [DATA_WIDTH-1:0]   A_out,
    output reg  [DATA_WIDTH-1:0]   B_out,

    // Accumulated result
    output wire [ACC_WIDTH-1:0]    C_out
);

    reg [ACC_WIDTH-1:0] acc;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            acc   <= {ACC_WIDTH{1'b0}};
            A_out <= {DATA_WIDTH{1'b0}};
            B_out <= {DATA_WIDTH{1'b0}};
        end else if (en) begin
            // Multiply-accumulate
            acc <= acc + (A_in * B_in);
            // Pass data to neighbors (systolic flow)
            A_out <= A_in;
            B_out <= B_in;
        end
    end

    assign C_out = acc;

endmodule
