`timescale 1ns / 1ps

//////////////////////////////////////////////////////////////////////////////////
// System-level Testbench for SERVO-ECC SoC
// Tests complete system functionality including:
// - SERV CPU boot and execution
// - UART communication
// - ECC crypto operations
// - GPIO outputs
//////////////////////////////////////////////////////////////////////////////////

module servant_top_tb;

    // Clock and reset
    reg clk;
    reg rst_n;
    
    // UART signals
    reg uart_rx;
    wire uart_tx;
    
    // GPIO and debug
    wire [7:0] gpio_out;
    wire [3:0] led;
    
    // Test control
    integer cycle_count;
    integer uart_byte_count;
    reg [7:0] uart_rx_data;
    
    //========================================================================
    // DUT - Device Under Test
    //========================================================================
    servant_top dut (
        .clk(clk),
        .rst_n(rst_n),
        .uart_rx(uart_rx),
        .uart_tx(uart_tx),
        .gpio_out(gpio_out),
        .led(led)
    );
    
    //========================================================================
    // Clock Generation - 50MHz (20ns period) - Updated for actual board
    //========================================================================
    initial begin
        clk = 0;
        forever #10.0 clk = ~clk; // 50MHz clock
    end
    
    //========================================================================
    // Reset Generation
    //========================================================================
    initial begin
        rst_n = 0;
        uart_rx = 1; // UART idle high
        cycle_count = 0;
        uart_byte_count = 0;
        
        // Hold reset for 100ns
        #100;
        rst_n = 1;
        
        $display("=== SERVO-ECC SoC Test Started ===");
        $display("System reset released at time %0t", $time);
    end
    
    //========================================================================
    // Cycle Counter
    //========================================================================
    always @(posedge clk) begin
        if (rst_n) begin
            cycle_count <= cycle_count + 1;
        end
    end
    
    //========================================================================
    // UART TX Monitor
    //========================================================================
    reg uart_tx_prev;
    reg [3:0] uart_bit_count;
    reg [7:0] uart_received_byte;
    reg uart_receiving;
    integer uart_bit_timer;
    
    // UART parameters for 115200 baud @ 50MHz
    localparam UART_BIT_TIME = 434; // Clock cycles per UART bit
    
    initial begin
        uart_tx_prev = 1;
        uart_bit_count = 0;
        uart_received_byte = 0;
        uart_receiving = 0;
        uart_bit_timer = 0;
    end
    
    always @(posedge clk) begin
        if (!rst_n) begin
            uart_tx_prev <= 1;
            uart_bit_count <= 0;
            uart_receiving <= 0;
            uart_bit_timer <= 0;
        end else begin
            uart_tx_prev <= uart_tx;
            
            if (uart_receiving) begin
                if (uart_bit_timer == UART_BIT_TIME - 1) begin
                    uart_bit_timer <= 0;
                    
                    if (uart_bit_count == 0) begin
                        // Start bit - should be 0
                        if (uart_tx == 0) begin
                            uart_bit_count <= 1;
                            $display("UART: Start bit detected at time %0t", $time);
                        end else begin
                            uart_receiving <= 0;
                            $display("UART: Invalid start bit at time %0t", $time);
                        end
                    end else if (uart_bit_count <= 8) begin
                        // Data bits
                        uart_received_byte[uart_bit_count-1] <= uart_tx;
                        uart_bit_count <= uart_bit_count + 1;
                    end else begin
                        // Stop bit
                        if (uart_tx == 1) begin
                            $display("UART RX: 0x%02X ('%c') at time %0t", 
                                   uart_received_byte,
                                   (uart_received_byte >= 32 && uart_received_byte < 127) ? 
                                   uart_received_byte : ".",
                                   $time);
                            uart_byte_count = uart_byte_count + 1;
                        end else begin
                            $display("UART: Invalid stop bit at time %0t", $time);
                        end
                        uart_receiving <= 0;
                    end
                end else begin
                    uart_bit_timer <= uart_bit_timer + 1;
                end
            end else begin
                // Look for start bit (falling edge)
                if (uart_tx_prev == 1 && uart_tx == 0) begin
                    uart_receiving <= 1;
                    uart_bit_count <= 0;
                    uart_bit_timer <= UART_BIT_TIME / 2; // Sample at middle
                    $display("UART: Transmission started at time %0t", $time);
                end
            end
        end
    end
    
    //========================================================================
    // GPIO Monitor
    //========================================================================
    reg [7:0] gpio_prev;
    
    initial gpio_prev = 0;
    
    always @(posedge clk) begin
        if (rst_n && gpio_out != gpio_prev) begin
            $display("GPIO: Changed from 0x%02X to 0x%02X at time %0t", 
                   gpio_prev, gpio_out, $time);
            gpio_prev <= gpio_out;
            
            // Check ECC done signal
            if (gpio_out[0] && !gpio_prev[0]) begin
                $display("*** ECC COMPUTATION COMPLETED ***");
            end
        end
    end
    
    //========================================================================
    // LED Monitor
    //========================================================================
    reg [3:0] led_prev;
    
    initial led_prev = 0;
    
    always @(posedge clk) begin
        if (rst_n && led != led_prev) begin
            $display("LED: Changed from 0x%X to 0x%X at time %0t", 
                   led_prev, led, $time);
            led_prev <= led;
        end
    end
    
    //========================================================================
    // Test Timeout and Completion
    //========================================================================
    initial begin
        // Wait for some activity or timeout
        wait (uart_byte_count >= 4 || cycle_count >= 1000000);
        
        #1000; // Additional settling time
        
        $display("=== Test Results ===");
        $display("Total cycles: %0d", cycle_count);
        $display("UART bytes received: %0d", uart_byte_count);
        $display("Final GPIO state: 0x%02X", gpio_out);
        $display("Final LED state: 0x%X", led);
        
        if (uart_byte_count >= 1) begin
            $display("SUCCESS: System is communicating via UART");
        end else begin
            $display("WARNING: No UART communication detected");
        end
        
        if (gpio_out[0]) begin
            $display("SUCCESS: ECC computation completed");
        end else begin
            $display("INFO: ECC computation may still be running");
        end
        
        $display("=== SERVO-ECC SoC Test Completed ===");
        $finish;
    end
    
    //========================================================================
    // Waveform Dump
    //========================================================================
    initial begin
        $dumpfile("servant_top_tb.vcd");
        $dumpvars(0, servant_top_tb);
        
        // Monitor key internal signals
        $display("Monitoring key signals:");
        $display("  CPU instruction bus: dut.cpu_ibus_adr, dut.cpu_ibus_cyc");
        $display("  CPU data bus: dut.cpu_dbus_adr, dut.cpu_dbus_cyc");  
        $display("  ECC signals: dut.ecc_enable, dut.ecc_done");
        $display("  UART: uart_tx, uart_rx");
        $display("  GPIO: gpio_out");
    end

endmodule