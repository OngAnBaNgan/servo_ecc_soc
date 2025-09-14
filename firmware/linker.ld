/* Linker script for SERV-ECC SoC */
/* Memory layout for EP4CE6E22C8N target */

MEMORY
{
    /* Instruction/Data RAM - 1KB total */
    RAM (rwx) : ORIGIN = 0x00000000, LENGTH = 1K
}

/* Entry point */
ENTRY(_start)

SECTIONS
{
    /* Text section - program code */
    .text : {
        *(.text)
        *(.text.*)
        . = ALIGN(4);
        _etext = .;
    } > RAM
    
    /* Data section - initialized data */
    .data : {
        _data_start = .;
        *(.data)
        *(.data.*)
        . = ALIGN(4);
        _data_end = .;
    } > RAM
    
    /* BSS section - uninitialized data */
    .bss : {
        _bss_start = .;
        *(.bss)
        *(.bss.*)
        *(COMMON)
        . = ALIGN(4);
        _bss_end = .;
    } > RAM
    
    /* Stack grows down from end of RAM */
    _stack_top = ORIGIN(RAM) + LENGTH(RAM);
    
    /* Heap (if needed) starts after BSS */
    _heap_start = _bss_end;
    _heap_end = _stack_top - 256;  /* Reserve 256 bytes for stack */
}
