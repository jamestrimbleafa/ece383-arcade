"""Original CC0 NES diagnostic; font derived from GPL menu font. No game ROMs."""
from pathlib import Path
r=Path(__file__).resolve().parents[1];code=bytearray();labels={};fix=[]
def emit(*b):code.extend(b)
def label(n):labels[n]=0x8000+len(code)
def branch(op,n):emit(op,0);fix.append((len(code)-1,n,True))
def jump(n):emit(0x4c,0,0);fix.append((len(code)-2,n,False))
def lda(n):emit(0xa9,n)
def sta(a):emit(0x8d,a&255,a>>8)
def read(a):emit(0xad,a&255,a>>8)
def addr(a):lda(a>>8);sta(0x2006);lda(a&255);sta(0x2006)
label('reset');emit(0x78,0xd8,0xa2,0xff,0x9a,0xe8);lda(0)
for a in [0x2000,0x2001,0x4010]:sta(a)
lda(0x40);sta(0x4017)
for i in range(2):
 label('v'+str(i));emit(0x2c,2,0x20);branch(0x10,'v'+str(i))
addr(0x3f00)
for i in range(8):
 for col in [0x02,0x30,0x30,0x30]:lda(col);sta(0x2007)
addr(0x2000);lda(0);emit(0xa2,0,0xa0,4);label('clear');sta(0x2007);emit(0xe8);branch(0xd0,'clear');emit(0x88);branch(0xd0,'clear')
prg=bytearray(16384);pos=0x9000
for i,(row,col,text) in enumerate([(7,5,'NES HARDWARE DIAGNOSTIC'),(10,5,'6502 AND PPU RUNNING'),(13,4,'A: GREEN   B: RED'),(16,2,'SELECT+START: OPEN ROM MENU'),(20,4,'383 ARCADE - NEXYS VIDEO')]):
 addr(0x2000+row*32+col);emit(0xa2,0);label('text'+str(i));emit(0xbd,pos&255,pos>>8);branch(0xf0,'end'+str(i));sta(0x2007);emit(0xe8);jump('text'+str(i));label('end'+str(i));b=text.encode()+b'\0';prg[pos-0x8000:pos-0x8000+len(b)]=b;pos+=len(b)
lda(0);sta(0x2005);sta(0x2005);lda(0x0a);sta(0x2001)
label('wait');emit(0x2c,2,0x20);branch(0x10,'wait');lda(1);sta(0x4016);lda(0);sta(0x4016)
read(0x4016);emit(0x29,1,0x85,0);read(0x4016);emit(0x29,1);branch(0xf0,'checka');emit(0xa2,0x16);jump('color')
label('checka');emit(0xa5,0);branch(0xf0,'blue');emit(0xa2,0x1a);jump('color')
label('blue');emit(0xa2,0x02);label('color');addr(0x3f00);emit(0x8a);sta(0x2007);addr(0);lda(0);sta(0x2005);sta(0x2005);jump('wait')
label('interrupt');emit(0x40)
for off,name,rel in fix:
 v=labels[name]
 if rel:
  d=v-(0x8000+off+1);assert -128<=d<128;code[off]=d&255
 else:code[off:off+2]=v.to_bytes(2,'little')
assert len(code)<4096;prg[:len(code)]=code
for off,n in [(0x3ffa,'interrupt'),(0x3ffc,'reset'),(0x3ffe,'interrupt')]:prg[off:off+2]=labels[n].to_bytes(2,'little')
font=bytes(int(v,16) for v in (r/'rtl/menu.hex').read_text().split())[1024:2048];chr=bytearray(8192)
for c in range(128):
 for y in range(8):chr[c*16+y]=int(f'{font[c*8+y]:08b}'[::-1],2)
rom=b'NES\x1a'+bytes([1,1,0,0])+bytes(8)+prg+chr
(r/'firmware/diagnostic.nes').write_bytes(rom)
(r/'firmware/diagnostic.h').write_text('static const unsigned char diagnostic_rom[] = {\n'+','.join(str(b) for b in rom)+'\n};\n')
print('Diagnostic NES ROM:',len(rom),'bytes; code:',len(code))
