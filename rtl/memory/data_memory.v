`default_nettype none

//////////////////////////////////////////////////////////////////////////////////
// Data Memory for SERV CPU
// 1KB RAM for data storage
// Read/Write access via data bus through address decoder
//////////////////////////////////////////////////////////////////////////////////

module data_memory #(
    parameter ADDR_WIDTH = 10,  // 2^10 = 1KB
    parameter DATA_WIDTH = 32
)(
    input wire clk,
    input wire rst,
    
    // Address Decoder Interface
    input wire  [ADDR_WIDTH-1:0] addr,    // Word address (bits [11:2] from addr decoder)
    input wire  [DATA_WIDTH-1:0] wdata,   // Write data
    output reg  [DATA_WIDTH-1:0] rdata,   // Read data
    input wire  [3:0]            wstrb,   // Write strobe (byte enables)
    input wire                   we,      // Write enable
    input wire                   sel,     // Module select
    output reg                   ack      // Acknowledge
);

    //=======================================================================
    // Memory Array
    //=======================================================================
    
    localparam MEM_DEPTH = 2**(ADDR_WIDTH-2);  // Divide by 4 for word addressing
    
    reg [DATA_WIDTH-1:0] memory [0:MEM_DEPTH-1];
    
    // Individual byte arrays for byte-level write support
    wire [7:0] mem_byte0, mem_byte1, mem_byte2, mem_byte3;
    wire [7:0] wdata_byte0, wdata_byte1, wdata_byte2, wdata_byte3;
    
    // Extract bytes from write data
    assign wdata_byte0 = wdata[7:0];
    assign wdata_byte1 = wdata[15:8];
    assign wdata_byte2 = wdata[23:16];
    assign wdata_byte3 = wdata[31:24];
    
    //=======================================================================
    // Memory Initialization
    //=======================================================================
    
    integer i;
    initial begin
        for (i = 0; i < MEM_DEPTH; i = i + 1) begin
            memory[i] = 32'h00000000;
        end
    end
    
    //=======================================================================
    // Memory Access Logic
    //=======================================================================
    
    always @(posedge clk) begin
        if (rst) begin
            rdata <= 32'h00000000;
            ack   <= 1'b0;
        end else begin
            if (sel && !ack) begin
                // Valid address range check
                if (addr < MEM_DEPTH) begin
                    if (we) begin
                        // Write operation with byte enables
                        if (wstrb[0]) memory[addr][7:0]   <= wdata_byte0;
                        if (wstrb[1]) memory[addr][15:8]  <= wdata_byte1;
                        if (wstrb[2]) memory[addr][23:16] <= wdata_byte2;
                        if (wstrb[3]) memory[addr][31:24] <= wdata_byte3;
                        rdata <= wdata;  // Return written data
                    end else begin
                        // Read operation
                        rdata <= memory[addr];
                    end
                end else begin
                    // Out of bounds access
                    rdata <= 32'hDEADBEEF;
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
    
    `ifdef DEBUG_DATA_MEMORY
    always @(posedge clk) begin
        if (sel && ack) begin
            if (we) begin
                $display("Time %t: DMEM Write - addr=0x%03x, data=0x%08x, strb=%b", 
                         $time, addr, wdata, wstrb);
            end else begin
                $display("Time %t: DMEM Read - addr=0x%03x, data=0x%08x", 
                         $time, addr, rdata);
            end
        end
    end
    `endif

endmodule

`default_nettype wire
