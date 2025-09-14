`default_nettype none

//////////////////////////////////////////////////////////////////////////////////
// ECC Wishbone Wrapper
// Wraps the ECC module with Wishbone-like interface for SoC integration
// Register Map:
//   0x0000-0x001F: Control/Status registers
//   0x0020-0x003F: Input data (163-bit din, split across multiple 32-bit words)
//   0x0040-0x005F: Output X coordinate (163-bit dx)
//   0x0060-0x007F: Output Y coordinate (163-bit dy)
//////////////////////////////////////////////////////////////////////////////////

module ecc_wishbone_wrapper(
    input wire clk,
    input wire rst,
    
    // Wishbone-like interface from address decoder
    input wire  [15:0] addr,        // 16-bit address space
    input wire  [31:0] wdata,       // Write data
    output reg  [31:0] rdata,       // Read data
    input wire  [3:0]  wstrb,       // Write strobe
    input wire         we,          // Write enable
    input wire         sel,         // Module select
    output reg         ack,         // Acknowledge
    
    // ECC status outputs
    output wire        ecc_done,    // ECC operation completed
    output wire        ecc_busy     // ECC operation in progress
);

    //=======================================================================
    // Register Map Definitions
    //=======================================================================
    
    localparam REG_CONTROL    = 16'h0000;  // Control register
    localparam REG_STATUS     = 16'h0004;  // Status register
    localparam REG_INPUT_BASE = 16'h0020;  // Input data base (0x20-0x3F)
    localparam REG_OUTPUT_X   = 16'h0040;  // Output X base (0x40-0x5F)  
    localparam REG_OUTPUT_Y   = 16'h0060;  // Output Y base (0x60-0x7F)
    
    //=======================================================================
    // Internal Registers
    //=======================================================================
    
    // Control/Status registers
    reg ecc_enable;
    reg ecc_start;
    reg ecc_done_reg;
    reg ecc_busy_reg;
    
    // ECC data registers (163-bit values stored as 32-bit words)
    reg [31:0] input_regs [0:5];    // 6 words * 32 bits = 192 bits (enough for 163)
    reg [31:0] output_x_regs [0:5]; // Output X coordinate
    reg [31:0] output_y_regs [0:5]; // Output Y coordinate
    
    // ECC interface signals
    wire [162:0] ecc_din;
    wire [162:0] ecc_dx, ecc_dy;
    wire ecc_done_internal;
    
    //=======================================================================
    // Pack/Unpack 163-bit values to/from 32-bit register arrays
    //=======================================================================
    
    // Pack input registers into 163-bit value
    assign ecc_din = {
        input_regs[5][2:0],   // bits [162:160] (3 bits from word 5)
        input_regs[4],        // bits [159:128] (32 bits from word 4)
        input_regs[3],        // bits [127:96]  (32 bits from word 3)
        input_regs[2],        // bits [95:64]   (32 bits from word 2)
        input_regs[1],        // bits [63:32]   (32 bits from word 1)
        input_regs[0]         // bits [31:0]    (32 bits from word 0)
    };
    
    // Unpack 163-bit outputs to register arrays
    always @(posedge clk) begin
        if (ecc_done_internal) begin
            output_x_regs[0] <= ecc_dx[31:0];
            output_x_regs[1] <= ecc_dx[63:32];
            output_x_regs[2] <= ecc_dx[95:64];
            output_x_regs[3] <= ecc_dx[127:96];
            output_x_regs[4] <= ecc_dx[159:128];
            output_x_regs[5] <= {29'b0, ecc_dx[162:160]};
            
            output_y_regs[0] <= ecc_dy[31:0];
            output_y_regs[1] <= ecc_dy[63:32];
            output_y_regs[2] <= ecc_dy[95:64];
            output_y_regs[3] <= ecc_dy[127:96];
            output_y_regs[4] <= ecc_dy[159:128];
            output_y_regs[5] <= {29'b0, ecc_dy[162:160]};
        end
    end
    
    //=======================================================================
    // ECC Core Instance
    //=======================================================================
    
    ecc_top ecc_inst (
        .clk        (clk),
        .rst        (rst),
        .enable     (ecc_start),
        .din        (ecc_din),
        .dx         (ecc_dx),
        .dy         (ecc_dy),
        .reg_done   (ecc_done_internal)
    );
    
    //=======================================================================
    // Control Logic
    //=======================================================================
    
    always @(posedge clk) begin
        if (rst) begin
            ecc_enable <= 1'b0;
            ecc_start <= 1'b0;
            ecc_done_reg <= 1'b0;
            ecc_busy_reg <= 1'b0;
        end else begin
            // Auto-clear start bit
            if (ecc_start) begin
                ecc_start <= 1'b0;
                ecc_busy_reg <= 1'b1;
                ecc_done_reg <= 1'b0;
            end
            
            // Update status when ECC completes
            if (ecc_done_internal) begin
                ecc_done_reg <= 1'b1;
                ecc_busy_reg <= 1'b0;
            end
            
            // Clear done flag on status read
            if (sel && !we && addr == REG_STATUS && ack) begin
                ecc_done_reg <= 1'b0;
            end
        end
    end
    
    //=======================================================================
    // Status outputs
    //=======================================================================
    
    assign ecc_done = ecc_done_reg;
    assign ecc_busy = ecc_busy_reg;
    
    //=======================================================================
    // Wishbone Interface
    //=======================================================================
    
    integer i;
    
    always @(posedge clk) begin
        if (rst) begin
            rdata <= 32'h00000000;
            ack <= 1'b0;
            
            // Clear input registers
            for (i = 0; i < 6; i = i + 1) begin
                input_regs[i] <= 32'h00000000;
                output_x_regs[i] <= 32'h00000000;
                output_y_regs[i] <= 32'h00000000;
            end
            
        end else begin
            if (sel && !ack) begin
                if (we) begin
                    // Write operation
                    case (addr[15:4])
                        12'h000: begin  // Control/Status registers
                            case (addr[3:0])
                                4'h0: begin // REG_CONTROL
                                    if (wstrb[0]) begin
                                        ecc_enable <= wdata[0];
                                        ecc_start <= wdata[1] && ecc_enable && !ecc_busy_reg;
                                    end
                                end
                                // Status register is read-only
                            endcase
                        end
                        
                        12'h002: begin  // Input data registers (0x20-0x3F)
                            if (addr[5:2] < 6) begin
                                if (wstrb[0]) input_regs[addr[5:2]][7:0]   <= wdata[7:0];
                                if (wstrb[1]) input_regs[addr[5:2]][15:8]  <= wdata[15:8];
                                if (wstrb[2]) input_regs[addr[5:2]][23:16] <= wdata[23:16];
                                if (wstrb[3]) input_regs[addr[5:2]][31:24] <= wdata[31:24];
                            end
                        end
                        
                        // Output registers are read-only
                    endcase
                    rdata <= wdata;
                    
                end else begin
                    // Read operation
                    case (addr[15:4])
                        12'h000: begin  // Control/Status registers
                            case (addr[3:0])
                                4'h0: rdata <= {30'b0, ecc_start, ecc_enable}; // REG_CONTROL
                                4'h4: rdata <= {30'b0, ecc_busy_reg, ecc_done_reg}; // REG_STATUS
                                default: rdata <= 32'h00000000;
                            endcase
                        end
                        
                        12'h002: begin  // Input data registers
                            if (addr[5:2] < 6) begin
                                rdata <= input_regs[addr[5:2]];
                            end else begin
                                rdata <= 32'h00000000;
                            end
                        end
                        
                        12'h004: begin  // Output X registers
                            if (addr[5:2] < 6) begin
                                rdata <= output_x_regs[addr[5:2]];
                            end else begin
                                rdata <= 32'h00000000;
                            end
                        end
                        
                        12'h006: begin  // Output Y registers
                            if (addr[5:2] < 6) begin
                                rdata <= output_y_regs[addr[5:2]];
                            end else begin
                                rdata <= 32'h00000000;
                            end
                        end
                        
                        default: rdata <= 32'h00000000;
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
        if (ecc_start) begin
            $display("Time %t: ECC Started - din=0x%x", $time, ecc_din);
        end
        
        if (ecc_done_internal) begin
            $display("Time %t: ECC Done - dx=0x%x, dy=0x%x", $time, ecc_dx, ecc_dy);
        end
        
        if (sel && ack) begin
            if (we) begin
                $display("Time %t: ECC Write - addr=0x%04x, data=0x%08x", $time, addr, wdata);
            end else begin
                $display("Time %t: ECC Read - addr=0x%04x, data=0x%08x", $time, addr, rdata);
            end
        end
    end
    `endif

endmodule

`default_nettype wire