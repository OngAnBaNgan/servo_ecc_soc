# Makefile for SERV-ECC SoC Firmware
# Requires RISC-V GCC toolchain

# Toolchain settings
RISCV_PREFIX = riscv32-unknown-elf-
CC = $(RISCV_PREFIX)gcc
AS = $(RISCV_PREFIX)as  
LD = $(RISCV_PREFIX)ld
OBJCOPY = $(RISCV_PREFIX)objcopy
OBJDUMP = $(RISCV_PREFIX)objdump

# Compiler flags
CFLAGS = -march=rv32i -mabi=ilp32 -O2 -g -Wall
ASFLAGS = -march=rv32i -mabi=ilp32 -g
LDFLAGS = -T linker.ld -nostdlib -nostartfiles

# Target files
TARGET = firmware
SOURCES = firmware.s
OBJECTS = $(SOURCES:.s=.o)

# Default target
all: $(TARGET).hex

# Create hex file for memory initialization
$(TARGET).hex: $(TARGET).bin
	xxd -p -c 4 $< | sed 's/\(..\)\(..\)\(..\)\(..\)/\4\3\2\1/' > $@
	@echo "Generated $(TARGET).hex for memory initialization"
	@echo "Hex file size: $$(wc -l < $@) words"

# Create binary file
$(TARGET).bin: $(TARGET).elf
	$(OBJCOPY) -O binary $< $@

# Link object files
$(TARGET).elf: $(OBJECTS)
	$(LD) $(LDFLAGS) -o $@ $^
	@echo "Memory usage:"
	@$(OBJDUMP) -h $@ | grep -E '\.(text|data|bss)'

# Assemble source files
%.o: %.s
	$(AS) $(ASFLAGS) -o $@ $<

# Create disassembly for debugging
$(TARGET).dis: $(TARGET).elf
	$(OBJDUMP) -d $< > $@

# Create memory map
$(TARGET).map: $(TARGET).elf
	$(OBJDUMP) -t $< | sort > $@

# Debug target with full output
debug: $(TARGET).hex $(TARGET).dis $(TARGET).map
	@echo "=== Firmware Build Summary ==="
	@echo "Target: $(TARGET)"
	@echo "Architecture: RV32I"
	@echo "Memory: 1KB (0x00000000 - 0x000003FF)"
	@echo "Files generated:"
	@echo "  - $(TARGET).hex (for FPGA memory init)"
	@echo "  - $(TARGET).dis (disassembly)"  
	@echo "  - $(TARGET).map (symbol map)"
	@ls -la $(TARGET).*

# Clean build artifacts
clean:
	rm -f $(OBJECTS) $(TARGET).elf $(TARGET).bin $(TARGET).hex
	rm -f $(TARGET).dis $(TARGET).map

# Install hex file to RTL directory (for simulation)
install: $(TARGET).hex
	cp $(TARGET).hex ../rtl/memory/
	@echo "Firmware installed to RTL directory"

# Help
help:
	@echo "SERV-ECC SoC Firmware Build System"
	@echo ""
	@echo "Targets:"
	@echo "  all      - Build firmware.hex (default)"
	@echo "  debug    - Build with debug info and disassembly"
	@echo "  install  - Copy hex file to RTL directory"
	@echo "  clean    - Remove build artifacts"
	@echo "  help     - Show this help"
	@echo ""
	@echo "Requirements:"
	@echo "  - RISC-V GCC toolchain (riscv32-unknown-elf-*)"
	@echo "  - Make sure toolchain is in PATH"
	@echo ""
	@echo "Example usage:"
	@echo "  make debug    # Build with full debug output"
	@echo "  make install  # Build and copy to RTL directory"

.PHONY: all debug clean install help
