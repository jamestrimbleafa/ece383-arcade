// SPDX-License-Identifier: GPL-3.0-or-later
#include "picorv32.h"
#include "fatfs/ff.h"
#include "firmware.h"
#include "n64_format.h"
#include "n64_database.h"
extern char pwd[],file_names[][256];
static unsigned char buffer[4096] __attribute__((aligned(4)));
static char filename[1024];
int loadn64(int index) {
 FIL rom,bios;unsigned got;
 if(strlen(pwd)+strlen(file_names[index])+2>=sizeof(filename)) {message("Path too long",1);return 1;}
 strcpy(filename,pwd);strcat(filename,"/");strcat(filename,file_names[index]);
 if(f_open(&rom,filename,FA_READ)!=FR_OK){message("Cannot open ROM",1);return 1;}
 unsigned size=f_size(&rom);
 if(size<4096 || size>64u*1024u*1024u || (size&3)) {message("ROM size must be 4KB-64MB",1);goto fail_rom;}
 if(f_read(&rom,buffer,sizeof(buffer),&got)!=FR_OK || got!=sizeof(buffer)){message("ROM read failed",1);goto fail_rom;}
 int order=n64_order(buffer);
 if(order<0){message("Use .z64, .v64 or .n64 ROM",1);goto fail_rom;}
 n64_canonicalize(buffer,sizeof(buffer),order);
 int pal=n64_pal(buffer[0x3e]);
 int cic=n64_cic(n64_ipl_crc(buffer),pal);
 if(cic<0){message("Unknown cartridge boot code",1);goto fail_rom;}
 // CIC 6101 and 7102 define their own boot region.
 if(cic==0)pal=0;
 if(cic==3)pal=1;
 unsigned save=0,cpak=0;
 char id[6]={buffer[0x3b],buffer[0x3c],buffer[0x3d],buffer[0x3e],
  "0123456789ABCDEF"[buffer[0x3f]>>4],"0123456789ABCDEF"[buffer[0x3f]&15]};
 for(unsigned i=0;i<sizeof(n64_db)/sizeof(n64_db[0]);i++) {
  int match=1;for(unsigned j=0;j<6;j++)if(n64_db[i].id[j]!='_' && n64_db[i].id[j]!=id[j])match=0;
  if(match){save=n64_db[i].save;cpak=n64_db[i].cpak;break;}
 }
 if(f_open(&bios,pal?"/N64/boot1.rom":"/N64/boot.rom",FA_READ)!=FR_OK) {
  message(pal?"Missing /N64/boot1.rom":"Missing /N64/boot.rom",1);goto fail_rom;
 }
 if(f_size(&bios)!=1984){message("PIF ROM must be 1984 bytes",1);f_close(&bios);goto fail_rom;}
 snes_ctrl(1);
 snes_data(0x4e363441);snes_data(size);snes_data(pal | (cic<<4) | (save<<8) | (cpak<<11));snes_data(1984);
 if(f_read(&bios,buffer,1984,&got)!=FR_OK || got!=1984){f_close(&bios);goto fail_load;}
 f_close(&bios);
 for(unsigned i=0;i<1984;i+=4)snes_data(*(uint32_t*)(buffer+i));
 if(f_lseek(&rom,0)!=FR_OK)goto fail_load;
 for(unsigned total=0;total<size;) {
  unsigned want=size-total;if(want>sizeof(buffer))want=sizeof(buffer);
  if(f_read(&rom,buffer,want,&got)!=FR_OK || got!=want)goto fail_load;
  n64_canonicalize(buffer,got,order);
  for(unsigned i=0;i<got;i+=4)snes_data(*(uint32_t*)(buffer+i));
  total+=got;
  if((total&0xffff)==0){status("");printf("%d/%d KB",total>>10,size>>10);}
 }
 snes_ctrl(0);f_close(&rom);overlay(0);return 0;
fail_load:
 // A short stream deliberately fails loader validation and holds core reset.
 snes_ctrl(0);message("SD read failed; reload ROM",1);
fail_rom:
 f_close(&rom);return 1;
}
