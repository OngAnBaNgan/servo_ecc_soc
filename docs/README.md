# SERV-ECC SoC Documentation

## Project Overview

This project implements a complete System-on-Chip (SoC) featuring:
- **SERV CPU**: 32-bit RISC-V processor core  
- **ECC Module**: Elliptic Curve Cryptography over GF(2^163)
- **UART**: Serial communication at 115200 baud
- **Memory**: 1KB instruction/data RAM
- **Target**: EP4CE6E22C8N FPGA (Cyclone IV E)
- **Clock**: 32MHz system clock

## System Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    SERV-ECC SoC                             │
├─────────────────┐   ┌─────────────────────────────────────┐
│   SERV CPU      │   │        Wishbone Bus                 │
│   (RISC-V)      │◄──┤        Address Decoder             │
│                 │   └─────────────┬───────────────────────┘
└─────────────────┘                 │
                                    │
        ┌──────────────┬─────────────┼─────────────┬─────────────┐
        │              │             │             │             │
   ┌────▼────┐    ┌────▼────┐   ┌────▼────┐   ┌────▼────┐   ┌───▼───┐
   │  IMEM   │    │  DMEM   │   │  UART   │   │   ECC   │   │ GPIO  │
   │  (1KB)  │    │  (1KB)  │   │ Module  │   │ Module  │   │  Out  │
   │0x000000 │    │0x000000 │   │0x100000 │   │0x200000 │   │  [7:0]│
   └─────────┘    └─────────┘   └─────────┘   └─────────┘   └───────┘
```

## Memory Map

| Address Range    | Module           | Description                    |
|------------------|------------------|--------------------------------|
| 0x000000-0x0003FF| Instruction RAM  | 1KB firmware storage          |
| 0x000000-0x0FFFFF| Data RAM         | 1KB data memory (same space)  |
| 0x100000-0x1FFFFF| UART            | Serial communication           |
| 0x200000-0x2FFFFF| ECC Module      | Elliptic curve operations      |

### UART Register Map
| Offset | Register | Access | Description                    |
|--------|----------|--------|--------------------------------|
| 0x00   | DATA     | R/W    | TX/RX data register           |
| 0x04   | STATUS   | R      | Status: [1]=RX_VALID [0]=TX_READY |

### ECC Register Map  
| Offset | Register | Access | Description                    |
|--------|----------|--------|--------------------------------|
| 0x00   | CONTROL  | W      | [1]=RESET [0]=START           |
| 0x04   | STATUS   | R      | [1]=BUSY [0]=DONE             |
| 0x08   | DIN_0    | W      | Input data [31:0]             |
| 0x0C   | DIN_1    | W      | Input data [63:32]            |
| 0x10   | DIN_2    | W      | Input data [95:64]            |
| 0x14   | DIN_3    | W      | Input data [127:96]           |
| 0x18   | DIN_4    | W      | Input data [159:128]          |
| 0x1C   | DIN_5    | W      | Input data [162:160]          |
| 0x20   | DX_0     | R      | Output X [31:0]               |
| ...    | ...      | R      | ... (similar for DX_1-5)     |
| 0x38   | DY_0     | R      | Output Y [31:0]               |
| ...    | ...      | R      | ... (similar for DY_1-5)     |

## File Structure

```
servo_ecc_soc/
├── rtl/
│   ├── servo/              # SERV CPU core files
│   │   ├── serv_synth_wrapper.v
│   │   ├── serv_rf_top.v  
│   │   ├── serv_top.v
│   │   └── ... (16 more files)
│   ├── ecc/                # ECC module files  
│   │   ├── ecc_top.v
│   │   ├── main.v
│   │   ├── core1.v, core2.v, core3.v
│   │   └── ... (25+ files)
│   ├── memory/             # Memory modules
│   │   ├── instruction_memory.v
│   │   └── data_memory.v
│   ├── uart/               # UART module
│   │   └── simple_uart.v
│   └── top/                # Top level integration
│       ├── servant_top.v
│       ├── address_decoder.v
│       └── ecc_wishbone_wrapper.v
├── firmware/
│   └── firmware.hex        # Boot firmware
├── tb/
│   └── servant_top_tb.v    # System testbench
├── quartus/                # Quartus project files
└── docs/
    └── README.md           # This file
```

## Pin Assignment (for EP4CE6E22C8N)

```tcl
# System clock and reset
set_location_assignment PIN_23 -to clk
set_location_assignment PIN_25 -to rst_n

# UART pins  
set_location_assignment PIN_114 -to uart_rx
set_location_assignment PIN_115 -to uart_tx

# Debug LEDs (if available on your board)
set_location_assignment PIN_87 -to led[0]
set_location_assignment PIN_86 -to led[1] 
set_location_assignment PIN_85 -to led[2]
set_location_assignment PIN_84 -to led[3]

# GPIO outputs
set_location_assignment PIN_133 -to gpio_out[0]
set_location_assignment PIN_132 -to gpio_out[1]
set_location_assignment PIN_125 -to gpio_out[2]
set_location_assignment PIN_121 -to gpio_out[3]
set_location_assignment PIN_120 -to gpio_out[4]
set_location_assignment PIN_119 -to gpio_out[5]
set_location_assignment PIN_115 -to gpio_out[6]
set_location_assignment PIN_114 -to gpio_out[7]
```

## Compilation and Testing

### 1. Simulation Testing
```bash
# Using ModelSim/QuestaSim (example)
cd tb/
vsim -do "compile.do"
vsim servant_top_tb
run -all
```

### 2. Synthesis with Quartus
1. Create new Quartus project targeting EP4CE6E22C8N
2. Add all RTL files to project:
   - All files in `rtl/servo/`
   - All files in `rtl/ecc/`  
   - All files in `rtl/memory/`
   - All files in `rtl/uart/`
   - All files in `rtl/top/`
3. Set `servant_top` as top-level entity
4. Apply pin assignments from above
5. Set timing constraints:
   ```sdc
   create_clock -name clk -period 31.25 [get_ports clk]
   ```
6. Compile design

### 3. Programming FPGA
1. Generate programming file (.sof)
2. Program FPGA using Quartus Programmer
3. Connect UART at 115200 baud to see output

## Expected Behavior

1. **System Boot**: LEDs should show reset and CPU activity
2. **UART Output**: Should send "Hello\n" repeatedly  
3. **ECC Operation**: GPIO[0] should pulse high when ECC completes
4. **LED Indicators**:
   - LED[0]: Reset active
   - LED[1]: Instruction fetch active
   - LED[2]: Data bus active  
   - LED[3]: ECC done

## Resource Utilization Estimate

For EP4CE6E22C8N (6,272 Logic Elements):
- **SERV CPU**: ~1,500 LEs
- **ECC Module**: ~3,000 LEs (may need optimization)
- **UART + Memory**: ~200 LEs  
- **Interconnect**: ~500 LEs
- **Total**: ~5,200 LEs (83% utilization)

## Troubleshooting

### Common Issues:
1. **Resource overflow**: Reduce ECC parallelism in cores
2. **Timing violations**: Lower clock frequency or add pipeline stages
3. **No UART output**: Check pin assignments and baud rate
4. **ECC not working**: Verify ECC module dependencies

### Debug Signals:
- `led[1]`: CPU fetching instructions
- `led[2]`: CPU accessing data bus
- `gpio_out[0]`: ECC operation complete
- `gpio_out[1]`: ECC operation busy

## Next Steps

1. **Test on hardware**: Program FPGA and verify UART output
2. **Optimize ECC**: Reduce resource usage if needed
3. **Add features**: 
   - Interrupt controller
   - Timer/counter
   - SPI interface
   - More sophisticated firmware
4. **Performance tuning**: Optimize critical paths
5. **Security features**: Add memory protection, secure boot

## Contact & Support

This is a reference implementation. Modify as needed for your specific requirements.
Key reference materials:
- SERV CPU: https://github.com/olofk/serv
- ECC Implementation: Based on Yu Zhang's thesis work
- RISC-V ISA: https://riscv.org/specifications/
