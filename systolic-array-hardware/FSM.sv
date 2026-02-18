`timescale 1ns / 1ps
//-----------------------------------------------------------------------------
// Finite State Machine for 256x256 Systolic Array Control
// States: IDLE -> WRITE -> LOAD -> MATMUL -> READ -> IDLE
//-----------------------------------------------------------------------------

module FSM #(
    parameter ARRAY_SIZE = 256
)(
    input  wire        clk,
    input  wire        rst,
    input  wire        en,

    // Control inputs
    input  wire        start_write,    // Begin writing data
    input  wire        start_load,     // Begin loading to array
    input  wire        start_matmul,   // Begin matrix multiplication
    input  wire        start_read,     // Begin reading results

    // Status outputs
    output reg         busy,
    output reg         write_active,
    output reg         load_active,
    output reg         matmul_active,
    output reg         read_active,
    output reg         done,
    output reg         interrupt,

    // Counter for tracking progress
    output reg  [15:0] cycle_count,

    // Debug LEDs
    output wire        idle_led,
    output wire        write_led,
    output wire        load_led,
    output wire        matmul_led,
    output wire        read_led
);

    // State encoding
    localparam [2:0] IDLE   = 3'b000;
    localparam [2:0] WRITE  = 3'b001;
    localparam [2:0] LOAD   = 3'b010;
    localparam [2:0] MATMUL = 3'b011;
    localparam [2:0] READ   = 3'b100;

    // Timing parameters for 256x256 array
    localparam MAX_LOAD_CYCLES   = ARRAY_SIZE + 8;       // 264 cycles
    localparam MAX_MATMUL_CYCLES = 3 * ARRAY_SIZE;       // 768 cycles (data propagation)
    localparam MAX_READ_CYCLES   = ARRAY_SIZE + 8;       // 264 cycles

    reg [2:0] state, next_state;

    // State register
    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
        end else if (en) begin
            state <= next_state;
        end
    end

    // Next state logic
    always @(*) begin
        next_state = state;
        case (state)
            IDLE: begin
                if (start_write)
                    next_state = WRITE;
                else if (start_load)
                    next_state = LOAD;
                else if (start_matmul)
                    next_state = MATMUL;
                else if (start_read)
                    next_state = READ;
            end

            WRITE: begin
                if (start_load)
                    next_state = LOAD;
                else if (!start_write)
                    next_state = IDLE;
            end

            LOAD: begin
                if (cycle_count >= MAX_LOAD_CYCLES)
                    next_state = IDLE;
            end

            MATMUL: begin
                if (cycle_count >= MAX_MATMUL_CYCLES)
                    next_state = IDLE;
            end

            READ: begin
                if (cycle_count >= MAX_READ_CYCLES)
                    next_state = IDLE;
                else if (!start_read)
                    next_state = IDLE;
            end

            default: next_state = IDLE;
        endcase
    end

    // Output logic and cycle counter
    always @(posedge clk) begin
        if (rst) begin
            busy          <= 1'b0;
            write_active  <= 1'b0;
            load_active   <= 1'b0;
            matmul_active <= 1'b0;
            read_active   <= 1'b0;
            done          <= 1'b0;
            interrupt     <= 1'b0;
            cycle_count   <= 16'd0;
        end else if (en) begin
            // Default values
            done      <= 1'b0;
            interrupt <= 1'b0;

            case (state)
                IDLE: begin
                    busy          <= 1'b0;
                    write_active  <= 1'b0;
                    load_active   <= 1'b0;
                    matmul_active <= 1'b0;
                    read_active   <= 1'b0;
                    cycle_count   <= 16'd0;
                end

                WRITE: begin
                    busy         <= 1'b1;
                    write_active <= 1'b1;
                    cycle_count  <= cycle_count + 1;
                end

                LOAD: begin
                    busy        <= 1'b1;
                    load_active <= 1'b1;
                    cycle_count <= cycle_count + 1;
                    if (cycle_count >= MAX_LOAD_CYCLES - 1) begin
                        done      <= 1'b1;
                        interrupt <= 1'b1;
                    end
                end

                MATMUL: begin
                    busy          <= 1'b1;
                    matmul_active <= 1'b1;
                    cycle_count   <= cycle_count + 1;
                    if (cycle_count >= MAX_MATMUL_CYCLES - 1) begin
                        done      <= 1'b1;
                        interrupt <= 1'b1;
                    end
                end

                READ: begin
                    busy        <= 1'b1;
                    read_active <= 1'b1;
                    cycle_count <= cycle_count + 1;
                end
            endcase
        end
    end

    // LED outputs
    assign idle_led   = (state == IDLE);
    assign write_led  = (state == WRITE);
    assign load_led   = (state == LOAD);
    assign matmul_led = (state == MATMUL);
    assign read_led   = (state == READ);

endmodule
