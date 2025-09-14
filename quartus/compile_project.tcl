# TCL Script for SERVO-ECC SoC Compilation
# Usage: quartus_sh -t compile_project.tcl

# Set project name and revision
set project_name "servo_ecc_soc"
set revision_name "servo_ecc_soc"

# Print start message
puts "=========================================="
puts "Starting SERVO-ECC SoC Compilation"
puts "Project: $project_name"
puts "Revision: $revision_name"
puts "Target: EP4CE6E22C8N"
puts "=========================================="

# Check if project exists
if {[project_exists $project_name]} {
    puts "Opening existing project: $project_name"
    project_open $project_name
} else {
    puts "ERROR: Project $project_name does not exist!"
    puts "Please create the project first using Quartus GUI or create_project.tcl"
    exit 1
}

# Set current revision
if {[revision_exists $revision_name]} {
    set_current_revision $revision_name
    puts "Using revision: $revision_name"
} else {
    puts "ERROR: Revision $revision_name does not exist!"
    exit 1
}

# Print compilation settings
puts "\nCompilation Settings:"
puts "- Device: [get_global_assignment -name DEVICE]"
puts "- Family: [get_global_assignment -name FAMILY]" 
puts "- Top Entity: [get_global_assignment -name TOP_LEVEL_ENTITY]"

# Start full compilation
puts "\n=========================================="
puts "Starting Full Compilation..."
puts "=========================================="

# Execute compilation flow
if {[catch {execute_flow -compile} result]} {
    puts "ERROR: Compilation failed!"
    puts "Error message: $result"
    project_close
    exit 1
} else {
    puts "SUCCESS: Compilation completed successfully!"
}

# Generate reports
puts "\n=========================================="
puts "Generating Reports..."
puts "=========================================="

# Load the database
load_package report

# Create timing report
if {[catch {
    create_timing_netlist
    read_sdc $revision_name.sdc
    update_timing_netlist
    
    puts "\nTiming Analysis Results:"
    puts "========================"
    
    # Report clock summary
    report_clocks -panel_name "Clock Summary"
    
    # Report setup/hold timing
    report_timing -setup -npaths 10 -detail full_path -panel_name "Setup Timing"
    report_timing -hold -npaths 10 -detail full_path -panel_name "Hold Timing"
    
    # Report clock transfers
    report_clock_transfers -panel_name "Clock Transfers"
    
} timing_result]} {
    puts "WARNING: Timing analysis failed: $timing_result"
}

# Resource utilization report
puts "\nResource Utilization:"
puts "====================="

# Get compilation results
set total_les [get_fitter_resource -used -le]
set total_regs [get_fitter_resource -used -reg]
set total_pins [get_fitter_resource -used -pin]
set total_rams [get_fitter_resource -used -mem_bit]

puts "Logic Elements: $total_les"
puts "Registers: $total_regs" 
puts "I/O Pins: $total_pins"
puts "Memory Bits: $total_rams"

# Check if design meets timing
if {[get_timing_analysis_summary_data -setup "clk" -clock "clk"]} {
    set slack_setup [get_timing_analysis_summary_data -setup "clk" -clock "clk"]
    puts "\nSetup Slack (clk): $slack_setup ns"
    if {$slack_setup >= 0} {
        puts "PASS: Setup timing requirements met!"
    } else {
        puts "FAIL: Setup timing violation!"
    }
}

if {[get_timing_analysis_summary_data -hold "clk" -clock "clk"]} {
    set slack_hold [get_timing_analysis_summary_data -hold "clk" -clock "clk"]
    puts "Hold Slack (clk): $slack_hold ns"
    if {$slack_hold >= 0} {
        puts "PASS: Hold timing requirements met!"
    } else {
        puts "FAIL: Hold timing violation!"
    }
}

# Generate programming file
puts "\n=========================================="
puts "Generating Programming Files..."
puts "=========================================="

if {[catch {execute_module -tool asm} asm_result]} {
    puts "WARNING: Programming file generation failed: $asm_result"
} else {
    puts "SUCCESS: Programming files generated!"
    puts "- SRAM Object File (.sof): output_files/$revision_name.sof"
    puts "- Raw Binary File (.rbf): output_files/$revision_name.rbf"
}

# Summary
puts "\n=========================================="
puts "Compilation Summary"
puts "=========================================="

# Get final timing results
set fmax [get_fmax_from_report]
if {$fmax != ""} {
    puts "Maximum Frequency (Fmax): $fmax MHz"
    if {$fmax >= 32.0} {
        puts "PASS: Frequency requirement (32 MHz) met!"
    } else {
        puts "FAIL: Frequency requirement not met!"
    }
} else {
    puts "WARNING: Could not determine Fmax"
}

# Resource summary
puts "\nFinal Resource Usage:"
puts "- Logic Elements: $total_les / 6272 ([expr {$total_les * 100 / 6272}]%)"
puts "- Registers: $total_regs"
puts "- I/O Pins: $total_pins / 92 ([expr {$total_pins * 100 / 92}]%)"

# Check for warnings/errors
set error_count [get_message_count -type error]
set warning_count [get_message_count -type warning]

puts "\nMessage Summary:"
puts "- Errors: $error_count"
puts "- Warnings: $warning_count"

if {$error_count > 0} {
    puts "\nERROR: Compilation completed with $error_count errors!"
    set exit_code 1
} elseif {$warning_count > 0} {
    puts "\nWARNING: Compilation completed with $warning_count warnings."
    set exit_code 0
} else {
    puts "\nSUCCESS: Compilation completed without errors or warnings!"
    set exit_code 0
}

puts "\n=========================================="
puts "Next Steps:"
puts "1. Review timing reports in output_files/"
puts "2. Program FPGA with output_files/$revision_name.sof"  
puts "3. Test system functionality via UART"
puts "=========================================="

# Close project and exit
project_close
exit $exit_code