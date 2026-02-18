`timescale 1ns / 1ps
//-----------------------------------------------------------------------------
// Top-Level Module for 256x256 Systolic Array
// Integrates: Systolic Array Tile, Controller, FSM, Register Files
// Designed for HBM-equipped FPGAs (e.g., Alveo U280)
//-----------------------------------------------------------------------------

module SystolicArrayTop #(
    parameter ARRAY_SIZE = 256,
    parameter DATA_WIDTH = 16,
    parameter ACC_WIDTH  = 32
)(
    input  wire                     clk,
    input  wire                     rst,
    input  wire                     en,

    // AXI-like control interface
    input  wire [15:0]              ctrl_addr,      // Control/status register address
    input  wire [31:0]              ctrl_wdata,     // Write data
    input  wire                     ctrl_wen,       // Write enable
    output reg  [31:0]              ctrl_rdata,     // Read data

    // High-bandwidth data interface (for HBM)
    input  wire [DATA_WIDTH-1:0]    data_in,
    output wire [ACC_WIDTH-1:0]     data_out,

    // Matrix addressing
    input  wire [7:0]               row_addr,
    input  wire [7:0]               col_addr,
    input  wire                     matrix_sel,     // 0=A, 1=B

    // Control signals
    input  wire                     write_cmd,
    input  wire                     load_cmd,
    input  wire                     compute_cmd,
    input  wire                     read_cmd,

    // Status outputs
    output wire                     busy,
    output wire                     done,
    output wire                     interrupt,

    // Debug LEDs
    output wire [4:0]               status_leds
);

    // Internal signals
    wire [ARRAY_SIZE*DATA_WIDTH-1:0] row_inputs;
    wire [ARRAY_SIZE*DATA_WIDTH-1:0] col_inputs;
    wire [ARRAY_SIZE*DATA_WIDTH-1:0] row_outputs;
    wire [ARRAY_SIZE*DATA_WIDTH-1:0] col_outputs;

    // For simulation/small designs, we expose all results
    // For actual 256x256, this would be too large (2M bits)
    // Instead, use selective readout through controller
    wire [ARRAY_SIZE*ARRAY_SIZE*ACC_WIDTH-1:0] all_results;

    wire array_en;
    wire array_rst;

    // Controller instance
    Controller #(
        .ARRAY_SIZE(ARRAY_SIZE),
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) controller_inst (
        .clk(clk),
        .rst(rst),
        .en(en),
        .write_en(write_cmd),
        .load_en(load_cmd),
        .matmul_en(compute_cmd),
        .read_en(read_cmd),
        .data_in(data_in),
        .data_out(data_out),
        .row_select(row_addr),
        .col_select(col_addr),
        .matrix_select(matrix_sel),
        .row_data(row_inputs),
        .col_data(col_inputs),
        .array_en(array_en),
        .array_rst(array_rst),
        .busy(busy),
        .done(done),
        .interrupt(interrupt)
    );

    // Systolic Array instance
    SystolicArrayTile #(
        .ARRAY_SIZE(ARRAY_SIZE),
        .DATA_WIDTH(DATA_WIDTH),
        .ACC_WIDTH(ACC_WIDTH)
    ) systolic_array_inst (
        .clk(clk),
        .rst(rst | array_rst),
        .en(array_en),
        .row_inputs(row_inputs),
        .col_inputs(col_inputs),
        .row_outputs(row_outputs),
        .col_outputs(col_outputs),
        .results(all_results)
    );

    // Control register read
    always @(posedge clk) begin
        if (rst) begin
            ctrl_rdata <= 32'd0;
        end else begin
            case (ctrl_addr)
                16'h0000: ctrl_rdata <= {29'd0, done, busy, en};
                16'h0004: ctrl_rdata <= {24'd0, row_addr};
                16'h0008: ctrl_rdata <= {24'd0, col_addr};
                16'h000C: ctrl_rdata <= ARRAY_SIZE;
                16'h0010: ctrl_rdata <= DATA_WIDTH;
                16'h0014: ctrl_rdata <= ACC_WIDTH;
                default:  ctrl_rdata <= 32'hDEADBEEF;
            endcase
        end
    end

    // Status LEDs: {interrupt, done, busy, compute_active, en}
    assign status_leds = {interrupt, done, busy, compute_cmd, en};

endmodule
