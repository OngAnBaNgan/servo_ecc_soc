`default_nettype none

//////////////////////////////////////////////////////////////////////////////////
// Instruction Memory - 1KB RAM with Wishbone Interface  
// Supports both instruction fetch and data access
// Loadable with firmware.hex at synthesis time
//////////////////////////////////////////////////////////////////////////////////

module instruction_memory (
    input wire clk,
    input wire rst,
    
    // Wishbone Interface
    input wire        wb_sel,    // Select signal
    input wire [11:0] wb_adr,    // Address (1KB = 12 bits)
    input wire [31:0] wb_dat_i,  // Write data
    input wire        wb_we,     // Write enable
    input wire        wb_stb,    // Strobe
    input wire        wb_cyc,    // Cycle
    output reg [31:0] wb_dat_o,  // Read data
    output wire       wb_ack     // Acknowledge
);

    // Memory array - 1KB = 256 x 32-bit words
    reg [31:0] memory [0:255];
    
    // Word address (drop 2 LSBs for word alignment)
    wire [7:0] word_addr = wb_adr[11:2];
    
    // Byte select for sub-word writes (not fully implemented yet)
    wire [3:0] byte_sel = 4'hF; // Full word writes for now
    
    // Initialize memory with firmware
    initial begin
        // Try to load firmware.hex if it exists
        if ($test$plusargs("firmware")) begin
            $readmemh("firmware/firmware.hex", memory);
            $display("INFO: Loaded firmware.hex into instruction memory");
        end else begin
            // Default boot program - simple infinite loop
            memory[0] = 32'h00000013; // nop (addi x0, x0, 0)
            memory[1] = 32'hFF9FF06F; // jal x0, -8 (jump back to address 0)
            
            // Initialize rest to NOPs
            for (integer i = 2; i < 256; i = i + 1) begin
                memory[i] = 32'h00000013; // nop
            end
            
            $display("INFO: Loaded default boot program into instruction memory");
        end
    end
    
    // Memory access logic
    always @(posedge clk) begin
        if (rst) begin
            wb_dat_o <= 32'h0;
        end else begin
            // Read operation (always enabled for instruction fetch)
            wb_dat_o <= memory[word_addr];
            
            // Write operation
            if (wb_sel && wb_stb && wb_cyc && wb_we) begin
                // Simple word-aligned write
                memory[word_addr] <= wb_dat_i;
                
                // Debug: show memory writes
                $display("MEM WRITE: addr=0x%08X data=0x%08X", {word_addr, 2'b00}, wb_dat_i);
            end
        end
    end
    
    // Immediate acknowledge (single cycle access)
    assign wb_ack = wb_sel && wb_stb && wb_cyc;
    
    // Debug: show memory reads for verification
    always @(posedge clk) begin
        if (!rst && wb_sel && wb_stb && wb_cyc && !wb_we) begin
            $display("MEM READ: addr=0x%08X data=0x%08X", {word_addr, 2'b00}, memory[word_addr]);
        end
    end

endmodule

`default_nettype wire