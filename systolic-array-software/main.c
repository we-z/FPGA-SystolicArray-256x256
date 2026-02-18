/*
 * main.c
 * Driver and test application for 256x256 Systolic Array
 */

#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include "SystolicArray.h"

//-----------------------------------------------------------------------------
// Software Reference Implementation
//-----------------------------------------------------------------------------

void matmul_reference(const sa_matrix_t A, const sa_matrix_t B,
                      sa_acc_t C[ARRAY_SIZE][ARRAY_SIZE]) {
    for (int i = 0; i < ARRAY_SIZE; i++) {
        for (int j = 0; j < ARRAY_SIZE; j++) {
            C[i][j] = 0;
            for (int k = 0; k < ARRAY_SIZE; k++) {
                C[i][j] += (sa_acc_t)A[i][k] * (sa_acc_t)B[k][j];
            }
        }
    }
}

//-----------------------------------------------------------------------------
// Driver Implementation (Platform-specific - modify for your target)
//-----------------------------------------------------------------------------

#ifdef SIMULATION_MODE

// Simulated registers for testing without hardware
static uint32_t sim_ctrl = 0;
static uint32_t sim_status = 0;
static sa_data_t sim_matrix_a[ARRAY_SIZE][ARRAY_SIZE];
static sa_data_t sim_matrix_b[ARRAY_SIZE][ARRAY_SIZE];
static sa_acc_t  sim_matrix_c[ARRAY_SIZE][ARRAY_SIZE];

void sa_init(void) {
    printf("Initializing 256x256 Systolic Array (Simulation Mode)\n");
    sim_ctrl = 0;
    sim_status = 0;
    memset(sim_matrix_a, 0, sizeof(sim_matrix_a));
    memset(sim_matrix_b, 0, sizeof(sim_matrix_b));
    memset(sim_matrix_c, 0, sizeof(sim_matrix_c));
}

void sa_reset(void) {
    sim_ctrl = CTRL_RST;
    memset(sim_matrix_c, 0, sizeof(sim_matrix_c));
    sim_ctrl = 0;
    sim_status = 0;
}

void sa_write_matrix_a(const sa_matrix_t matrix) {
    memcpy(sim_matrix_a, matrix, sizeof(sim_matrix_a));
}

void sa_write_matrix_b(const sa_matrix_t matrix) {
    memcpy(sim_matrix_b, matrix, sizeof(sim_matrix_b));
}

void sa_read_matrix_c(sa_acc_t result[ARRAY_SIZE][ARRAY_SIZE]) {
    memcpy(result, sim_matrix_c, sizeof(sim_matrix_c));
}

void sa_write_element(uint8_t row, uint8_t col, sa_data_t value, int matrix_sel) {
    if (matrix_sel == 0) {
        sim_matrix_a[row][col] = value;
    } else {
        sim_matrix_b[row][col] = value;
    }
}

sa_acc_t sa_read_element(uint8_t row, uint8_t col) {
    return sim_matrix_c[row][col];
}

void sa_start_compute(void) {
    sim_ctrl |= CTRL_COMPUTE;
    sim_status |= STATUS_BUSY;

    // Perform computation in simulation
    matmul_reference(sim_matrix_a, sim_matrix_b, sim_matrix_c);

    sim_status &= ~STATUS_BUSY;
    sim_status |= STATUS_DONE;
}

void sa_wait_complete(void) {
    // In simulation, computation is synchronous
    while (sim_status & STATUS_BUSY) {
        // Wait
    }
}

int sa_compute_blocking(void) {
    sa_start_compute();
    sa_wait_complete();
    return 0;
}

int sa_get_status(void) {
    return sim_status;
}

int sa_is_busy(void) {
    return (sim_status & STATUS_BUSY) != 0;
}

#else

// Real hardware implementation
void sa_init(void) {
    printf("Initializing 256x256 Systolic Array\n");
    SA_RESET();
    SA_ENABLE();
}

void sa_reset(void) {
    SA_RESET();
    SA_ENABLE();
}

void sa_write_matrix_a(const sa_matrix_t matrix) {
    for (int i = 0; i < ARRAY_SIZE; i++) {
        for (int j = 0; j < ARRAY_SIZE; j++) {
            sa_write_element(i, j, matrix[i][j], 0);
        }
    }
}

void sa_write_matrix_b(const sa_matrix_t matrix) {
    for (int i = 0; i < ARRAY_SIZE; i++) {
        for (int j = 0; j < ARRAY_SIZE; j++) {
            sa_write_element(i, j, matrix[i][j], 1);
        }
    }
}

void sa_read_matrix_c(sa_acc_t result[ARRAY_SIZE][ARRAY_SIZE]) {
    SA_WRITE_REG(SA_CTRL_ADDR, CTRL_EN | CTRL_READ);
    for (int i = 0; i < ARRAY_SIZE; i++) {
        for (int j = 0; j < ARRAY_SIZE; j++) {
            result[i][j] = sa_read_element(i, j);
        }
    }
}

void sa_write_element(uint8_t row, uint8_t col, sa_data_t value, int matrix_sel) {
    SA_WRITE_REG(SA_ROW_ADDR, row);
    SA_WRITE_REG(SA_COL_ADDR, col);
    SA_WRITE_REG(SA_DATA_IN_ADDR, value);

    uint32_t ctrl = CTRL_EN | CTRL_WRITE;
    if (matrix_sel) ctrl |= CTRL_MATRIX_SEL;
    SA_WRITE_REG(SA_CTRL_ADDR, ctrl);
}

sa_acc_t sa_read_element(uint8_t row, uint8_t col) {
    SA_WRITE_REG(SA_ROW_ADDR, row);
    SA_WRITE_REG(SA_COL_ADDR, col);
    return SA_READ_REG(SA_DATA_OUT_ADDR);
}

void sa_start_compute(void) {
    SA_WRITE_REG(SA_CTRL_ADDR, CTRL_EN | CTRL_LOAD);
    while (SA_IS_BUSY());

    SA_WRITE_REG(SA_CTRL_ADDR, CTRL_EN | CTRL_COMPUTE);
}

void sa_wait_complete(void) {
    while (SA_IS_BUSY());
}

int sa_compute_blocking(void) {
    sa_start_compute();
    sa_wait_complete();
    return SA_IS_DONE() ? 0 : -1;
}

int sa_get_status(void) {
    return SA_READ_REG(SA_STATUS_ADDR);
}

int sa_is_busy(void) {
    return SA_IS_BUSY();
}

#endif // SIMULATION_MODE

//-----------------------------------------------------------------------------
// Test Functions
//-----------------------------------------------------------------------------

void generate_random_matrix(sa_matrix_t matrix, int max_val) {
    for (int i = 0; i < ARRAY_SIZE; i++) {
        for (int j = 0; j < ARRAY_SIZE; j++) {
            matrix[i][j] = rand() % max_val;
        }
    }
}

void generate_identity_matrix(sa_matrix_t matrix) {
    memset(matrix, 0, sizeof(sa_matrix_t));
    for (int i = 0; i < ARRAY_SIZE; i++) {
        matrix[i][i] = 1;
    }
}

int verify_results(const sa_acc_t hw_result[ARRAY_SIZE][ARRAY_SIZE],
                   const sa_acc_t sw_result[ARRAY_SIZE][ARRAY_SIZE]) {
    int errors = 0;
    for (int i = 0; i < ARRAY_SIZE; i++) {
        for (int j = 0; j < ARRAY_SIZE; j++) {
            if (hw_result[i][j] != sw_result[i][j]) {
                if (errors < 10) {
                    printf("Mismatch at [%d][%d]: HW=%d, SW=%d\n",
                           i, j, hw_result[i][j], sw_result[i][j]);
                }
                errors++;
            }
        }
    }
    return errors;
}

//-----------------------------------------------------------------------------
// Main
//-----------------------------------------------------------------------------

int main(int argc, char *argv[]) {
    printf("==============================================\n");
    printf("  256x256 Systolic Array Test Application\n");
    printf("  Total PEs: %d\n", TOTAL_PES);
    printf("==============================================\n\n");

    // Allocate matrices (static for simplicity, could use malloc for large arrays)
    static sa_matrix_t matrix_a;
    static sa_matrix_t matrix_b;
    static sa_acc_t hw_result[ARRAY_SIZE][ARRAY_SIZE];
    static sa_acc_t sw_result[ARRAY_SIZE][ARRAY_SIZE];

    // Initialize
    srand(time(NULL));
    sa_init();

    //------------------------------------------------------------------
    // Test 1: Identity matrix multiplication
    //------------------------------------------------------------------
    printf("Test 1: Identity Matrix Multiplication\n");
    printf("  A = random, B = identity, C should equal A\n");

    generate_random_matrix(matrix_a, 10);
    generate_identity_matrix(matrix_b);

    sa_write_matrix_a(matrix_a);
    sa_write_matrix_b(matrix_b);

    clock_t start = clock();
    sa_compute_blocking();
    clock_t end = clock();

    sa_read_matrix_c(hw_result);
    matmul_reference(matrix_a, matrix_b, sw_result);

    int errors = verify_results(hw_result, sw_result);
    printf("  Errors: %d\n", errors);
    printf("  Time: %.3f ms\n", (double)(end - start) * 1000.0 / CLOCKS_PER_SEC);
    printf("  Result: %s\n\n", errors == 0 ? "PASS" : "FAIL");

    //------------------------------------------------------------------
    // Test 2: Small values multiplication
    //------------------------------------------------------------------
    printf("Test 2: Small Values Multiplication\n");
    printf("  A = random [0-5], B = random [0-5]\n");

    generate_random_matrix(matrix_a, 5);
    generate_random_matrix(matrix_b, 5);

    sa_reset();
    sa_write_matrix_a(matrix_a);
    sa_write_matrix_b(matrix_b);

    start = clock();
    sa_compute_blocking();
    end = clock();

    sa_read_matrix_c(hw_result);
    matmul_reference(matrix_a, matrix_b, sw_result);

    errors = verify_results(hw_result, sw_result);
    printf("  Errors: %d\n", errors);
    printf("  Time: %.3f ms\n", (double)(end - start) * 1000.0 / CLOCKS_PER_SEC);
    printf("  Result: %s\n\n", errors == 0 ? "PASS" : "FAIL");

    //------------------------------------------------------------------
    // Test 3: Performance benchmark
    //------------------------------------------------------------------
    printf("Test 3: Performance Benchmark\n");
    printf("  Running 10 matrix multiplications...\n");

    generate_random_matrix(matrix_a, 100);
    generate_random_matrix(matrix_b, 100);
    sa_write_matrix_a(matrix_a);
    sa_write_matrix_b(matrix_b);

    start = clock();
    for (int i = 0; i < 10; i++) {
        sa_reset();
        sa_compute_blocking();
    }
    end = clock();

    double total_time = (double)(end - start) / CLOCKS_PER_SEC;
    double ops_per_matmul = 2.0 * ARRAY_SIZE * ARRAY_SIZE * ARRAY_SIZE;
    double total_ops = ops_per_matmul * 10;
    double gops = total_ops / total_time / 1e9;

    printf("  Total time: %.3f s\n", total_time);
    printf("  Average per matmul: %.3f ms\n", total_time * 100);
    printf("  Throughput: %.2f GOPS\n\n", gops);

    //------------------------------------------------------------------
    // Summary
    //------------------------------------------------------------------
    printf("==============================================\n");
    printf("  Test Complete\n");
    printf("  Array Specifications:\n");
    printf("    - Size: %d x %d\n", ARRAY_SIZE, ARRAY_SIZE);
    printf("    - Total PEs: %d\n", TOTAL_PES);
    printf("    - Data Width: %d bits\n", DATA_WIDTH);
    printf("    - Accumulator: %d bits\n", ACC_WIDTH);
    printf("    - Peak: %.2f TOPS @ 100MHz (theoretical)\n",
           (double)TOTAL_PES * 2 * 100e6 / 1e12);
    printf("==============================================\n");

    return 0;
}
