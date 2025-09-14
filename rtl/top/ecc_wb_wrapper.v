`default_nettype none

//////////////////////////////////////////////////////////////////////////////////
// ECC Wishbone Wrapper
// Provides Wishbone interface to ECC crypto processor
// Register Map:
//   0x00-0x14: Input data (din) - 163 bits stored in 6 x 32-bit registers
//   0x18: Control register (bit 0: enable, bit 1: start)  
//   0x1C: Status register (bit 0: done, bit 1: busy)
//   0x20-0x34: Output X (dx) - 163 bits in 6 x 32-bit registers
//   0x38-0x4C: Output Y (dy) - 163 bits in 6 x 32-bit registers
//////////////////////////////////////////////////////////////////////////////////

module ecc_wb_wrapper (
    input wire clk,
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
    
    // ECC Core Interface
    output reg        ecc_enable,
    output reg [162:0] ecc_din,
    input wire [162:0] ecc_dx,
    input wire [162:0] ecc_dy,
    input wire        ecc_done
);

    // Internal registers
    reg [31:0] din_regs [0:5];    // Input data registers (6 x 32-bit = 192 bits, use 163)
    reg [31:0] control_reg;       // Control register
    reg [31:0] status_reg;        // Status register  
    reg [31:0] dx_regs [0:5];     // Output X registers
    reg [31:0] dy_regs [0:5];     // Output Y registers
    
    // Control signals
    wire start_pulse = control_reg[1] && !control_reg[1]; // Rising edge detect
    reg  prev_start_bit;
    wire ecc_start;
    
    // Status signals
    reg ecc_busy;
    reg prev_ecc_done;
    
    // Wishbone access decode
    wire wb_access = wb_stb && wb_cyc;
    wire [5:0] word_addr = wb_adr[7:2]; // Word-aligned address
    
    //========================================================================
    // Control Logic
    //========================================================================
    
    // Start pulse generation (detect rising edge of start bit)
    always @(posedge clk) begin
        if (rst) begin
            prev_start_bit <= 1'b0;
        end else begin
            prev_start_bit <= control_reg[1];
        end
    end
    
    assign ecc_start = control_reg[1] && !prev_start_bit;
    
    // ECC enable and busy logic
    always @(posedge clk) begin
        if (rst) begin
            ecc_enable <= 1'b0;
            ecc_busy <= 1'b0;
            prev_ecc_done <= 1'b0;
        end else begin
            prev_ecc_done <= ecc_done;
            
            // Start ECC operation
            if (ecc_start && !ecc_busy) begin
                ecc_enable <= 1'b1;
                ecc_busy <= 1'b1;
            end
            // Stop ECC when done
            else if (ecc_done && !prev_ecc_done) begin
                ecc_enable <= 1'b0;
                ecc_busy <= 1'b0;
            end
        end
    end
    
    //========================================================================
    // Data Assembly/Disassembly
    //========================================================================
    
    // Assemble 163-bit input from 32-bit registers
    always @(*) begin
        ecc_din = {din_regs[5][2:0], din_regs[4], din_regs[3], din_regs[2], din_regs[1], din_regs[0]};
    end
    
    // Capture output when ECC completes
    always @(posedge clk) begin
        if (rst) begin
            for (integer i = 0; i < 6; i = i + 1) begin
                dx_regs[i] <= 32'h0;
                dy_regs[i] <= 32'h0;
            end
        end else begin
            // Capture results when done pulse occurs
            if (ecc_done && !prev_ecc_done) begin
                // Disassemble 163-bit outputs into 32-bit registers
                dx_regs[0] <= ecc_dx[31:0];
                dx_regs[1] <= ecc_dx[63:32];
                dx_regs[2] <= ecc_dx[95:64];
                dx_regs[3] <= ecc_dx[127:96];
                dx_regs[4] <= ecc_dx[159:128];
                dx_regs[5] <= {29'h0, ecc_dx[162:160]};
                
                dy_regs[0] <= ecc_dy[31:0];
                dy_regs[1] <= ecc_dy[63:32];
                dy_regs[2] <= ecc_dy[95:64];
                dy_regs[3] <= ecc_dy[127:96];
                dy_regs[4] <= ecc_dy[159:128];
                dy_regs[5] <= {29'h0, ecc_dy[162:160]};
            end
        end
    end
    
    //========================================================================
    // Wishbone Read Logic
    //========================================================================
    
    always @(*) begin
        wb_dat_o = 32'h0;
        
        if (wb_access && !wb_we) begin
            case (word_addr)
                // Input data registers (0x00-0x14)
                0, 1, 2, 3, 4, 5: wb_dat_o = din_regs[word_addr];
                
                // Control register (0x18)  
                6: wb_dat_o = control_reg;
                
                // Status register (0x1C)
                7: wb_dat_o = {30'h0, ecc_busy, ecc_done};
                
                // Output X registers (0x20-0x34)
                8, 9, 10, 11, 12, 13: wb_dat_o = dx_regs[word_addr - 8];
                
                // Output Y registers (0x38-0x4C)  
                14, 15, 16, 17, 18, 19: wb_dat_o = dy_regs[word_addr - 14];
                
                default: wb_dat_o = 32'h0;
            endcase
        end
    end
    
    //========================================================================
    // Wishbone Write Logic  
    //========================================================================
    
    always @(posedge clk) begin
        if (rst) begin
            // Initialize registers
            for (integer i = 0; i < 6; i = i + 1) begin
                din_regs[i] <= 32'h0;
            end
            control_reg <= 32'h0;
            status_reg <= 32'h0;
        end else begin
            // Auto-clear start bit after one cycle
            if (control_reg[1]) begin
                control_reg[1] <= 1'b0;
            end
            
            if (wb_access && wb_we) begin
                case (word_addr)
                    // Input data registers (0x00-0x14)
                    0, 1, 2, 3, 4, 5: din_regs[word_addr] <= wb_dat_i;
                    
                    // Control register (0x18)
                    6: control_reg <= wb_dat_i;
                    
                    // Status register is read-only, writes ignored
                    7: ; // Read-only
                    
                    // Output registers are read-only
                    default: ; // Ignore writes to other addresses
                endcase
            end
        end
    end
    
    // Immediate acknowledge
    assign wb_ack = wb_access;
    
    // Debug output
    always @(posedge clk) begin
        if (!rst && ecc_start) begin
            $display("ECC START: din=0x%041X", ecc_din);
        end
        
        if (!rst && ecc_done && !prev_ecc_done) begin
            $display("ECC DONE: dx=0x%041X dy=0x%041X", ecc_dx, ecc_dy);
        end
    end

endmodule

`default_nettype wire