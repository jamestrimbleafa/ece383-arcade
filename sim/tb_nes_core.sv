`timescale 1ns/1ps
module tb_nes_core;
 reg mclk=0;always #5 mclk=~mclk;
 reg resetn=0,loading=0,loader_do_valid=0;
 reg [7:0] loader_do=0;
 wire rom_busy;wire [1:0] calib_sync=3;
 reg [11:0] joy1=0,joy2=0;wire overlay=0;
reg loading_r=0,loaded=0;reg [63:0] mapper_flags=0;
wire [21:0] loader_addr;wire [7:0] loader_data;wire loader_write,loader_done,loader_fail;wire [63:0] loader_flags;
always @(posedge mclk)begin
 loading_r<=loading;
 if(!resetn || loading)loaded<=0;
 else if(loading_r)loaded<=loader_done && !loader_fail;
 if(loader_done)mapper_flags<=loader_flags;
end
GameLoader loader(.clk(mclk),.reset(!resetn || (loading && !loading_r)),.downloading(loading),
 .filetype(8'b10),.is_bios(1'b0),.invert_mirroring(1'b0),.indata(loader_do),.indata_clk(loader_do_valid),
 .mem_addr(loader_addr),.mem_data(loader_data),.mem_write(loader_write),.bios_download(),
 .mapper_flags(loader_flags),.busy(),.done(loader_done),.error(loader_fail),.rom_loaded());
wire [21:0] cpu_addr,ppu_addr;wire cpu_read,ppu_read,cpu_write,ppu_write;
wire [7:0] cpu_din,ppu_din,cpu_dout,ppu_dout;
wire mem_req,mem_write,mem_ack;wire [23:0] mem_addr;wire [31:0] mem_data;wire [127:0] mem_response;
wire rom_stall;
wire core_enable=loaded && !rom_stall && calib_sync[1];
wire core_clk;
reg allow_clock=1;always @(negedge mclk)allow_clock<=!loaded || !rom_stall;assign core_clk=mclk && allow_clock;
nes_memory memory(.clk(mclk),.resetn(resetn),.loading(loading),.loaded(loaded),.core_enable(core_enable),.chr_ram(mapper_flags[15]),
 .cpu_addr(cpu_addr),.ppu_addr(ppu_addr),.cpu_read(cpu_read),.ppu_read(ppu_read),.cpu_write(cpu_write),.ppu_write(ppu_write),
 .cpu_din(cpu_dout),.ppu_din(ppu_dout),.cpu_dout(cpu_din),.ppu_dout(ppu_din),
 .loader_write(loader_write),.loader_addr(loader_addr),.loader_data(loader_data),.busy(rom_busy),.stall(rom_stall),
 .req(mem_req),.req_write(mem_write),.req_addr(mem_addr),.req_data(mem_data),.ack(mem_ack),.response(mem_response));
wire [5:0] color;wire [15:0] sample;wire [8:0] scanline,cycle;
wire [2:0] joypad_out;wire [1:0] joypad_clock;
reg [7:0] joy_bits1=8'hff,joy_bits2=8'hff;reg [1:0] last_joy_clock=0;
always @(posedge mclk)begin
 if(joypad_out[0])begin
   joy_bits1<=overlay ? 8'b0 : {joy1[7:2],joy1[0],joy1[8]};
   joy_bits2<=overlay ? 8'b0 : {joy2[7:2],joy2[0],joy2[8]};
 end else begin
   if(!joypad_clock[0] && last_joy_clock[0])joy_bits1<={1'b1,joy_bits1[7:1]};
   if(!joypad_clock[1] && last_joy_clock[1])joy_bits2<={1'b1,joy_bits2[7:1]};
 end
 last_joy_clock<=joypad_clock;
end
NES nes(.clk(core_clk),.reset_nes(!resetn || !loaded),.cold_reset(1'b0),.sys_type(2'b0),.nes_div(),
 .mapper_flags(mapper_flags),.sample(sample),.color(color),.joypad_out(joypad_out),.joypad_clock(joypad_clock),
 .joypad1_data({4'b0,joy_bits1[0]}),.joypad2_data({4'b0,joy_bits2[0]}),
 .fds_busy(1'b0),.fds_eject(1'b0),.diskside_req(),.diskside(2'b0),.audio_channels(5'b11111),
 .cpumem_addr(cpu_addr),.cpumem_read(cpu_read),.cpumem_write(cpu_write),.cpumem_din(cpu_din),.cpumem_dout(cpu_dout),
 .ppumem_addr(ppu_addr),.ppumem_read(ppu_read),.ppumem_write(ppu_write),.ppumem_din(ppu_din),.ppumem_dout(ppu_dout),
 .bram_addr(),.bram_din(8'b0),.bram_dout(),.bram_write(),.bram_override(),
 .cycle(cycle),.scanline(scanline),.int_audio(1'b1),.ext_audio(mapper_flags[7:0]==19 || mapper_flags[7:0]==24 || mapper_flags[7:0]==26),
 .apu_ce(),.gg(1'b0),.gg_code(129'b0),.gg_avail(),.gg_reset(1'b0),.emphasis(),.save_written());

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
