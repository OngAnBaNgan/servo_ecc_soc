`default_nettype none

//////////////////////////////////////////////////////////////////////////////////
// Address Decoder for SERV-ECC SoC
// Decodes Wishbone-like bus from SERV CPU to 3 peripherals:
// - 0x000000: Instruction RAM (1KB)
// - 0x100000: UART Controller  
// - 0x200000: ECC Crypto Processor
//////////////////////////////////////////////////////////////////////////////////

module address_decoder (
    input wire clk,
    input wire rst,
    
    // CPU Data Bus Interface (from SERV)
    input wire [31:0] cpu_dbus_adr,
    input wire [31:0] cpu_dbus_dat,
    input wire [3:0]  cpu_dbus_sel,
    input wire        cpu_dbus_we,
    input wire        cpu_dbus_cyc,
    output reg [31:0] cpu_dbus_rdt,
    output wire       cpu_dbus_ack,
    
    // CPU Instruction Bus Interface (from SERV)  
    input wire [31:0] cpu_ibus_adr,
    output reg [31:0] cpu_ibus_rdt,
    input wire        cpu_ibus_cyc,
    output wire       cpu_ibus_ack,
    
    // RAM Interface (0x000000 - 0x0FFFFF)
    output wire        ram_sel,
    output wire [31:0] ram_addr,
    output wire [31:0] ram_wdata,
    output wire [3:0]  ram_wstrb,
    output wire        ram_we,
    input wire [31:0]  ram_rdata,
    input wire         ram_ack,
    
    // UART Interface (0x100000 - 0x1FFFFF)
    output wire        uart_sel,
    output wire [31:0] uart_addr,
    output wire [31:0] uart_wdata,
    output wire [3:0]  uart_wstrb,
    output wire        uart_we,
    input wire [31:0]  uart_rdata,
    input wire         uart_ack,
    
    // ECC Interface (0x200000 - 0x2FFFFF)
    output wire        ecc_sel,
    output wire [31:0] ecc_addr,
    output wire [31:0] ecc_wdata,
    output wire [3:0]  ecc_wstrb,
    output wire        ecc_we,
    input wire [31:0]  ecc_rdata,
    input wire         ecc_ack
);

    // Address decode logic
    localparam RAM_BASE  = 32'h000000;
    localparam UART_BASE = 32'h100000; 
    localparam ECC_BASE  = 32'h200000;
    
    // Data bus address decoding
    wire dbus_ram_sel  = (cpu_dbus_adr[31:20] == 12'h000) && cpu_dbus_cyc;
    wire dbus_uart_sel = (cpu_dbus_adr[31:20] == 12'h100) && cpu_dbus_cyc;
    wire dbus_ecc_sel  = (cpu_dbus_adr[31:20] == 12'h200) && cpu_dbus_cyc;
    
    // Instruction bus address decoding (only goes to RAM)
    wire ibus_ram_sel = cpu_ibus_cyc;  // Instruction always from RAM
    
    // Combine instruction and data bus accesses to RAM
    assign ram_sel = dbus_ram_sel || ibus_ram_sel;
    assign uart_sel = dbus_uart_sel;
    assign ecc_sel = dbus_ecc_sel;
    
    // Address routing
    assign ram_addr = ibus_ram_sel ? cpu_ibus_adr : cpu_dbus_adr;
    assign uart_addr = cpu_dbus_adr;
    assign ecc_addr = cpu_dbus_adr;
    
    // Data routing (only data bus writes)
    assign ram_wdata = cpu_dbus_dat;
    assign uart_wdata = cpu_dbus_dat;
    assign ecc_wdata = cpu_dbus_dat;
    
    // Write enable routing  
    assign ram_we = dbus_ram_sel && cpu_dbus_we;
    assign uart_we = dbus_uart_sel && cpu_dbus_we;
    assign ecc_we = dbus_ecc_sel && cpu_dbus_we;
    
    // Byte select routing
    assign ram_wstrb = cpu_dbus_sel;
    assign uart_wstrb = cpu_dbus_sel;
    assign ecc_wstrb = cpu_dbus_sel;
    
    // Data bus read data multiplexing
    always @(*) begin
        case (1'b1)
            dbus_ram_sel:  cpu_dbus_rdt = ram_rdata;
            dbus_uart_sel: cpu_dbus_rdt = uart_rdata;
            dbus_ecc_sel:  cpu_dbus_rdt = ecc_rdata;
            default:       cpu_dbus_rdt = 32'h0;
        endcase
    end
    
    // Instruction bus read data (always from RAM)
    always @(*) begin
        cpu_ibus_rdt = ram_rdata;
    end
    
    // Acknowledge generation
    assign cpu_dbus_ack = (dbus_ram_sel && ram_ack) || 
                          (dbus_uart_sel && uart_ack) ||
                          (dbus_ecc_sel && ecc_ack);
                          
    assign cpu_ibus_ack = ram_ack; // Instruction always from RAM

endmodule

`default_nettype wire