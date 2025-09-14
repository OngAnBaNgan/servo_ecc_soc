# Updated Pin Assignments for Actual Board (based on schematic)

# -------------------------------------------------------------------------- #
# CRITICAL UPDATES for Real Board
# -------------------------------------------------------------------------- #

# Clock Input - 50MHz (not 32MHz as originally assumed)
set_location_assignment PIN_23 -to clk
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to clk

# Reset Input (Active Low) - confirmed from schematic
set_location_assignment PIN_25 -to rst_n  
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to rst_n

# LEDs - corrected based on schematic page 6
set_location_assignment PIN_98 -to led[0]  # LED1 (was PIN_87)
set_location_assignment PIN_87 -to led[1]  # LED2 (was PIN_86)
# Additional LEDs - use extension pins if needed
set_location_assignment PIN_86 -to led[2]  # Available pin
set_location_assignment PIN_84 -to led[3]  # Available pin

# Keys/Buttons - from schematic page 6  
# WARNING: PIN_91 and PIN_88 are also clock pins, might conflict
set_location_assignment PIN_91 -to key[0]  # KEY1 (but also CLK4!)
set_location_assignment PIN_88 -to key[1]  # KEY2 (but also CLK7!)

# UART - Use extension pins (no dedicated UART on board)
# Recommend using P1 or P2 header pins:
set_location_assignment PIN_114 -to uart_rx  # P1 extension pin
set_location_assignment PIN_115 -to uart_tx  # P1 extension pin

# GPIO Output - Use P3/P4 extension pins (safe choices)
set_location_assignment PIN_133 -to gpio_out[0]  # P3 header
set_location_assignment PIN_135 -to gpio_out[1]  # P3 header  
set_location_assignment PIN_136 -to gpio_out[2]  # P3 header
set_location_assignment PIN_137 -to gpio_out[3]  # P3 header
set_location_assignment PIN_141 -to gpio_out[4]  # P3 header
set_location_assignment PIN_142 -to gpio_out[5]  # P3 header
set_location_assignment PIN_143 -to gpio_out[6]  # P3 header
set_location_assignment PIN_144 -to gpio_out[7]  # P3 header

# Set I/O standards for all pins
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to led[*]
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to key[*]  
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to uart_rx
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to uart_tx
set_instance_assignment -name IO_STANDARD "3.3-V LVTTL" -to gpio_out[*]

# Set current strength
set_instance_assignment -name CURRENT_STRENGTH_NEW 8MA -to led[*]
set_instance_assignment -name CURRENT_STRENGTH_NEW 8MA -to uart_tx
set_instance_assignment -name CURRENT_STRENGTH_NEW 8MA -to gpio_out[*]