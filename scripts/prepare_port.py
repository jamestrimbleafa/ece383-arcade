"""Reproducible Nexys overrides for pinned SNESTang v0.9; upstream stays intact."""
from pathlib import Path
import re
root=Path(__file__).resolve().parents[1]
src=root/'upstream/snestang/src'; out=root/'rtl'
def write(name,text): (out/name).write_text(text)

# Portable memories replace Gowin-only primitives; retain cycle latency.
for name in ['ppuoam.v','ppuhoam.v','ppucgram.v']:
    s=(src/name).read_text(); a=s.index('`ifndef VERILATOR'); b=s.index('`else',a); e=s.index('`endif',b)
    s=s[:a]+s[b+len('`else'):e]+s[e+len('`endif'):]
    s=re.sub(r'^.*\$fdisplay.*\n','',s,flags=re.M)
    write(name,s)

s=(src/'iosys/iosys.v').read_text()
s=s.replace('module iosys #','module arcade_iosys #')
s=s.replace('input resetn,','input resetn,\n    input rom_busy, input sd_present,')
a=s.index('localparam FIRMWARE_SIZE'); b=s.index('// picorv32 softcore',a)
s=s[:a]+'''// Firmware is initialized in FPGA block RAM by the bitstream.
wire flash_loaded = 1'b1;
assign flash_spi_cs_n = 1'b1;
assign flash_spi_mosi = 1'b1;
assign flash_spi_clk = 1'b0;
assign flash_spi_wp_n = 1'b1;
assign flash_spi_hold_n = 1'b1;
wire [31:0] spiflash_reg_do = 0;
wire spiflash_reg_wait = 0;
reg [1:0] sd_control = 2'b11; // bit0 CS_n, bit1 slow initialization clock
wire sd_control_sel = mem_valid && mem_addr == 32'h02000028;
always @(posedge clk) begin
    if (!resetn) sd_control <= 2'b11;
    else if (sd_control_sel && mem_wstrb[0]) sd_control <= mem_wdata[1:0];
end
''' + s[b:]
s=s.replace('romload_reg_ctrl_sel || romload_reg_data_sel ||',
    '(romload_reg_ctrl_sel && !rom_busy && rom_cnt == 0) || (romload_reg_data_sel && !rom_busy && rom_cnt == 0) || sd_control_sel ||')
s=s.replace('joystick_reg_sel ? {4\'b0, joy2, 4\'b0, joy1} :', "sd_control_sel ? {29'b0, sd_present, sd_control} :\n        joystick_reg_sel ? {4'b0, joy2, 4'b0, joy1} :")
s=s.replace('assign sd_dat3 = 0;', 'assign sd_dat3 = sd_control[0];')
s=s.replace('.sck(sd_clk),', '.slow(sd_control[1]), .sck(sd_clk),')
s=s.replace('if (romload_reg_data_sel && mem_wstrb)', 'if (romload_reg_data_sel && mem_wstrb && mem_ready)')
s=s.replace('if (romload_reg_ctrl_sel && mem_wstrb)', 'if (romload_reg_ctrl_sel && mem_wstrb && mem_ready)')
s=s.replace('reg [1:0] rom_cnt;', "reg [1:0] rom_cnt = 0;")
s=s.replace('output reg rom_loading,', "output reg rom_loading = 0,")
a=s.index('// SPI flash @'); b=s.index('// Time counter register',a)
s=s[:a]+'''// Direct BRAM firmware and dual-port cartridge save RAM.
assign rv_addr = mem_addr[22:0];
assign rv_wdata = mem_wdata;
assign rv_wstrb = mem_wstrb;
assign ram_rdata = rv_rdata;
assign rv_valid = mem_valid & ram_sel;
assign ram_ready = rv_ready;

'''+s[b:]
a=s.index('reg [1:0] sd_control');b=s.index('// picorv32 softcore',a)
block=s[a:b];s=s[:a]+s[b:]
a=s.index('wire        textdisp_reg_char_sel');s=s[:a]+block+s[a:]
s=s.replace("reg [1:0] rom_cnt = 0;",'')
s=s.replace('wire mem_ready;',"wire mem_ready;\nreg [1:0] rom_cnt = 0;")
write('arcade_iosys.v',s)

# Keep the upstream byte/word SPI protocol, add a <=400kHz startup mode.
s=(src/'iosys/simplespimaster.v').read_text().replace('input resetn,','input resetn, input slow,')
s=s.replace('.i_Clk(clk),', '.slow(slow), .i_Clk(clk),')
write('simplespimaster.v',s)
s=(src/'iosys/spi_master.v').read_text().replace('input        i_Clk,','input slow,\n   input        i_Clk,')
s=s.replace('reg [$clog2(CLKS_PER_HALF_BIT*2)-1:0] r_SPI_Clk_Count;', 'wire [7:0] half_period = slow ? 8\'d32 : CLKS_PER_HALF_BIT;\n  reg [7:0] r_SPI_Clk_Count;')
s=s.replace('== CLKS_PER_HALF_BIT*2-1','== half_period*2-1').replace('== CLKS_PER_HALF_BIT-1','== half_period-1')
write('spi_master.v',s)

# Full 256-line video buffer tolerates DDR cache miss stalls without losing HDMI sync.
s=(src/'snes2hdmi.v').read_text()
s=s.replace('localparam BUF_WIDTH = 5;', 'localparam BUF_WIDTH = 8;')
a=s.index('    reg sync_done'); b=s.index('    // BRAM port A',a)
s=s[:a]+"    always @* pause_snes_for_frame_sync = 1'b0;\n\n"+s[b:]
s=s.replace('    reg active;\n','') # duplicate upstream declaration
s=s.replace('ELVDS_OBUF','OBUFDS').replace('.I({clk_pixel, tmds})','.I({tmdsClk, tmds})')
s=s.replace('.wrst_n(1\'b1)', '.wrst_n(resetn)').replace('.rrst_n(1\'b1)', '.rrst_n(resetn)')
s=s.replace('wire audio_full, audio_empty;', 'wire audio_full, audio_empty;\n    assign audio_en = !audio_full;')
from audio_support import patch_hdmi
write('snes2hdmi.v',patch_hdmi(s))

# Convert Gowin INIT words (low byte at low address) into a portable BRAM image.
s=(src/'iosys/gowin_dpb_menu.v').read_text()
words=re.findall(r'INIT_RAM_([0-9A-F]+) = 256\'h([0-9A-Fa-f]+)',s)
data=bytearray(2048)
for index,value in words:
    off=int(index,16)*32; data[off:off+32]=int(value,16).to_bytes(32,'little')
(out/'menu.hex').write_text(''.join(f'{b:02x}\n' for b in data))
write('gowin_dpb_menu.v','''// Portable replacement, same port contract and 1-cycle latency.
module gowin_dpb_menu(input clka,reseta,ocea,cea,wrea,clkb,resetb,oceb,ceb,wreb,
 input [10:0] ada,adb, input [7:0] dina,dinb, output reg [7:0] douta,doutb);
 (* ram_style="block" *) reg [7:0] mem[0:2047];
 initial $readmemh("menu.hex",mem);
 always @(posedge clka) if(cea) begin douta<=mem[ada]; if(wrea) mem[ada]<=dina; end
 always @(posedge clkb) if(ceb) begin doutb<=mem[adb]; if(wreb) mem[adb]<=dinb; end
endmodule
''')

# Correct the upstream Xilinx serializer's reversed output assignment.
s=(src/'hdmi2/serializer.sv').read_text()
s=s.replace("assign tmds_plus_clock = '{tmds_clock, tmds[2], tmds[1], tmds[0]};",
 "assign {tmds_clock,tmds} = {tmds_plus_clock[3],tmds_plus_clock[2],tmds_plus_clock[1],tmds_plus_clock[0]};")
write('serializer.sv',s)

# Cartridge cache misses require a complete core-clock pause. The upstream
# ENABLE input intentionally leaves some graphics/timing machinery running.
# Keep only the external-memory input registers on the free-running clock so
# their data can settle before the core clock resumes.
s=(src/'main.v').read_text().replace('module main (','module main_gated (',1)
s=s.replace('input             RESET_N,','input             MEMCLK,\n\tinput             RESET_N,',1)
s=s.replace('SNES SNES','SNES_gated SNES',1)
s=s.replace('.MCLK(MCLK), .RST_N(RESET_N)', '.MCLK(MCLK), .MEMCLK(MEMCLK), .RST_N(RESET_N)',1)
assert 'input             MEMCLK' in s and '.MEMCLK(MEMCLK)' in s
write('main_gated.sv',s)
s=(src/'SNES.v').read_text().replace('module SNES(', 'module SNES_gated(',1)
s=s.replace('input MCLK,', 'input MEMCLK,\n    input MCLK,',1)
old='always @(posedge MCLK) begin \n    INT_RAMSEL_N_buf'
assert old in s
s=s.replace(old,'always @(posedge MEMCLK) begin \n    INT_RAMSEL_N_buf',1)
write('SNES_gated.sv',s)
