from pathlib import Path
import re
r=Path(__file__).resolve().parents[1]
binary=(r/'firmware/firmware.bin').read_bytes();assert len(binary)<240*1024
binary=binary.ljust(256*1024,b'\0')
(r/'rtl/firmware.hex').write_text(''.join(f'{int.from_bytes(binary[i:i+4],"little"):08x}\n' for i in range(0,len(binary),4)))
master=(r/'reference/Nexys-Video-Master.xdc').read_text()
mapping={'clk':'clk','cpu_resetn':'cpu_resetn','btnu':'btnu','btnd':'btnd','btnl':'btnl','btnr':'btnr','btnc':'btnc',
 'sd_cclk':'sd_clk','sd_cd':'sd_cd','sd_cmd':'sd_cmd','sd_d[0]':'sd_dat0','sd_d[1]':'sd_dat1','sd_d[2]':'sd_dat2','sd_d[3]':'sd_dat3','sd_reset':'sd_reset',
 'uart_rx_out':'uart_tx','uart_tx_in':'uart_rx','hdmi_tx_clk_p':'tmds_clk_p','hdmi_tx_clk_n':'tmds_clk_n'}
mapping.update({f'hdmi_tx_{pol}[{i}]':f'tmds_d_{pol}[{i}]' for pol in ['p','n'] for i in range(3)})
mapping.update({n:n for n in ['ac_bclk','ac_lrclk','ac_mclk','ac_dac_sdata','scl','sda']})
mapping.update({f'led[{i}]':f'led[{i}]' for i in range(8)})
mapping.update({f'sw[{i}]':f'sw[{i}]' for i in range(3)})
xdc='# Nexys Video Rev A, xc7a200tsbg484-1; arcade JA canonical map.\n'
found=set()
for line in master.splitlines():
    m=re.search(r'get_ports \{ ([^}]+) \}',line)
    if m and m[1] in mapping and line.startswith('#set_property'):
        xdc+=line[1:].replace('{ '+m[1]+' }','{ '+mapping[m[1]]+' }')+'\n';found.add(m[1])
assert set(mapping)==found,(set(mapping)-found)
for name,pin in [('nes1_latch','AB22'),('nes1_pulse','AB21'),('nes1_data','AB20'),('nes2_latch','Y21'),('nes2_pulse','AA21'),('nes2_data','AA20')]:
    xdc+=f'set_property -dict {{PACKAGE_PIN {pin} IOSTANDARD LVCMOS33}} [get_ports {name}]\n'
xdc+='''set_property PULLUP true [get_ports {nes1_data nes2_data sd_dat0 sd_cd uart_rx}]
create_clock -period 10.000 -name sys_clk [get_ports clk]
set_property CFGBVS VCCO [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
# Input switches and controller data enter explicit synchronizers.
set_false_path -from [get_ports {nes1_data nes2_data btnu btnd btnl btnr btnc sw[*] sd_cd cpu_resetn}]
# SD SPI sampling has >90ns settling at the 5.36MHz transfer rate.
set_input_delay -clock [get_clocks -of_objects [get_pins clocks/mbuf/O]] -max 20 [get_ports sd_dat0]
set_input_delay -clock [get_clocks -of_objects [get_pins clocks/mbuf/O]] -min 0 [get_ports sd_dat0]
# HDMI/frame buffer and asynchronous audio FIFO have independent clocks.
set_clock_groups -asynchronous -group [get_clocks -of_objects [get_pins clocks/mbuf/O]] -group [get_clocks -of_objects [get_pins {clocks/hbuf/O clocks/h5buf/O}]]
# Mailbox control uses two-stage synchronizers; payload held through ack.
set_false_path -to [get_cells -hier -filter {NAME =~ *req_sync_reg[0] || NAME =~ *ack_sync_reg[0] || NAME =~ *calib_sync_reg[0]}]
set_max_delay -datapath_only 20 -from [get_cells -hier -regexp {.*cache/req_(addr|data|write)_reg.*}] -to [get_cells -hier -regexp {.*bridge/(awaddr|wdata|araddr)_reg.*}]
set_max_delay -datapath_only 40 -from [get_cells -hier -regexp {.*bridge/response_reg.*}] -to [get_cells -hier -regexp {.*cache/data_reg.*}]
'''
(r/'rtl/nexys_video.xdc').write_text(xdc)
src=r/'upstream/snestang/src'
files=[src/'65C816/common.sv',src/'spc700/_spc700_package.v',r/'rtl/arcade_iosys.v']
for d in ['65C816','spc700','hdmi2']:
    files += [p for p in sorted((src/d).glob('*')) if p.suffix in ['.v','.sv'] and p not in files and p.name != 'serializer.sv']
for n in ['CEGen.v','SNES.v','cpu.v','dsp.v','smp.v','ppu.v','main.v','swram.v','smc_parser.v','controller_adapter.sv','dual_clk_fifo.v']:
    files.append(src/n)
files += [src/'chip/DSP'/n for n in ['DSP_LHRomMap.v','OBC1.v','SRTC.v']]
files += [src/'iosys'/n for n in ['picorv32.v','simpleuart.v','textdisp.v']]
files += [p for p in sorted((r/'rtl').glob('*')) if p.suffix in ['.v','.sv'] and p not in files and p.name != 'arcade_ddr3_stub.v']
for p in files:assert p.exists(),p
(r/'build/sources.tcl').write_text('set rtl_files [list '+ ' '.join('{'+str(p)+'}' for p in files)+']\n')
(r/'build/sources.prj').write_text(''.join(f'sv work "{p}"\n' for p in files))
print('Firmware binary',len((r/'firmware/firmware.bin').read_bytes()),'bytes;',len(files),'RTL files')
