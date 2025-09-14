`default_nettype none

//////////////////////////////////////////////////////////////////////////////////
// ECC Wishbone Wrapper for SERV-ECC SoC
// Wraps the existing ecc_top module with Wishbone interface
// Register Map (32-bit addresses):
//   0x00: Control Register
//     [0]: Start ECC operation (write 1 to start)
//     [1]: Reset ECC (write 1 to reset)
//     [7:2]: Reserved
//   0x04: Status Register (Read Only)
//     [0]: ECC Done
//     [1]: ECC Busy  
//     [7:2]: Reserved
//   0x08-0x18: Input Data (din[162:0]) - 6 x 32-bit words (192 bits total)
//   0x20-0x30: Output X (dx[162:0]) - 6 x 32-bit words (192 bits total)
//   0x38-0x48: Output Y (dy[162:0]) - 6 x 32-bit words (192 bits total)
//////////////////////////////////////////////////////////////////////////////////

module ecc_wishbone_wrapper(
    input wire clk,
    input wire rst,
    
    // Wishbone interface from address decoder
    input wire  [15:0] addr,        // 16-bit address space
    input wire  [31:0] wdata,       // Write data
    output reg  [31:0] rdata,       // Read data
    input wire  [3:0]  wstrb,       // Write strobe
    input wire         we,          // Write enable
    input wire         sel,         // Module select
    output reg         ack,         // Acknowledge
    
    // Status outputs
    output wire        ecc_done,    // ECC operation completed
    output wire        ecc_busy     // ECC operation in progress
);

    //=======================================================================
    // Register Map
    //=======================================================================
    
    localparam REG_CONTROL = 16'h0000;
    localparam REG_STATUS  = 16'h0004;
    localparam REG_DIN_0   = 16'h0008;  // din[31:0]
    localparam REG_DIN_1   = 16'h000C;  // din[63:32]
    localparam REG_DIN_2   = 16'h0010;  // din[95:64]
    localparam REG_DIN_3   = 16'h0014;  // din[127:96]
    localparam REG_DIN_4   = 16'h0018;  // din[159:128]
    localparam REG_DIN_5   = 16'h001C;  // din[162:160] + padding
    localparam REG_DX_0    = 16'h0020;  // dx[31:0]
    localparam REG_DX_1    = 16'h0024;  // dx[63:32]
    localparam REG_DX_2    = 16'h0028;  // dx[95:64]
    localparam REG_DX_3    = 16'h002C;  // dx[127:96]
    localparam REG_DX_4    = 16'h0030;  // dx[159:128]
    localparam REG_DX_5    = 16'h0034;  // dx[162:160] + padding
    localparam REG_DY_0    = 16'h0038;  // dy[31:0]
    localparam REG_DY_1    = 16'h003C;  // dy[63:32]
    localparam REG_DY_2    = 16'h0040;  // dy[95:64]
    localparam REG_DY_3    = 16'h0044;  // dy[127:96]
    localparam REG_DY_4    = 16'h0048;  // dy[159:128]
    localparam REG_DY_5    = 16'h004C;  // dy[162:160] + padding
    
    //=======================================================================
    // Internal Registers
    //=======================================================================
    
    reg [7:0]   control_reg;
    reg [162:0] din_reg;
    wire [162:0] dx_wire, dy_wire;
    wire        ecc_done_wire;
    
    // ECC control signals
    reg         ecc_enable;
    reg         ecc_reset;
    reg         ecc_start_prev;
    
    // State machine for ECC control
    reg [1:0]   ecc_state;
    localparam  ECC_IDLE = 2'b00;
    localparam  ECC_START = 2'b01;
    localparam  ECC_BUSY = 2'b10;
    localparam  ECC_DONE = 2'b11;
    
    //=======================================================================
    // ECC Module Instance
    //=======================================================================
    
    ecc_top ecc_inst (
        .clk        (clk),
        .rst        (rst || ecc_reset),
        .enable     (ecc_enable),
        .din        (din_reg),
        .dx         (dx_wire),
        .dy         (dy_wire),
        .reg_done   (ecc_done_wire)
    );
    
    //=======================================================================
    // ECC Control State Machine
    //=======================================================================
    
    always @(posedge clk) begin
        if (rst) begin
            ecc_state <= ECC_IDLE;
            ecc_enable <= 1'b0;
            ecc_reset <= 1'b0;
            ecc_start_prev <= 1'b0;
        end else begin
            ecc_start_prev <= control_reg[0];
            ecc_reset <= control_reg[1];
            
            case (ecc_state)
                ECC_IDLE: begin
                    ecc_enable <= 1'b0;
                    // Detect rising edge of start bit
                    if (control_reg[0] && !ecc_start_prev) begin
                        ecc_state <= ECC_START;
                    end
                end
                
                ECC_START: begin
                    ecc_enable <= 1'b1;
                    ecc_state <= ECC_BUSY;
                end
                
                ECC_BUSY: begin
                    ecc_enable <= 1'b1;
                    if (ecc_done_wire) begin
                        ecc_state <= ECC_DONE;
                    end
                end
                
                ECC_DONE: begin
                    ecc_enable <= 1'b0;
                    // Stay in done state until reset or new start
                    if (control_reg[1] || (control_reg[0] && !ecc_start_prev)) begin
                        ecc_state <= ECC_IDLE;
                    end
                end
            endcase
        end
    end
    
    // Status outputs
    assign ecc_done = (ecc_state == ECC_DONE);
    assign ecc_busy = (ecc_state == ECC_BUSY);
    
    //=======================================================================
    // Wishbone Interface
    //=======================================================================
    
    always @(posedge clk) begin
        if (rst) begin
            rdata <= 32'h00000000;
            ack <= 1'b0;
            control_reg <= 8'h00;
            din_reg <= 163'h0;
        end else begin
            if (sel && !ack) begin
                if (we) begin
                    // Write operation
                    case (addr)
                        REG_CONTROL: begin
                            if (wstrb[0]) control_reg <= wdata[7:0];
                        end
                        REG_DIN_0: din_reg[31:0]     <= wdata;
                        REG_DIN_1: din_reg[63:32]    <= wdata;
                        REG_DIN_2: din_reg[95:64]    <= wdata;
                        REG_DIN_3: din_reg[127:96]   <= wdata;
                        REG_DIN_4: din_reg[159:128]  <= wdata;
                        REG_DIN_5: din_reg[162:160]  <= wdata[2:0];
                    endcase
                    rdata <= wdata;
                end else begin
                    // Read operation
                    case (addr)
                        REG_CONTROL: rdata <= {24'h000000, control_reg};
                        REG_STATUS:  rdata <= {24'h000000, 6'b000000, ecc_busy, ecc_done};
                        REG_DIN_0:   rdata <= din_reg[31:0];
                        REG_DIN_1:   rdata <= din_reg[63:32];
                        REG_DIN_2:   rdata <= din_reg[95:64];
                        REG_DIN_3:   rdata <= din_reg[127:96];
                        REG_DIN_4:   rdata <= din_reg[159:128];
                        REG_DIN_5:   rdata <= {29'h0, din_reg[162:160]};
                        REG_DX_0:    rdata <= dx_wire[31:0];
                        REG_DX_1:    rdata <= dx_wire[63:32];
                        REG_DX_2:    rdata <= dx_wire[95:64];
                        REG_DX_3:    rdata <= dx_wire[127:96];
                        REG_DX_4:    rdata <= dx_wire[159:128];
                        REG_DX_5:    rdata <= {29'h0, dx_wire[162:160]};
                        REG_DY_0:    rdata <= dy_wire[31:0];
                        REG_DY_1:    rdata <= dy_wire[63:32];
                        REG_DY_2:    rdata <= dy_wire[95:64];
                        REG_DY_3:    rdata <= dy_wire[127:96];
                        REG_DY_4:    rdata <= dy_wire[159:128];
                        REG_DY_5:    rdata <= {29'h0, dy_wire[162:160]};
                        default:     rdata <= 32'h00000000;
                    endcase
                end
                ack <= 1'b1;
            end else if (!sel) begin
                ack <= 1'b0;
            end
        end
    end
    
    //=======================================================================
    // Debug Support
    //=======================================================================
    
    `ifdef DEBUG_ECC_WRAPPER
    always @(posedge clk) begin
        if (sel && ack && we && addr == REG_CONTROL) begin
            $display("Time %t: ECC Control Write - start=%b, reset=%b", 
                     $time, wdata[0], wdata[1]);
        end
        
        if (ecc_state == ECC_START) begin
            $display("Time %t: ECC Operation Started - din=0x%041x", $time, din_reg);
        end
        
        if (ecc_done_wire) begin
            $display("Time %t: ECC Operation Done - dx=0x%041x, dy=0x%041x", 
                     $time, dx_wire, dy_wire);
        end
    end
    `endif

endmodule

`default_nettype wire
