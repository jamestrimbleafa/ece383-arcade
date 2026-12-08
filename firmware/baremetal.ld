ENTRY(_start)
MEMORY { RAM (rwx) : ORIGIN = 0, LENGTH = 256K }
SECTIONS {
 .text : { start.o(.text) *(.text*) *(.rodata*) } > RAM
 .data : { . = ALIGN(4); _sdata = .; *(.data*) *(.sdata*) . = ALIGN(4); _edata = .; } > RAM
 .bss (NOLOAD) : { . = ALIGN(4); _sbss = .; *(.bss*) *(.sbss*) *(COMMON) . = ALIGN(4); _ebss = .; } > RAM
 _heap_start = .;
 ASSERT(_ebss < 240K, "Firmware leaves less than 16KB stack")
}
