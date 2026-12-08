"""Compile and run the actual embedded firmware with ROM backpressure."""
import os, shutil, subprocess
from pathlib import Path
r=Path(__file__).resolve().parents[1]
w=r/'build/firmware_test';w.mkdir(parents=True,exist_ok=True)
for name,source in [('menu.hex',r/'rtl/menu.hex'),('firmware.hex',r/'rtl/firmware.hex'),('diagnostic.hex',r/'build/diagnostic.hex')]:
 shutil.copyfile(source,w/name)
v=Path(os.environ.get('VIVADO_BIN','/tools/Xilinx/Vivado/2024.2/bin'))
files=[r/'rtl'/n for n in ['arcade_iosys.v','arcade_ram.sv','gowin_dpb_menu.v','simplespimaster.v','spi_master.v']]
files += [r/'upstream/nestang/src/iosys'/n for n in ['picorv32.v','simpleuart.v','textdisp.v']]
files += [r/'sim/tb_firmware.sv']
cmds=[[v/'xvlog','--sv',*files],[v/'xelab','--timescale','1ns/1ps','--mt','2','tb_firmware','-s','firmware_tb'],[v/'xsim','firmware_tb','-runall']]
with (w/'test.log').open('w') as log:
 for cmd in cmds: subprocess.run(cmd,cwd=w,stdout=log,stderr=subprocess.STDOUT,check=True)
assert 'PASS: embedded firmware boots' in (w/'test.log').read_text()
