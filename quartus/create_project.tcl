# TCL Script to Create SERVO-ECC SoC Project from Scratch
# Usage: quartus_sh -t create_project.tcl

# Project settings
set project_name "servo_ecc_soc"
set revision_name "servo_ecc_soc"
set device_family "Cyclone IV E"
set device_part "EP4CE6E22C8"
set top_entity "servant_top"

puts "=========================================="
puts "Creating SERVO-ECC SoC Project"
puts "Project: $project_name"
puts "Device: $device_part"
puts "Family: $device_family" 
puts "Top: $top_entity"
puts "=========================================="

# Create new project
if {[project_exists $project_name]} {
    puts "Project already exists. Opening..."
    project_open $project_name
} else {
    puts "Creating new project..."
    project_new $project_name
}

# Create revision
if {![revision_exists $revision_name]} {
    create_revision $revision_name
}
set_current_revision $revision_name

puts "Setting project assignments..."

# Basic device settings
set_global_assignment -name FAMILY $device_family
set_global_assignment -name DEVICE $device_part
set_global_assignment -name TOP_LEVEL_ENTITY $top_entity

# Project directories
set_global_assignment -name PROJECT_OUTPUT_DIRECTORY output_files
set_global_assignment -name ERROR_CHECK_FREQUENCY_DIVISOR 1

# Optimization settings
set_global_assignment -name OPTIMIZATION_MODE "AGGRESSIVE PERFORMANCE" 
set_global_assignment -name CYCLONEII_OPTIMIZATION_TECHNIQUE SPEED
set_global_assignment -name SYNTH_TIMING_DRIVEN_SYNTHESIS ON
set_global_assignment -name FMAX_REQUIREMENT "32 MHz"

puts "Adding source files..."

# Top level files
set_global_assignment -name VERILOG_FILE ../rtl/top/servant_top.v
set_global_assignment -name VERILOG_FILE ../rtl/top/address_decoder.v  
set_global_assignment -name VERILOG_FILE ../rtl/top/ecc_wb_wrapper.v

# Memory and UART
set_global_assignment -name VERILOG_FILE ../rtl/memory/instruction_memory.v
set_global_assignment -name VERILOG_FILE ../rtl/uart/simple_uart.v

# SERV CPU files
set servo_files [list \
    "serv_rf_top.v" "serv_synth_wrapper.v" "serv_top.v" "serv_aligner.v" \
    "serv_alu.v" "serv_bufreg.v" "serv_bufreg2.v" "serv_compdec.v" \
    "serv_csr.v" "serv_ctrl.v" "serv_debug.v" "serv_decode.v" \
    "serv_immdec.v" "serv_mem_if.v" "serv_rf_if.v" "serv_rf_ram.v" \
    "serv_rf_ram_if.v" "serv_state.v"]

foreach file $servo_files {
    set_global_assignment -name VERILOG_FILE ../rtl/servo/$file
}

# ECC files  
set ecc_files [list \
    "ecc_top.v" "ecc.v" "main.v" "core1.v" "core2.v" "core3.v" \
    "pc.v" "rom1.v" "rom2.v" "rom3.v" "ALU.v" "accumulator.v" \
    "adder.v" "multiplier_41x163.v" "mul_top.v" "reduction245.v" \
    "square.v" "squareadder_top.v" "squaresquare.v" "squaresquare_top.v" \
    "level0.v" "level1.v" "level2.v" "level3.v" "level3_special.v" \
    "level4.v" "level5.v"]

foreach file $ecc_files {
    set_global_assignment -name VERILOG_FILE ../rtl/ecc/$file
}

# Add constraints
set_global_assignment -name SDC_FILE servo_ecc_soc.sdc

# Add firmware
set_global_assignment -name HEX_FILE ../firmware/firmware.hex

puts "Setting pin assignments..."

# Clock and reset
set_location_assignment PIN_23 -to clk
set_location_assignment PIN_25 -to rst_n
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to clk
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to rst_n

# UART pins
set_location_assignment PIN_114 -to uart_rx
set_location_assignment PIN_115 -to uart_tx
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to uart_rx
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to uart_tx

# LED pins
for {set i 0} {$i < 4} {incr i} {
    set pin_num [expr {87 - $i}]
    set_location_assignment PIN_$pin_num -to led[$i]
    set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to led[$i]
    set_instance_assignment -name CURRENT_STRENGTH_NEW 8MA -to led[$i]
}

# GPIO pins
set gpio_pins {133 135 136 137 141 142 143 144}
for {set i 0} {$i < 8} {incr i} {
    set pin_num [lindex $gpio_pins $i]
    set_location_assignment PIN_$pin_num -to gpio_out[$i]
    set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to gpio_out[$i]
    set_instance_assignment -name CURRENT_STRENGTH_NEW 8MA -to gpio_out[$i]
}

puts "Saving project..."

# Export assignments to QSF file
export_assignments

# Save and close project  
project_close

puts "\n=========================================="
puts "Project Creation Complete!"
puts "Files created:"
puts "- $project_name.qpf (Project file)"
puts "- $project_name.qsf (Settings file)"  
puts "- servo_ecc_soc.sdc (Timing constraints)"
puts ""
puts "Next steps:"
puts "1. Open project in Quartus GUI, or"
puts "2. Run: quartus_sh -t compile_project.tcl"
puts "=========================================="