from pathlib import Path
r=Path(__file__).resolve().parents[1];up=r/'upstream/snestang/firmware';out=r/'firmware'
s=(up/'firmware.c').read_text().replace('0x07000000','0x00700000')
s=s.replace('int option_osd_key = OPTION_OSD_KEY_SELECT_RIGHT;', 'int option_osd_key = OPTION_OSD_KEY_SELECT_START;')
s=s.replace('    // load actual ROM\n', '''    if (size-off > 8*1024*1024) {
        status("ROM exceeds 8 MiB");
        goto loadsnes_close_file;
    }
    if (ram_size > 7) {
        status("Save RAM exceeds 128 KiB");
        goto loadsnes_close_file;
    }
    if (rom_type_header > 2) {
        status("Unsupported chip");
        printf(" (type %x)", rom_type_header);
        goto loadsnes_close_file;
    }
    if (!((map_ctrl & 0x2f)==0x20 || (map_ctrl & 0x2f)==0x21 || (map_ctrl & 0x2f)==0x22 || map_ctrl==0x53)) {
        status("Unsupported ROM mapping");
        printf(" mode=%x", map_ctrl);
        goto loadsnes_close_file;
    }
    // load actual ROM
''',1)
# Normalize external ExHiROM map modes 25/35 to this core's internal mode 2.
s=s.replace('(typ == 1 && (mc & 3) == 1)', '(typ == 1 && (mc == 0x21 || mc == 0x31))')
s=s.replace('(typ == 2 && (mc & 3) == 2)', '(typ == 2 && (mc == 0x25 || mc == 0x35 || (mc & 3) == 2))')
s=s.replace('        *map_ctrl = mc;', '        if (typ == 2) { mc = (mc & ~3) | 2; hdr[21] = mc; }\n        *map_ctrl = mc;')
# Header bytes are unsigned. Guard shifts when probing a non-header region.
s=s.replace('int mc = hdr[21];', 'int mc = (unsigned char)hdr[21];')
s=s.replace('int rom = hdr[23];', 'int rom = (unsigned char)hdr[23];')
s=s.replace('int ram = hdr[24];', 'int ram = (unsigned char)hdr[24];')
s=s.replace('int size2 = 1024 << rom;', 'unsigned int size2 = rom < 14 ? (1024u << rom) : 0;')
s=s.replace('*rom_type_header = hdr[22];', '*rom_type_header = (unsigned char)hdr[22];')
a=s.index('int main() {')
s=s[:a]+'''#include "diagnostic.h"
void diagnostic(void) {
    snes_ctrl(1);
    snes_running=false; snes_ramsize=0;
    for(unsigned i=0;i<64;i+=4) snes_data(*(const uint32_t*)(diagnostic_rom+0x7fc0+i));
    for(unsigned i=0;i<sizeof(diagnostic_rom);i+=4) snes_data(*(const uint32_t*)(diagnostic_rom+i));
    snes_ctrl(0); snes_running=true; overlay(0);
}
int main(void) {
    CORE_ID=2; reg_uart_clkdiv=186;
    overlay(1); clear();
    cursor(4,8);print("383 ARCADE - SNES");
    cursor(2,11);print("Starting hardware diagnostic");
    cursor(2,14);print("NES Select+Start opens menu");
    uart_print("383 SNES firmware boot\\n");
    delay(2000);
    diagnostic();
    uart_print("SNES diagnostic loaded into DDR3\\n");
    int choice=0;
    for (;;) {
        clear();cursor(3,7);print("383 ARCADE - SNES");
        cursor(2,10);print("1) Load ROM from SD card");
        cursor(2,11);print("2) Hardware diagnostic");
        cursor(2,12);print("3) Options");
        cursor(2,16);print("NES A/B confirm, D-pad moves");
        cursor(2,18);print("Select+Start toggles menu");
        cursor(2,20);print((reg_sd_control & 4) ? "SD card detected" : "No SD card - insert to load");
        while(joy_choice(10,3,&choice,OSD_KEY_CODE)!=1) {}
        delay(250);
        if(choice==0) {
            if(!(reg_sd_control & 4)) {message("Insert SD card and retry",1);continue;}
            if(sd_init()!=0 || f_mount(&fs,"",1)!=FR_OK) {message("Cannot mount FAT SD card",1);continue;}
            load_option(); int rom;menu_loadrom(&rom);
        } else if(choice==1) diagnostic();
        else menu_options();
    }
}
'''
(out/'firmware.c').write_text(s)
s=(up/'picorv32.h').read_text().replace('inline int tolower','static inline int tolower')+'\n#define reg_sd_control (*(volatile uint32_t *)0x02000028)\n'
(out/'picorv32.h').write_text(s)
s=(up/'spi_sd.c').read_text().replace('    // 74 or more clock pulses to SCLK','    reg_sd_control = 3; // CS high, 335 kHz initialization\n    // 74 or more clock pulses to SCLK')
s=s.replace('    retries = 0;\n    do {\n        response = sd_send_command(CMD0', '    reg_sd_control = 2; // CS low\n    retries = 0;\n    do {\n        response = sd_send_command(CMD0',1)
s=s.replace('    DEBUG("SD init complete.', '    reg_sd_control = 0; // 5.36 MHz transfers after initialization\n    DEBUG("SD init complete.')
# Give cards a real initialization window instead of a short tight retry loop.
s=s.replace('if(retries++ > 128)', 'if(retries++ > 1500)')
s=s.replace('    } while(response != 0x00);\n    DEBUG("ACMD41', '        if(response != 0x00) delay(1);\n    } while(response != 0x00);\n    DEBUG("ACMD41')
(out/'spi_sd.c').write_text(s)
s=(up/'start.S').read_text().replace('0x100000       # 1MB total memory','0x40000       # 256KB BRAM')
(out/'start.S').write_text(s)
(out/'baremetal.ld').write_text('''ENTRY(_start)
MEMORY { RAM (rwx) : ORIGIN = 0, LENGTH = 256K }
SECTIONS {
 .text : { start.o(.text) *(.text*) *(.rodata*) } > RAM
 .data : { . = ALIGN(4); _sdata=.; *(.data*) *(.sdata*) . = ALIGN(4); _edata=.; } > RAM
 .bss (NOLOAD) : { . = ALIGN(4); _sbss=.; *(.bss*) *(.sbss*) *(COMMON) . = ALIGN(4); _ebss=.; } > RAM
 _heap_start = .;
 ASSERT(_ebss < 240K, "Firmware leaves less than 16KB stack")
}
'''.replace('_sdata=.','_sdata = .').replace('_edata=.','_edata = .').replace('_sbss=.','_sbss = .').replace('_ebss=.','_ebss = .'))

# Controller-free menu operation: onboard Start+Up, or UART menu keys.
s=(up/'picorv32.c').read_text()
s=s.replace('   // uart_printf("joy_get: joy1=%x, joy2=%x\\n", *joy1, *joy2);', r'''   // Center with SW1:SW0=10 plus Up opens the menu.
   if (*joy1 == 0x18) *joy1 = 0x0c;
   // UART controls the menu only; physical controls still feed the SNES HDL.
   int key = (int)reg_uart_data;
   switch (key) {
      case 'm': *joy1 = 0x0c; break;
      case 'w': *joy1 = 0x10; break;
      case 's': *joy1 = 0x20; break;
      case 'a': *joy1 = 0x40; break;
      case 'd': *joy1 = 0x80; break;
      case 'e': case '\r': *joy1 = 0x100; break;
   }''')
(out/'picorv32.c').write_text(s)
