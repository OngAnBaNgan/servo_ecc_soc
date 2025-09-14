`default_nettype none

//////////////////////////////////////////////////////////////////////////////////
// Simple UART Controller - 115200 baud @ 32MHz
// Wishbone interface for CPU communication
// Register Map:
//   0x00: TX Data Register (write)
//   0x00: RX Data Register (read)  
//   0x04: Status Register (bit 0: TX ready, bit 1: RX ready)
//////////////////////////////////////////////////////////////////////////////////

module simple_uart (
    input wire clk,         // 32MHz system clock
    input wire rst,
    
    // Wishbone Interface
    input wire [7:0]  wb_adr,
    input wire [31:0] wb_dat_i,
    output reg [31:0] wb_dat_o,
    input wire [3:0]  wb_sel,
    input wire        wb_we,
    input wire        wb_stb,
    input wire        wb_cyc,
    output wire       wb_ack,
    
    // UART pins
    input wire  uart_rx,
    output wire uart_tx
);

    // Baud rate generation - 115200 baud @ 50MHz  
    // Divider = 50M / 115200 = 434.03 ≈ 434
    localparam BAUD_DIV = 434;
    localparam BAUD_BITS = $clog2(BAUD_DIV);
    
    reg [BAUD_BITS-1:0] baud_counter;
    reg baud_tick;
    
    // Baud rate generator
    always @(posedge clk) begin
        if (rst) begin
            baud_counter <= 0;
            baud_tick <= 1'b0;
        end else begin
            if (baud_counter == BAUD_DIV - 1) begin
                baud_counter <= 0;
                baud_tick <= 1'b1;
            end else begin
                baud_counter <= baud_counter + 1;
                baud_tick <= 1'b0;
            end
        end
    end
    
    //========================================================================
    // TX Logic
    //========================================================================
    reg [7:0] tx_data;
    reg [3:0] tx_state;  // 0=idle, 1=start, 2-9=data bits, 10=stop
    reg tx_ready;
    reg tx_reg;
    reg tx_start;
    
    always @(posedge clk) begin
        if (rst) begin
            tx_state <= 0;
            tx_ready <= 1'b1;
            tx_reg <= 1'b1;  // Idle high
            tx_start <= 1'b0;
        end else begin
            tx_start <= 1'b0;  // Pulse
            
            if (baud_tick) begin
                case (tx_state)
                    0: begin // Idle
                        tx_reg <= 1'b1;
                        if (tx_start) begin
                            tx_state <= 1;
                            tx_ready <= 1'b0;
                        end
                    end
                    
                    1: begin // Start bit
                        tx_reg <= 1'b0;
                        tx_state <= 2;
                    end
                    
                    2, 3, 4, 5, 6, 7, 8, 9: begin // Data bits
                        tx_reg <= tx_data[tx_state - 2];
                        tx_state <= tx_state + 1;
                    end
                    
                    10: begin // Stop bit
                        tx_reg <= 1'b1;
                        tx_state <= 0;
                        tx_ready <= 1'b1;
                    end
                    
                    default: tx_state <= 0;
                endcase
            end
        end
    end
    
    assign uart_tx = tx_reg;
    
    //========================================================================  
    // RX Logic (Simplified - just store last received byte)
    //========================================================================
    reg [7:0] rx_data;
    reg [3:0] rx_state;
    reg [BAUD_BITS-1:0] rx_counter;
    reg rx_ready;
    reg rx_sync1, rx_sync2; // Synchronizer
    
    // RX synchronizer
    always @(posedge clk) begin
        if (rst) begin
            rx_sync1 <= 1'b1;
            rx_sync2 <= 1'b1;
        end else begin
            rx_sync1 <= uart_rx;
            rx_sync2 <= rx_sync1;
        end
    end
    
    // Simple RX state machine (simplified implementation)
    always @(posedge clk) begin
        if (rst) begin
            rx_state <= 0;
            rx_counter <= 0;
            rx_data <= 8'h0;
            rx_ready <= 1'b0;
        end else begin
            if (baud_tick) begin
                case (rx_state)
                    0: begin // Idle, wait for start bit
                        if (~rx_sync2) begin // Start bit detected
                            rx_state <= 1;
                            rx_counter <= BAUD_DIV / 2; // Sample at middle
                        end
                    end
                    
                    1, 2, 3, 4, 5, 6, 7, 8: begin // Data bits
                        rx_data[rx_state - 1] <= rx_sync2;
                        rx_state <= rx_state + 1;
                    end
                    
                    9: begin // Stop bit
                        if (rx_sync2) begin // Valid stop bit
                            rx_ready <= 1'b1;
                        end
                        rx_state <= 0;
                    end
                    
                    default: rx_state <= 0;
                endcase
            end
        end
    end
    
    //========================================================================
    // Wishbone Interface
    //========================================================================
    wire wb_access = wb_stb && wb_cyc;
    
    // Read operations
    always @(*) begin
        wb_dat_o = 32'h0;
        
        if (wb_access && !wb_we) begin
            case (wb_adr[7:2]) // Word address
                0: wb_dat_o = {24'h0, rx_data};        // RX data register
                1: wb_dat_o = {30'h0, rx_ready, tx_ready}; // Status register
                default: wb_dat_o = 32'h0;
            endcase
        end
    end
    
    // Write operations
    always @(posedge clk) begin
        if (rst) begin
            // Reset handled in individual modules
        end else begin
            if (wb_access && wb_we) begin
                case (wb_adr[7:2]) // Word address
                    0: begin // TX data register
                        if (tx_ready) begin
                            tx_data <= wb_dat_i[7:0];
                            tx_start <= 1'b1;
                        end
                    end
                    
                    1: begin // Status register (clear RX ready on write)
                        if (wb_dat_i[1]) begin
                            rx_ready <= 1'b0;
                        end
                    end
                    
                    default: ; // Ignore other addresses
                endcase
            end
        end
    end
    
    // Immediate acknowledge
    assign wb_ack = wb_access;
    
    // Debug output
    always @(posedge clk) begin
        if (!rst && tx_start) begin
            $display("UART TX: 0x%02X ('%c')", tx_data, 
                     (tx_data >= 32 && tx_data < 127) ? tx_data : ".");
        end
        
        if (!rst && rx_ready && baud_tick && rx_state == 9) begin
            $display("UART RX: 0x%02X ('%c')", rx_data,
                     (rx_data >= 32 && rx_data < 127) ? rx_data : ".");
        end
    end

endmodule

`default_nettype wire