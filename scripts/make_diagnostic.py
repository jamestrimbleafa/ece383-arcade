"""Original, redistributable 32KB LoROM to exercise actual SNES CPU/PPU/joy IO.
Generated code/data is CC0. Font comes from GPL-3.0 SNESTang menu font.
"""
from pathlib import Path
r=Path(__file__).resolve().parents[1]; code=bytearray(); labels={}; fix=[]
def emit(*b):code.extend(b)
def label(n):labels[n]=0x8000+len(code)
def branch(op,n):emit(op,0);fix.append((len(code)-1,n,'rel'))
def jump(n):emit(0x4c,0,0);fix.append((len(code)-2,n,'abs'))
def lda(n):emit(0xa9,n)
def sta(a):emit(0x8d,a&255,a>>8)
def stz(a):emit(0x9c,a&255,a>>8)
def ldx(n):emit(0xa2,n&255,n>>8)
def cpx(n):emit(0xe0,n&255,n>>8)
def read(a):emit(0xad,a&255,a>>8)
def vaddr(a):lda(a&255);sta(0x2116);lda(a>>8);sta(0x2117)
label('reset');emit(0x78,0x18,0xfb,0xc2,0x10,0xe2,0x20);ldx(0x1fff);emit(0x9a)
stz(0x4200);stz(0x420c);lda(0x80);sta(0x2100);stz(0x2105);stz(0x2107)
lda(1);sta(0x210b);sta(0x212c);stz(0x212d);stz(0x2130);stz(0x2131)
for a in [0x210d,0x210e]:stz(a);stz(a)
stz(0x2121)
for val in [0,0x40,0xff,0x7f,0xff,0x7f,0xff,0x7f]:lda(val);sta(0x2122)
lda(0x80);sta(0x2115);vaddr(0x1000);ldx(0)
label('font');emit(0xbd,0x00,0x90);sta(0x2118);stz(0x2119);emit(0xe8);cpx(1024);branch(0xd0,'font')
vaddr(0);ldx(1024);label('clear');stz(0x2118);stz(0x2119);emit(0xca);branch(0xd0,'clear')
strings=[(8,3,'SNES HARDWARE DIAGNOSTIC'),(11,4,'65C816 + PPU RUNNING'),
 (14,3,'NES A/B: GREEN / RED'),(17,1,'SELECT+START: OPEN ROM MENU'),(21,4,'383 ARCADE - NEXYS VIDEO')]
rom=bytearray(32768);pos=0x9400
for i,(row,col,text) in enumerate(strings):
    vaddr(row*32+col);ldx(0);label('txt'+str(i));emit(0xbd,pos&255,pos>>8);branch(0xf0,'end'+str(i));sta(0x2118);stz(0x2119);emit(0xe8);jump('txt'+str(i));label('end'+str(i))
    b=text.encode()+b'\0';rom[pos-0x8000:pos-0x8000+len(b)]=b;pos+=len(b)
lda(1);sta(0x4200);lda(15);sta(0x2100)
label('not_vbl');read(0x4212);branch(0x30,'not_vbl')
label('vbl');read(0x4212);branch(0x10,'vbl')
label('joywait');read(0x4212);emit(0x29,1);branch(0xd0,'joywait')
stz(0x2121);read(0x4219);emit(0x29,0x80);branch(0xf0,'checka')
lda(0x1f);sta(0x2122);stz(0x2122);jump('not_vbl')
label('checka');read(0x4218);emit(0x29,0x80);branch(0xf0,'blue')
lda(0xe0);sta(0x2122);lda(3);sta(0x2122);jump('not_vbl')
label('blue');stz(0x2122);lda(0x40);sta(0x2122);jump('not_vbl')
for off,n,kind in fix:
    addr=labels[n]
    if kind=='rel':
        d=addr-(0x8000+off+1);assert -128<=d<128;code[off]=d&255
    else:code[off:off+2]=addr.to_bytes(2,'little')
assert len(code)<0x1000;rom[:len(code)]=code
font=bytes(int(v,16) for v in (r/'rtl/menu.hex').read_text().split())[1024:2048]
rom[0x1000:0x1400]=bytes(int(f'{x:08b}'[::-1],2) for x in font)
rom[0x7fc0:0x7fd5]=b'383 ARCADE DIAGNOSTIC'[:21].ljust(21,b' ')
rom[0x7fd5:0x7fdc]=bytes([0x20,0,5,0,1,0,0])
for off in [0x7fea,0x7fee,0x7ffa,0x7ffc,0x7ffe]:rom[off:off+2]=(0x8000).to_bytes(2,'little')
checksum=(sum(rom)+510)&65535;rom[0x7fdc:0x7fe0]=(checksum^65535).to_bytes(2,'little')+checksum.to_bytes(2,'little')
(r/'firmware/diagnostic.sfc').write_bytes(rom)
(r/'firmware/diagnostic.h').write_text('static const unsigned char diagnostic_rom[32768] = {\n'+','.join(str(v) for v in rom)+'\n};\n')
print('Original diagnostic:',len(code),'bytes of 65C816 code; ROM',len(rom),'bytes')
