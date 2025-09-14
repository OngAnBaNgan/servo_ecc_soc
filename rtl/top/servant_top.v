`default_nettype none

//////////////////////////////////////////////////////////////////////////////////  
// SERVO-ECC SoC Top Level
// Integrates SERV RISC-V CPU with ECC Crypto Processor
// Target: EP4CE6E22C8N (Cyclone IV E) @ 32MHz
//////////////////////////////////////////////////////////////////////////////////

module servant_top (
    // Clock and Reset
    input wire clk,          // 32MHz system clock
    input wire rst_n,        // Active low reset
    
    // UART Interface
    input wire  uart_rx,
    output wire uart_tx,
    
    // GPIO Output
    output wire [7:0] gpio_out,
    
    // Debug LEDs  
    output wire [3:0] led
);

    // Internal reset (active high)
    wire rst = ~rst_n;
    
    // SERV CPU Bus Interfaces
    wire [31:0] cpu_ibus_adr;
    wire        cpu_ibus_cyc;
    wire [31:0] cpu_ibus_rdt;
    wire        cpu_ibus_ack;
    
    wire [31:0] cpu_dbus_adr;
    wire [31:0] cpu_dbus_dat;
    wire [3:0]  cpu_dbus_sel;
    wire        cpu_dbus_we;
    wire        cpu_dbus_cyc;
    wire [31:0] cpu_dbus_rdt;
    wire        cpu_dbus_ack;
    
    // RAM Interface
    wire        ram_sel;
    wire [31:0] ram_addr;
    wire [31:0] ram_wdata;
    wire [3:0]  ram_wstrb;
    wire        ram_we;
    wire [31:0] ram_rdata;
    wire        ram_ack;
    
    // UART Interface
    wire        uart_sel;
    wire [31:0] uart_addr;
    wire [31:0] uart_wdata;
    wire [3:0]  uart_wstrb;
    wire        uart_we;
    wire [31:0] uart_rdata;
    wire        uart_ack;
    
    // ECC Interface
    wire        ecc_sel;
    wire [31:0] ecc_addr;
    wire [31:0] ecc_wdata;
    wire [3:0]  ecc_wstrb;
    wire        ecc_we;
    wire [31:0] ecc_rdata;
    wire        ecc_ack;
    
    // ECC Direct Interface
    wire        ecc_enable;
    wire [162:0] ecc_din;
    wire [162:0] ecc_dx;
    wire [162:0] ecc_dy;
    wire        ecc_done;

    //========================================================================
    // SERV RISC-V CPU Core
    //========================================================================
    serv_rf_top #(
        .RESET_PC(32'h000000),
        .PRE_REGISTER(1),
        .RESET_STRATEGY("MINI"), 
        .WITH_CSR(1),
        .RF_WIDTH(2)
    ) cpu_inst (
        .clk(clk),
        .i_rst(rst),
        .i_timer_irq(1'b0),  // No timer interrupt for now
        
        // Instruction Bus
        .o_ibus_adr(cpu_ibus_adr),
        .o_ibus_cyc(cpu_ibus_cyc),
        .i_ibus_rdt(cpu_ibus_rdt),
        .i_ibus_ack(cpu_ibus_ack),
        
        // Data Bus
        .o_dbus_adr(cpu_dbus_adr),
        .o_dbus_dat(cpu_dbus_dat),
        .o_dbus_sel(cpu_dbus_sel),
        .o_dbus_we(cpu_dbus_we),
        .o_dbus_cyc(cpu_dbus_cyc),
        .i_dbus_rdt(cpu_dbus_rdt),
        .i_dbus_ack(cpu_dbus_ack),
        
        // Extension Interface (unused)
        .o_ext_rs1(),
        .o_ext_rs2(),
        .o_ext_funct3(),
        .i_ext_rd(32'h0),
        .i_ext_ready(1'b0),
        
        // MDU (unused)
        .o_mdu_valid()
    );

    //========================================================================
    // Address Decoder - Routes CPU bus to peripherals
    //========================================================================
    address_decoder addr_dec_inst (
        .clk(clk),
        .rst(rst),
        
        // CPU Interfaces
        .cpu_dbus_adr(cpu_dbus_adr),
        .cpu_dbus_dat(cpu_dbus_dat),
        .cpu_dbus_sel(cpu_dbus_sel),
        .cpu_dbus_we(cpu_dbus_we),
        .cpu_dbus_cyc(cpu_dbus_cyc),
        .cpu_dbus_rdt(cpu_dbus_rdt),
        .cpu_dbus_ack(cpu_dbus_ack),
        
        .cpu_ibus_adr(cpu_ibus_adr),
        .cpu_ibus_rdt(cpu_ibus_rdt),
        .cpu_ibus_cyc(cpu_ibus_cyc),
        .cpu_ibus_ack(cpu_ibus_ack),
        
        // Peripheral Interfaces
        .ram_sel(ram_sel),
        .ram_addr(ram_addr),
        .ram_wdata(ram_wdata),
        .ram_wstrb(ram_wstrb),
        .ram_we(ram_we),
        .ram_rdata(ram_rdata),
        .ram_ack(ram_ack),
        
        .uart_sel(uart_sel),
        .uart_addr(uart_addr),
        .uart_wdata(uart_wdata),
        .uart_wstrb(uart_wstrb),
        .uart_we(uart_we),
        .uart_rdata(uart_rdata),
        .uart_ack(uart_ack),
        
        .ecc_sel(ecc_sel),
        .ecc_addr(ecc_addr),
        .ecc_wdata(ecc_wdata),
        .ecc_wstrb(ecc_wstrb),
        .ecc_we(ecc_we),
        .ecc_rdata(ecc_rdata),
        .ecc_ack(ecc_ack)
    );

    //========================================================================
    // Instruction/Data Memory - 1KB RAM
    //========================================================================
    instruction_memory ram_inst (
        .clk(clk),
        .rst(rst),
        
        // Wishbone-like Interface
        .wb_sel(ram_sel),
        .wb_adr(ram_addr[11:0]),  // 1KB = 4096 bytes = 12-bit address
        .wb_dat_i(ram_wdata),
        .wb_we(ram_we),
        .wb_stb(ram_sel),
        .wb_cyc(ram_sel),
        .wb_dat_o(ram_rdata),
        .wb_ack(ram_ack)
    );

    //========================================================================
    // UART Controller - 115200 baud @ 32MHz
    //========================================================================
    simple_uart uart_inst (
        .clk(clk),
        .rst(rst),
        
        // Wishbone Interface
        .wb_adr(uart_addr[7:0]),  // 256 bytes address space
        .wb_dat_i(uart_wdata),
        .wb_dat_o(uart_rdata),
        .wb_sel(uart_wstrb),
        .wb_we(uart_we),
        .wb_stb(uart_sel),
        .wb_cyc(uart_sel),
        .wb_ack(uart_ack),
        
        // UART pins
        .uart_rx(uart_rx),
        .uart_tx(uart_tx)
    );

    //========================================================================
    // ECC Crypto Processor - Elliptic Curve over GF(2^163)
    //========================================================================
    ecc_wb_wrapper ecc_wb_inst (
        .clk(clk),
        .rst(rst),
        
        // Wishbone Interface
        .wb_adr(ecc_addr[7:0]),
        .wb_dat_i(ecc_wdata),
        .wb_dat_o(ecc_rdata),
        .wb_sel(ecc_wstrb),
        .wb_we(ecc_we),
        .wb_stb(ecc_sel),
        .wb_cyc(ecc_sel),
        .wb_ack(ecc_ack),
        
        // ECC Core Interface
        .ecc_enable(ecc_enable),
        .ecc_din(ecc_din),
        .ecc_dx(ecc_dx),
        .ecc_dy(ecc_dy),
        .ecc_done(ecc_done)
    );
    
    // ECC Core Instance
    ecc_top ecc_core_inst (
        .clk(clk),
        .rst(rst),
        .enable(ecc_enable),
        .din(ecc_din),
        .dx(ecc_dx),
        .dy(ecc_dy),
        .reg_done(ecc_done)
    );

    //========================================================================
    // GPIO and Debug Outputs
    //========================================================================
    
    // GPIO Output - ECC done signal
    assign gpio_out[0] = ecc_done;
    assign gpio_out[1] = ecc_enable;
    assign gpio_out[7:2] = 6'b0;  // Reserved
    
    // Debug LEDs
    assign led[0] = rst;           // Reset indicator
    assign led[1] = cpu_ibus_cyc;  // Instruction fetch activity
    assign led[2] = cpu_dbus_cyc;  // Data access activity  
    assign led[3] = ecc_done;      // ECC computation done

endmodule

`default_nettype wire