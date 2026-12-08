from pathlib import Path
r=Path(__file__).resolve().parents[1];src=r/'upstream/nestang/src'
b=(r/'firmware/firmware.bin').read_bytes();assert len(b)<240*1024;b=b.ljust(256*1024,b'\0')
(r/'rtl/firmware.hex').write_text(''.join(f'{int.from_bytes(b[i:i+4],"little"):08x}\n' for i in range(0,len(b),4)))
files=[r/'rtl/arcade_iosys.v',src/'t65/T65_Pack.v']
files += [src/n for n in ['apu.v','ppu.v','cart.sv','EEPROM_24C0x.sv','dpram.v','game_loader.v']]
for d in ['t65','mappers','hdmi2']:
 files += [p for p in sorted((src/d).glob('*')) if p.suffix in ['.v','.sv'] and p not in files and p.name!='serializer.sv' and not (r/'rtl'/p.name).exists()]
files += [src/'iosys'/n for n in ['picorv32.v','simpleuart.v','textdisp.v']]
files += [p for p in sorted((r/'rtl').glob('*')) if p.suffix in ['.v','.sv'] and p not in files]
for f in files:assert f.exists(),f
(r/'build/sources.tcl').write_text('set rtl_files [list '+' '.join('{'+str(f)+'}' for f in files)+']\n')
(r/'build/sources.f').write_text('\n'.join(str(f) for f in files)+'\n')
print('Firmware bytes',len((r/'firmware/firmware.bin').read_bytes()),'sources',len(files))
