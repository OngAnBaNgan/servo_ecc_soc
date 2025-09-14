# Quartus Project Files

This directory contains all files needed to synthesize and implement the SERVO-ECC SoC on the EP4CE6E22C8N FPGA.

## 📁 Files Overview

| File | Description |
|------|-------------|
| `servo_ecc_soc.qpf` | Quartus Project File |
| `servo_ecc_soc.qsf` | Quartus Settings File (device, pins, source files) |
| `servo_ecc_soc.sdc` | Timing Constraints (SDC format) |
| `create_project.tcl` | TCL script to create project from scratch |
| `compile_project.tcl` | TCL script to compile the project |
| `build.bat` | Windows batch file for easy compilation |
| `program.bat` | Windows batch file for FPGA programming |

## 🚀 Quick Start (Windows)

### Option 1: Using Batch Files (Recommended)
```cmd
# Navigate to quartus directory
cd quartus

# Build the project (creates + compiles)
build.bat

# Program the FPGA 
program.bat
```

### Option 2: Using Quartus GUI
```cmd
# Open Quartus Prime
# File -> Open Project -> servo_ecc_soc.qpf
# Processing -> Start Compilation
# Tools -> Programmer -> Add SOF file -> Program
```

### Option 3: Using Command Line
```cmd
# Create project
quartus_sh -t create_project.tcl

# Compile project  
quartus_sh -t compile_project.tcl

# Program FPGA
quartus_pgm -m jtag -o "p;output_files\servo_ecc_soc.sof@1"
```

## ⚙️ Project Configuration

### Target Device
- **FPGA**: EP4CE6E22C8N (Cyclone IV E)
- **Package**: TQFP144  
- **Speed Grade**: C8
- **Clock**: 32MHz

### Pin Assignments
| Signal | Pin | I/O Standard |
|--------|-----|--------------|
| clk | PIN_23 | 3.3V LVTTL |
| rst_n | PIN_25 | 3.3V LVTTL |
| uart_rx | PIN_114 | 3.3V LVTTL |
| uart_tx | PIN_115 | 3.3V LVTTL |
| led[0] | PIN_87 | 3.3V LVTTL |
| led[1] | PIN_86 | 3.3V LVTTL |
| led[2] | PIN_85 | 3.3V LVTTL |
| led[3] | PIN_84 | 3.3V LVTTL |
| gpio_out[0] | PIN_133 | 3.3V LVTTL |
| gpio_out[1] | PIN_135 | 3.3V LVTTL |
| ... | ... | ... |

### Timing Constraints
- **Main Clock**: 32MHz (31.25ns period)
- **Setup/Hold**: Standard FPGA timing
- **I/O Delays**: Relaxed for UART and GPIO
- **False Paths**: Reset and debug signals

## 📊 Expected Resource Usage

| Resource | Used (Est.) | Available | Utilization |
|----------|-------------|-----------|-------------|
| Logic Elements | ~5000 | 6272 | ~80% |
| Registers | ~3000 | 6272 | ~48% |
| Block RAM | 4 | 30 | 13% |
| I/O Pins | ~15 | 92 | 16% |

## 🧪 Compilation Flow

1. **Analysis & Synthesis**
   - RTL parsing and elaboration
   - Logic synthesis and optimization
   - Resource estimation

2. **Fitter (Place & Route)**
   - Placement of logic elements
   - Routing of connections  
   - Timing analysis

3. **Timing Analysis**
   - Setup/hold timing verification
   - Clock domain analysis
   - Critical path reporting

4. **Assembler**
   - Generate programming files (.sof, .rbf)
   - Create JTAG programming data

## 🐛 Troubleshooting

### Common Issues

**Resource Overflow**
```
Error: Can't fit design in device
Solution: Reduce ECC cores or optimize settings
```

**Timing Violations** 
```
Error: Setup timing not met
Solution: Lower clock frequency or pipeline critical paths
```

**Pin Assignment Conflicts**
```
Error: Pin already assigned
Solution: Check pin assignments in .qsf file
```

**File Not Found**
```
Error: Can't find source file
Solution: Check relative paths in .qsf
```

### Debug Steps

1. **Check Messages Window** - Look for errors/warnings
2. **View Reports** - Check resource usage and timing
3. **RTL Viewer** - Verify logic synthesis  
4. **Timing Analyzer** - Debug timing violations
5. **Pin Planner** - Verify pin assignments

## 📈 Optimization Tips

### For Speed
- Enable aggressive optimization
- Use timing-driven synthesis
- Pipeline critical paths
- Reduce logic levels

### For Area  
- Disable aggressive optimization
- Enable resource sharing
- Use fewer ECC cores
- Optimize register usage

### Example Settings
```tcl
# Speed optimization
set_global_assignment -name OPTIMIZATION_MODE "AGGRESSIVE PERFORMANCE"
set_global_assignment -name CYCLONEII_OPTIMIZATION_TECHNIQUE SPEED

# Area optimization  
set_global_assignment -name OPTIMIZATION_MODE "AGGRESSIVE AREA"
set_global_assignment -name CYCLONEII_OPTIMIZATION_TECHNIQUE AREA
```

## 📝 Generated Files

After successful compilation:

```
output_files/
├── servo_ecc_soc.sof     # SRAM Object File (for programming)
├── servo_ecc_soc.rbf     # Raw Binary File
├── servo_ecc_soc.map.rpt # Resource usage report
├── servo_ecc_soc.fit.rpt # Fitter report
├── servo_ecc_soc.sta.rpt # Timing analysis report
└── ...                   # Other reports
```

## 🔧 Advanced Usage

### Custom Timing Constraints
Edit `servo_ecc_soc.sdc` to modify timing requirements:
```sdc
# Change clock frequency
create_clock -name "clk" -period 25.0ns [get_ports {clk}]  # 40MHz

# Add multicycle paths
set_multicycle_path -setup -from [get_registers {*ecc*}] 3
```

### Custom Pin Assignments
Edit `servo_ecc_soc.qsf` or use Pin Planner GUI:
```tcl
# Change LED pins
set_location_assignment PIN_XX -to led[0]
```

### Incremental Compilation
For faster compilation during development:
```tcl
set_global_assignment -name INCREMENTAL_COMPILATION ON
```

## 💡 Tips & Best Practices

1. **Always check timing reports** after compilation
2. **Use hierarchical design** for better organization  
3. **Pipeline long combinational paths** for high speed
4. **Reserve pins** for future expansion
5. **Use version control** for project files
6. **Document pin assignments** in external spreadsheet
7. **Test incrementally** - start with CPU only, add ECC later

## 📞 Support

If you encounter issues:
1. Check Quartus documentation
2. Review Intel FPGA forums
3. Verify board-specific pin assignments  
4. Test with simpler designs first

---

**Ready to build your SERVO-ECC SoC? Run `build.bat` to get started!**