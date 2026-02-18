/*
 * SystolicArray.h
 * Hardware definitions for 256x256 Systolic Array
 * Designed for HBM-equipped FPGAs (e.g., Alveo U280)
 */

#ifndef SYSTOLIC_ARRAY_H
#define SYSTOLIC_ARRAY_H

#include <stdint.h>

//-----------------------------------------------------------------------------
// Array Configuration
//-----------------------------------------------------------------------------
#define ARRAY_SIZE      256
#define DATA_WIDTH      16
#define ACC_WIDTH       32
#define TOTAL_PES       (ARRAY_SIZE * ARRAY_SIZE)  // 65,536

//-----------------------------------------------------------------------------
// Memory Map (Base addresses - adjust for your platform)
//-----------------------------------------------------------------------------
#define SA_BASE_ADDR        0x80000000

// Control registers
#define SA_CTRL_ADDR        (SA_BASE_ADDR + 0x0000)
#define SA_STATUS_ADDR      (SA_BASE_ADDR + 0x0004)
#define SA_ROW_ADDR         (SA_BASE_ADDR + 0x0008)
#define SA_COL_ADDR         (SA_BASE_ADDR + 0x000C)
#define SA_DATA_IN_ADDR     (SA_BASE_ADDR + 0x0010)
#define SA_DATA_OUT_ADDR    (SA_BASE_ADDR + 0x0014)
#define SA_INTERRUPT_ADDR   (SA_BASE_ADDR + 0x0018)

// Matrix memory regions (for HBM/DDR)
#define MATRIX_A_BASE       (SA_BASE_ADDR + 0x100000)    // 1MB offset
#define MATRIX_B_BASE       (SA_BASE_ADDR + 0x200000)    // 2MB offset
#define MATRIX_C_BASE       (SA_BASE_ADDR + 0x300000)    // 3MB offset

//-----------------------------------------------------------------------------
// Control Register Bits
//-----------------------------------------------------------------------------
#define CTRL_EN             (1 << 0)
#define CTRL_RST            (1 << 1)
#define CTRL_WRITE          (1 << 2)
#define CTRL_LOAD           (1 << 3)
#define CTRL_COMPUTE        (1 << 4)
#define CTRL_READ           (1 << 5)
#define CTRL_MATRIX_SEL     (1 << 6)    // 0=A, 1=B

//-----------------------------------------------------------------------------
// Status Register Bits
//-----------------------------------------------------------------------------
#define STATUS_BUSY         (1 << 0)
#define STATUS_DONE         (1 << 1)
#define STATUS_INTERRUPT    (1 << 2)
#define STATUS_ERROR        (1 << 3)

//-----------------------------------------------------------------------------
// Timing Constants (at 100MHz clock)
//-----------------------------------------------------------------------------
#define LOAD_CYCLES         (ARRAY_SIZE + 8)        // 264 cycles
#define COMPUTE_CYCLES      (3 * ARRAY_SIZE)        // 768 cycles
#define READ_CYCLES         (ARRAY_SIZE + 8)        // 264 cycles
#define TOTAL_CYCLES        (LOAD_CYCLES + COMPUTE_CYCLES + READ_CYCLES)

//-----------------------------------------------------------------------------
// Macros for Memory-Mapped I/O
//-----------------------------------------------------------------------------
#define SA_WRITE_REG(addr, val)     (*(volatile uint32_t *)(addr) = (val))
#define SA_READ_REG(addr)           (*(volatile uint32_t *)(addr))

//-----------------------------------------------------------------------------
// Helper Macros
//-----------------------------------------------------------------------------
#define SA_ENABLE()         SA_WRITE_REG(SA_CTRL_ADDR, SA_READ_REG(SA_CTRL_ADDR) | CTRL_EN)
#define SA_DISABLE()        SA_WRITE_REG(SA_CTRL_ADDR, SA_READ_REG(SA_CTRL_ADDR) & ~CTRL_EN)
#define SA_RESET()          SA_WRITE_REG(SA_CTRL_ADDR, CTRL_RST)
#define SA_IS_BUSY()        (SA_READ_REG(SA_STATUS_ADDR) & STATUS_BUSY)
#define SA_IS_DONE()        (SA_READ_REG(SA_STATUS_ADDR) & STATUS_DONE)

//-----------------------------------------------------------------------------
// Data Types
//-----------------------------------------------------------------------------
typedef int16_t  sa_data_t;     // 16-bit signed data
typedef int32_t  sa_acc_t;      // 32-bit accumulator
typedef uint16_t sa_udata_t;    // 16-bit unsigned data

// Matrix type for 256x256
typedef sa_data_t sa_matrix_t[ARRAY_SIZE][ARRAY_SIZE];

//-----------------------------------------------------------------------------
// Function Prototypes
//-----------------------------------------------------------------------------

// Initialization
void sa_init(void);
void sa_reset(void);

// Data transfer
void sa_write_matrix_a(const sa_matrix_t matrix);
void sa_write_matrix_b(const sa_matrix_t matrix);
void sa_read_matrix_c(sa_acc_t result[ARRAY_SIZE][ARRAY_SIZE]);

// Single element access
void sa_write_element(uint8_t row, uint8_t col, sa_data_t value, int matrix_sel);
sa_acc_t sa_read_element(uint8_t row, uint8_t col);

// Computation
void sa_start_compute(void);
void sa_wait_complete(void);
int sa_compute_blocking(void);

// Status
int sa_get_status(void);
int sa_is_busy(void);

#endif // SYSTOLIC_ARRAY_H
