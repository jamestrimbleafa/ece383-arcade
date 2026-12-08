from pathlib import Path
r=Path(__file__).resolve().parents[1]
rom=(r/'firmware/diagnostic.nes').read_bytes();(r/'build/diagnostic.hex').write_text(''.join(f'{b:02x}\n' for b in rom))
top=(r/'rtl/nes_arcade_top.sv').read_text();body=top[top.index('reg loading_r=0'):top.index('nes2hdmi video')]
body=body.replace('BUFGCE #(.SIM_DEVICE("7SERIES")) core_clock_buffer(.I(mclk),.CE(!loaded || !rom_stall),.O(core_clk));', 'reg allow_clock=1;always @(negedge mclk)allow_clock<=!loaded || !rom_stall;assign core_clk=mclk && allow_clock;')
bench='''`timescale 1ns/1ps
module tb_nes_core;
 reg mclk=0;always #5 mclk=~mclk;
 reg resetn=0,loading=0,loader_do_valid=0;
 reg [7:0] loader_do=0;
 wire rom_busy;wire [1:0] calib_sync=3;
 reg [11:0] joy1=0,joy2=0;wire overlay=0;
'''+body+'''
 reg ack=0;reg [127:0] response=0;
 assign mem_ack=ack;assign mem_response=response;
 reg [7:0] ddr[0:4194303];
 integer requests=0,wait_cycles=0;
 always @(posedge mclk)begin
  if(mem_req!=ack)begin
   if(wait_cycles==(requests*13+3)%32)begin
    if(mem_write)begin
     for(integer j=0;j<4;j=j+1)ddr[mem_addr+j]<=mem_data[j*8+:8];
    end else for(integer j=0;j<16;j=j+1)response[j*8+:8]<=ddr[mem_addr+j];
    ack<=mem_req;requests<=requests+1;wait_cycles<=0;
   end else wait_cycles<=wait_cycles+1;
  end
 end
 reg [7:0] rom[0:4194319];
 integer rom_size=24592,game_frames=0;string rom_file="diagnostic.hex";
 initial begin
  void'($value$plusargs("ROM=%s",rom_file));void'($value$plusargs("SIZE=%d",rom_size));
  void'($value$plusargs("FRAMES=%d",game_frames));$readmemh(rom_file,rom,0,rom_size-1);
 end
 initial begin
  repeat(10)@(negedge mclk);resetn=1;
  wait(!rom_busy);@(negedge mclk);loading=1;repeat(4)@(negedge mclk);
  for(integer i=0;i<rom_size;i=i+4)begin
   wait(!rom_busy);repeat(4)@(negedge mclk);
   for(integer j=0;j<4;j=j+1)begin loader_do=rom[i+j];loader_do_valid=1;@(negedge mclk);end
   loader_do_valid=0;repeat(6)@(negedge mclk);
  end
  wait(!rom_busy);repeat(8)@(negedge mclk);loading=0;
 end
 reg [8:0] last_cycle=0,last_scan=0;
 integer frames=0,white=0,blue=0,green=0,red=0;
 reg [5:0] pixels[0:61439];
 always @(posedge mclk)begin
  last_cycle<=cycle;last_scan<=scanline;
  if(loaded && (cycle!=last_cycle || scanline!=last_scan))begin
   if(scanline<240 && cycle<256)begin
    pixels[scanline*256+cycle]<=color;
    if(color==6'h30)white<=white+1;
    if(color==6'h02)blue<=blue+1;
    if(color==6'h1a)green<=green+1;
    if(color==6'h16)red<=red+1;
   end
   if(scanline==0 && last_scan!=0)begin
    frames<=frames+1;
    $display("FRAME=%0d white=%0d blue=%0d green=%0d red=%0d CPU=%h requests=%0d",frames,white,blue,green,red,nes.cpu.A,requests);
    if(game_frames>0 && frames==game_frames)begin
     $writememh("game_frame.hex",pixels);$display("Completed game frames with DDR cache stalls");$finish;
    end
    if(game_frames==0 && frames==10)begin
     if(white<500 || blue<30000)$fatal(1,"Diagnostic did not render");
     $writememh("diagnostic_frame.hex",pixels);joy1<=12'h100;
    end
    if(game_frames==0 && frames==14)begin if(green<30000)$fatal(1,"A did not turn green");joy1<=12'h001;end
    if(game_frames==0 && frames==18)begin if(red<30000)$fatal(1,"B did not turn red");$display("PASS diagnostic and A/B through variable DDR delays");$finish;end
    white<=0;blue<=0;green<=0;red<=0;
   end
  end
 end
 initial begin #2000000000;$fatal(1,"Timeout");end
endmodule
'''
(r/'sim/tb_nes_core.sv').write_text(bench)
files=[f for f in (r/'build/sources.f').read_text().splitlines() if '/hdmi2/' not in f and '/iosys/' not in f and Path(f).name not in ['arcade_clocks.sv','arcade_iosys.v','arcade_ram.sv','cart_axi.sv','gowin_dpb_menu.v','nes2hdmi.sv','nes_arcade_top.sv','serializer.sv','simplespimaster.v','spi_master.v','nes_input.sv']]
files.append(str(r/'sim/tb_nes_core.sv'));(r/'build/core_sources.f').write_text('\n'.join(files)+'\n')
