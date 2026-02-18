`timescale 1ns / 1ps
//-----------------------------------------------------------------------------
// Controller for 256x256 Systolic Array
// Manages data loading, matrix multiplication control, and result readout
//-----------------------------------------------------------------------------

module Controller #(
    parameter ARRAY_SIZE = 256,
    parameter DATA_WIDTH = 16,
    parameter ACC_WIDTH  = 32
)(
    input  wire                     clk,
    input  wire                     rst,
    input  wire                     en,

    // Control interface
    input  wire                     write_en,
    input  wire                     load_en,
    input  wire                     matmul_en,
    input  wire                     read_en,

    // Data interface (streaming)
    input  wire [DATA_WIDTH-1:0]    data_in,
    output reg  [ACC_WIDTH-1:0]     data_out,

    // Address interface
    input  wire [7:0]               row_select,    // 0-255
    input  wire [7:0]               col_select,    // 0-255
    input  wire                     matrix_select, // 0=A, 1=B

    // Systolic array interface
    output reg  [ARRAY_SIZE*DATA_WIDTH-1:0]  row_data,
    output reg  [ARRAY_SIZE*DATA_WIDTH-1:0]  col_data,
    output reg                               array_en,
    output reg                               array_rst,

    // Status
    output wire                     busy,
    output wire                     done,
    output wire                     interrupt
);

    // Internal memory for matrices A and B
    // Using block RAM inference
    reg [DATA_WIDTH-1:0] matrix_A [0:ARRAY_SIZE-1][0:ARRAY_SIZE-1];
    reg [DATA_WIDTH-1:0] matrix_B [0:ARRAY_SIZE-1][0:ARRAY_SIZE-1];

    // Result buffer (can read from systolic array results)
    reg [ACC_WIDTH-1:0] result_buffer;

    // Shift counters for systolic feeding
    reg [8:0] shift_count;

    // FSM instance
    wire        fsm_busy;
    wire        write_active;
    wire        load_active;
    wire        matmul_active;
    wire        read_active;
    wire        fsm_done;
    wire        fsm_interrupt;
    wire [15:0] cycle_count;

    FSM #(
        .ARRAY_SIZE(ARRAY_SIZE)
    ) fsm_inst (
        .clk(clk),
        .rst(rst),
        .en(en),
        .start_write(write_en),
        .start_load(load_en),
        .start_matmul(matmul_en),
        .start_read(read_en),
        .busy(fsm_busy),
        .write_active(write_active),
        .load_active(load_active),
        .matmul_active(matmul_active),
        .read_active(read_active),
        .done(fsm_done),
        .interrupt(fsm_interrupt),
        .cycle_count(cycle_count),
        .idle_led(),
        .write_led(),
        .load_led(),
        .matmul_led(),
        .read_led()
    );

    assign busy      = fsm_busy;
    assign done      = fsm_done;
    assign interrupt = fsm_interrupt;

    // Write data to internal memory
    always @(posedge clk) begin
        if (rst) begin
            // Memory will be initialized to 0 on reset
        end else if (en && write_active) begin
            if (matrix_select == 1'b0) begin
                matrix_A[row_select][col_select] <= data_in;
            end else begin
                matrix_B[row_select][col_select] <= data_in;
            end
        end
    end

    // Load data to systolic array (systolic feeding pattern)
    integer i;
    always @(posedge clk) begin
        if (rst) begin
            row_data    <= {(ARRAY_SIZE*DATA_WIDTH){1'b0}};
            col_data    <= {(ARRAY_SIZE*DATA_WIDTH){1'b0}};
            shift_count <= 9'd0;
            array_en    <= 1'b0;
            array_rst   <= 1'b1;
        end else if (en) begin
            array_rst <= 1'b0;

            if (load_active || matmul_active) begin
                array_en <= 1'b1;

                // Systolic data feeding pattern
                // Each cycle, shift in the next diagonal
                if (shift_count < ARRAY_SIZE) begin
                    // Feed row data with staggered timing
                    for (i = 0; i < ARRAY_SIZE; i = i + 1) begin
                        if (shift_count >= i && shift_count - i < ARRAY_SIZE) begin
                            row_data[i*DATA_WIDTH +: DATA_WIDTH] <= matrix_A[i][shift_count - i];
                        end else begin
                            row_data[i*DATA_WIDTH +: DATA_WIDTH] <= {DATA_WIDTH{1'b0}};
                        end
                    end

                    // Feed column data with staggered timing
                    for (i = 0; i < ARRAY_SIZE; i = i + 1) begin
                        if (shift_count >= i && shift_count - i < ARRAY_SIZE) begin
                            col_data[i*DATA_WIDTH +: DATA_WIDTH] <= matrix_B[shift_count - i][i];
                        end else begin
                            col_data[i*DATA_WIDTH +: DATA_WIDTH] <= {DATA_WIDTH{1'b0}};
                        end
                    end
                end else begin
                    // After all data fed, continue with zeros
                    row_data <= {(ARRAY_SIZE*DATA_WIDTH){1'b0}};
                    col_data <= {(ARRAY_SIZE*DATA_WIDTH){1'b0}};
                end

                shift_count <= shift_count + 1;
            end else begin
                array_en    <= 1'b0;
                shift_count <= 9'd0;
            end
        end
    end

    // Read results (directly output selected accumulator)
    always @(posedge clk) begin
        if (rst) begin
            data_out <= {ACC_WIDTH{1'b0}};
        end else if (en && read_active) begin
            // Result would come from systolic array - passed through top module
            data_out <= result_buffer;
        end
    end

endmodule
