# SERVO-ECC SoC Project

A System-on-Chip (SoC) integrating the SERV RISC-V CPU with an Elliptic Curve Cryptography (ECC) processor, targeting the EP4CE6E22C8N FPGA.

## 🎯 Project Overview

**Objective**: Build a complete SoC system featuring:
- **SERV CPU**: Bit-serial RISC-V processor (32-bit)
- **ECC Processor**: Elliptic Curve cryptography over GF(2^163) 
- **Memory**: 1KB instruction/data RAM
- **UART**: 115200 baud serial communication
- **Target**: EP4CE6E22C8N Cyclone IV E FPGA @ 50MHz

## 📁 Project Structure

```
servo_ecc_soc/
├── rtl/                    # RTL source files
│   ├── servo/             # SERV RISC-V CPU (18 files)
│   ├── ecc/               # ECC crypto processor (27 files) 
│   ├── memory/            # Memory modules
│   │   └── instruction_memory.v
│   ├── uart/              # UART controller
│   │   └── simple_uart.v
│   └── top/               # Top-level integration
│       ├── servant_top.v
│       ├── address_decoder.v
│       └── ecc_wb_wrapper.v
├── firmware/              # CPU firmware
│   └── firmware.hex
├── tb/                    # Testbenches
│   └── servant_top_tb.v
├── quartus/               # Quartus project files (to be created)
└── docs/                  # Documentation
```

## 🏗️ System Architecture

### Memory Map
| Address    | Module          | Description                    |
|------------|-----------------|--------------------------------|
| 0x000000   | Instruction RAM | 1KB firmware memory            |
| 0x100000   | UART           | Serial communication           |
| 0x200000   | ECC            | Crypto processor               |

### Key Components

1. **SERV CPU**
   - 32-bit RISC-V with bit-serial execution
   - Wishbone-like bus interface
   - CSR support enabled
   - Optimized for small FPGA footprint

2. **ECC Processor**  
   - Elliptic Curve over GF(2^163)
   - 3-core parallel finite field processor
   - Point multiplication for ECDSA/ECDH
   - Hardware-optimized Montgomery ladder

3. **System Integration**
   - Wishbone bus interconnect
   - Address decoder for peripheral routing
   - Clock domain: single 50MHz
   - Reset: synchronous active-low

## 🚀 Getting Started

### Prerequisites
- **Quartus Prime 18.1** (or later)
- **ModelSim/QuestaSim** (for simulation)
- **WSL/Linux** (for development environment)
- **EP4CE6E22C8N Development Board**

### Build Instructions

1. **Clone/Setup Project Structure** ✅ (Already done)

2. **Create Quartus Project**
   ```bash
   # Open Quartus Prime
   # Create new project: servo_ecc_soc
   # Target: EP4CE6E22C8N-C8
   # Top-level: servant_top
   ```

3. **Add Source Files**
   ```tcl
   # Add all RTL files to Quartus project
   set_global_assignment -name VERILOG_FILE rtl/top/servant_top.v
   set_global_assignment -name VERILOG_FILE rtl/top/address_decoder.v
   set_global_assignment -name VERILOG_FILE rtl/top/ecc_wb_wrapper.v
   # ... (add all other RTL files)
   ```

4. **Pin Assignments** (Example for EP4CE6E22C8N)
   ```tcl
   set_location_assignment PIN_23 -to clk
   set_location_assignment PIN_25 -to rst_n
   set_location_assignment PIN_114 -to uart_rx
   set_location_assignment PIN_115 -to uart_tx
   set_location_assignment PIN_87 -to led[0]
   set_location_assignment PIN_86 -to led[1] 
   set_location_assignment PIN_85 -to led[2]
   set_location_assignment PIN_84 -to led[3]
   # ... (GPIO pins)
   ```

5. **Timing Constraints**
   ```sdc
   create_clock -name clk -period 31.25 [get_ports clk]
   derive_pll_clocks
   derive_clock_uncertainty
   ```

### Simulation

1. **Compile Design**
   ```bash
   cd tb/
   vlog +incdir+../rtl ../rtl/**/*.v servant_top_tb.v
   ```

2. **Run Simulation**
   ```bash
   vsim servant_top_tb
   run 50ms
   ```

3. **Expected Output**
   ```
   UART RX: 0x48 ('H') at time 15420000
   ECC COMPUTATION COMPLETED
   GPIO: Changed from 0x00 to 0x01
   ```

## 📋 Module Details

### SERV CPU Configuration
```verilog
serv_rf_top #(
    .RESET_PC(32'h000000),
    .PRE_REGISTER(1),      // Optimize for area
    .RESET_STRATEGY("MINI"), // Minimal reset
    .WITH_CSR(1),          // Enable CSRs
    .RF_WIDTH(2)           // 2-bit register file width
) cpu_inst (...);
```

### ECC Processor Interface
- **Input**: 163-bit scalar/point (6 x 32-bit registers)
- **Control**: Start/enable bits
- **Status**: Done/busy flags  
- **Output**: X,Y coordinates (2 x 163-bit = 12 x 32-bit registers)

### UART Configuration
- **Baud Rate**: 115200
- **Clock**: 32MHz (divider = 278)
- **Protocol**: 8-N-1
- **Interface**: Memory-mapped registers

## 🧪 Testing Strategy

### Functional Tests
1. **Boot Test**: CPU fetches and executes firmware
2. **UART Test**: Send/receive data via serial port
3. **ECC Test**: Compute point multiplication
4. **Integration Test**: End-to-end crypto operation

### Test Vectors
```
ECC Input:  0x123456789ABCDEF (example)
Expected X: TBD (from software verification)
Expected Y: TBD (from software verification)
```

### Debug Features  
- **LEDs**: Show system status (reset, bus activity, ECC done)
- **GPIO**: ECC done signal output
- **UART**: Debug message output
- **Simulation**: Comprehensive waveform capture

## 📊 Resource Utilization (Estimated)

| Resource    | Used | Available | Utilization |
|-------------|------|-----------|-------------|
| Logic Elements | ~5000 | 6272 | ~80% |
| Block RAM | 4 | 30 | 13% |
| Embedded Multipliers | 0 | 15 | 0% |
| PLLs | 0 | 2 | 0% |

**Note**: ECC processor is the largest component (~3000 LEs)

## 🐛 Troubleshooting

### Common Issues

1. **Resource Overflow**
   ```
   Solution: Reduce ECC parallelism, optimize SERV config
   ```

2. **Timing Violations**
   ```
   Solution: Lower clock frequency, pipeline critical paths
   ```

3. **UART Communication Issues**
   ```
   Check: Baud rate divider, pin assignments, signal levels
   ```

4. **ECC Results Incorrect**
   ```
   Debug: Verify GF(2^163) parameters, test vectors
   ```

### Debug Tips
- Use ModelSim waveforms to trace bus transactions
- Monitor UART output for CPU status messages
- Check GPIO LEDs for system state
- Verify clock and reset distribution

## 📈 Performance Metrics

- **Clock Frequency**: 50MHz target
- **CPU Performance**: ~1 MIPS (bit-serial execution)
- **ECC Performance**: ~1M cycles per point multiplication
- **UART Throughput**: 11.5KB/s
- **Power**: <200mW (estimated)

## 🔮 Future Enhancements

1. **Security Features**
   - Random number generator
   - Side-channel countermeasures
   - Secure boot

2. **Performance Optimization**
   - Higher clock frequencies
   - Parallel ECC cores
   - Instruction cache

3. **Connectivity**
   - SPI interface
   - I2C controller
   - Ethernet MAC

## 📝 References

- [SERV RISC-V Core](https://github.com/olofk/serv)
- [ECC Implementation](http://ecommons.usask.ca/handle/10388/etd-05032010-135617)
- [EP4CE6E22C8N Datasheet](https://www.intel.com/content/dam/www/programmable/us/en/pdfs/literature/hb/cyclone-iv/cyclone4-handbook.pdf)
- [RISC-V Specification](https://riscv.org/specifications/)

## 👥 Contributors

- Project Lead: [Your Name]
- SERV Integration: Based on Olof Kindgren's SERV
- ECC Implementation: Based on Yu Zhang's thesis work

## 📄 License

This project is licensed under the Apache License 2.0 - see individual source files for details.

---

**Status**: ✅ RTL Complete | 🔄 Simulation Testing | ⏳ FPGA Implementation