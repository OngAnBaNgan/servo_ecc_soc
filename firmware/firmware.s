// Basic firmware for SERV-ECC SoC
// This firmware demonstrates:
// 1. System initialization
// 2. UART communication
// 3. ECC operation test
// 4. GPIO control

// Memory map
#define RAM_BASE     0x00000000
#define UART_BASE    0x00100000  
#define ECC_BASE     0x00200000

// UART registers
#define UART_DATA    (UART_BASE + 0x00)
#define UART_STATUS  (UART_BASE + 0x04)

// ECC registers
#define ECC_CONTROL  (ECC_BASE + 0x0000)
#define ECC_STATUS   (ECC_BASE + 0x0004)
#define ECC_INPUT    (ECC_BASE + 0x0020)  // Base for input data
#define ECC_OUTPUT_X (ECC_BASE + 0x0040)  // Base for X output
#define ECC_OUTPUT_Y (ECC_BASE + 0x0060)  // Base for Y output

.section .text
.global _start

_start:
    // Initialize stack pointer (top of RAM)
    li sp, 0x00000400  // 1KB RAM, stack at top
    
    // Send startup message via UART
    la a0, startup_msg
    call uart_print_string
    
    // Test ECC operation
    call test_ecc_operation
    
    // Main loop - echo UART and show ECC status
main_loop:
    // Check for UART input
    call uart_check_input
    beqz a0, check_ecc_status
    
    // Echo received character
    call uart_send_byte
    
check_ecc_status:
    // Read ECC status and show on GPIO (already handled by hardware)
    
    // Small delay
    li a0, 1000
    call delay
    
    j main_loop

//=======================================================================
// UART Functions
//=======================================================================

// Print null-terminated string
// Input: a0 = pointer to string
uart_print_string:
    addi sp, sp, -8
    sw ra, 4(sp)
    sw a1, 0(sp)
    
    mv a1, a0
uart_print_loop:
    lb a0, 0(a1)
    beqz a0, uart_print_done
    call uart_send_byte
    addi a1, a1, 1
    j uart_print_loop
    
uart_print_done:
    lw a1, 0(sp)
    lw ra, 4(sp)
    addi sp, sp, 8
    ret

// Send single byte via UART
// Input: a0 = byte to send
uart_send_byte:
    addi sp, sp, -4
    sw a1, 0(sp)
    
    // Wait for TX ready
uart_wait_tx:
    li a1, UART_STATUS
    lw a1, 0(a1)
    andi a1, a1, 0x01  // Check TX ready bit
    beqz a1, uart_wait_tx
    
    // Send byte
    li a1, UART_DATA
    sw a0, 0(a1)
    
    lw a1, 0(sp)
    addi sp, sp, 4
    ret

// Check for UART input
// Returns: a0 = received byte (0 if none)
uart_check_input:
    li a1, UART_STATUS
    lw a1, 0(a1)
    andi a1, a1, 0x02  // Check RX valid bit
    beqz a1, uart_no_input
    
    // Read byte
    li a1, UART_DATA
    lw a0, 0(a1)
    ret
    
uart_no_input:
    li a0, 0
    ret

//=======================================================================
// ECC Functions
//=======================================================================

// Test ECC operation with known values
test_ecc_operation:
    addi sp, sp, -4
    sw ra, 0(sp)
    
    // Send test message
    la a0, ecc_test_msg
    call uart_print_string
    
    // Load test input data into ECC input registers
    // Using a simple test pattern: 0x123456789ABCDEF...
    li a0, ECC_INPUT + 0   // Input word 0
    li a1, 0x9ABCDEF0
    sw a1, 0(a0)
    
    li a0, ECC_INPUT + 4   // Input word 1  
    li a1, 0x12345678
    sw a1, 0(a0)
    
    li a0, ECC_INPUT + 8   // Input word 2
    li a1, 0xDEADBEEF
    sw a1, 0(a0)
    
    li a0, ECC_INPUT + 12  // Input word 3
    li a1, 0xCAFEBABE
    sw a1, 0(a0)
    
    li a0, ECC_INPUT + 16  // Input word 4
    li a1, 0x0BADF00D
    sw a1, 0(a0)
    
    li a0, ECC_INPUT + 20  // Input word 5
    li a1, 0x00000007      // Upper bits
    sw a1, 0(a0)
    
    // Enable ECC and start operation
    li a0, ECC_CONTROL
    li a1, 0x03           // Enable=1, Start=1
    sw a1, 0(a0)
    
    // Wait for completion
ecc_wait_done:
    li a0, ECC_STATUS
    lw a1, 0(a0)
    andi a1, a1, 0x01     // Check done bit
    beqz a1, ecc_wait_done
    
    // Send completion message
    la a0, ecc_done_msg
    call uart_print_string
    
    // Could read and display results here
    // For now, just indicate completion
    
    lw ra, 0(sp)
    addi sp, sp, 4
    ret

//=======================================================================
// Utility Functions
//=======================================================================

// Simple delay loop
// Input: a0 = delay count
delay:
    beqz a0, delay_done
    addi a0, a0, -1
    j delay
delay_done:
    ret

//=======================================================================
// Data Section
//=======================================================================

.section .data

startup_msg:
    .string "SERV-ECC SoC Started!\r\n"
    .string "System Clock: 32MHz\r\n"
    .string "UART: 115200 baud\r\n"
    .string "ECC: GF(2^163) ready\r\n"
    .string "Ready for commands...\r\n"

ecc_test_msg:
    .string "Starting ECC test...\r\n"

ecc_done_msg:
    .string "ECC operation completed!\r\n"

.end