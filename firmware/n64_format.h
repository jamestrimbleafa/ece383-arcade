// SPDX-License-Identifier: GPL-3.0-or-later
#ifndef N64_FORMAT_H
#define N64_FORMAT_H
#include <stdint.h>
#include <stddef.h>
// Number of bytes to xor into each offset to canonicalize a source ROM.
static int n64_order(const unsigned char *p) {
 if(p[0]==0x80 && p[1]==0x37 && p[2]==0x12 && p[3]==0x40)return 0;
 if(p[0]==0x37 && p[1]==0x80 && p[2]==0x40 && p[3]==0x12)return 1;
 if(p[0]==0x40 && p[1]==0x12 && p[2]==0x37 && p[3]==0x80)return 3;
 return -1;
}
static void n64_canonicalize(unsigned char *p,size_t n,int order) {
 if(!order)return;
 for(size_t i=0;i<n;i+=4) {
  unsigned char q[4]={p[i],p[i+1],p[i+2],p[i+3]};
  for(unsigned j=0;j<4;j++)p[i+j]=q[j^order];
 }
}
static uint32_t n64_ipl_crc(const unsigned char *p) {
 uint32_t crc=~0u;
 for(unsigned i=0x40;i<0x1000;i++) {
  crc^=p[i];for(unsigned b=0;b<8;b++)crc=(crc>>1)^((0u-(crc&1u))&0xedb88320u);
 }
 return ~crc;
}
// Values are MiSTer PIF.vhd CICTYPE codes. Unknown boot code is rejected.
static int n64_cic(uint32_t crc,int pal) {
 switch(crc) {
 case 0x6170a4a1:return 0; // 6101
 case 0x90bb6cb5:return pal?2:1; // 6102/7101
 case 0x009e9ea3:return 3;       // 7102
 case 0x0b050ee0:return pal?5:4;
 case 0x98bc2c86:return pal?7:6;
 case 0xacc8580a:return pal?9:8;
 default:return -1;
 }
}
static int n64_pal(unsigned char region) {
 switch(region) {case 'D':case 'F':case 'H':case 'I':case 'L':case 'P':case 'S':case 'U':case 'W':case 'X':case 'Y':case 'Z':return 1;default:return 0;}
}
#endif
