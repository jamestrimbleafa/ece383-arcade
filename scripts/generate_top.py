from pathlib import Path
r=Path(__file__).resolve().parents[1]
s=(r/'reference/snes_board_template.sv').read_text()
prefix=s[:s.index('wire snes_joy_strb')].replace('snes_arcade_top','nes_arcade_top').replace('SNESTang','NEStang')
tail=s[s.index('wire ui_clk,ui_rst,axi_error;'):].replace('assign led={axi_error,rom_stall,loaded,loading,overlay,!inputs_sync[8],calibrated,locked};','assign led={axi_error|loader_fail,rom_stall,loaded,loading,overlay,!inputs_sync[8],calibrated,locked};')
body='''
wire overlay,loading,loader_do_valid,rom_busy;
wire [7:0] loader_do;
wire [10:0] overlay_x;wire [9:0] overlay_y;wire [15:0] overlay_color;
wire rv_valid,rv_ready;wire [22:0] rv_addr;wire [31:0] rv_wdata,rv_rdata;wire [3:0] rv_wstrb;
wire calibrated;(* ASYNC_REG="TRUE" *) reg [1:0] calib_sync=0;
always @(posedge mclk)calib_sync<={calib_sync[0],calibrated};
arcade_iosys #(.CORE_ID(1),.FREQ(21428571),.COLOR_LOGO(15'b01100_00000_01000)) iosys(
 .clk(mclk),.hclk(hclk),.resetn(resetn),.rom_busy(rom_busy || !calib_sync[1]),.sd_present(!inputs_sync[8]),
 .overlay(overlay),.overlay_x(overlay_x),.overlay_y(overlay_y),.overlay_color(overlay_color),
 .joy1(joy1),.joy2(joy2),.rom_loading(loading),.rom_do(loader_do),.rom_do_valid(loader_do_valid),
 .rv_valid(rv_valid),.rv_ready(rv_ready),.rv_addr(rv_addr),.rv_wdata(rv_wdata),.rv_wstrb(rv_wstrb),.rv_rdata(rv_rdata),
 .ram_busy(1'b0),.flash_spi_miso(1'b1),.uart_rx(uart_rx),.uart_tx(uart_tx),
 .sd_clk(sd_clk),.sd_cmd(sd_cmd),.sd_dat0(sd_dat0),.sd_dat1(sd_dat1),.sd_dat2(sd_dat2),.sd_dat3(sd_dat3));
firmware_ram firmware(.clk(mclk),.resetn(resetn),.valid(rv_valid),.ready(rv_ready),.addr(rv_addr),.wdata(rv_wdata),.wstrb(rv_wstrb),.rdata(rv_rdata),
 .save_addr(17'b0),.save_din(8'b0),.save_we(1'b0),.save_dout());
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
BUFGCE #(.SIM_DEVICE("7SERIES")) core_clock_buffer(.I(mclk),.CE(!loaded || !rom_stall),.O(core_clk));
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
wire [15:0] pcm_l,pcm_r;
wire codec_ready,codec_fault;
(* ASYNC_REG="TRUE" *) reg [2:0] audio_reset_pipe=0;
always @(posedge sys100 or negedge locked)
 if(!locked)audio_reset_pipe<=0;else audio_reset_pipe<={audio_reset_pipe[1:0],1'b1};
arcade_audio #(.RATE_32K(0)) audio_out(.clk(sys100),.pcm_clk(hclk),.resetn(audio_reset_pipe[2]),
 .hdmi_select(sw[0]),.pcm_l(pcm_l),.pcm_r(pcm_r),.ac_bclk(ac_bclk),.ac_lrclk(ac_lrclk),
 .ac_dac_sdata(ac_dac_sdata),.scl(scl),.sda(sda),.ready(codec_ready),.fault(codec_fault));
nes2hdmi video(.hdmi_select(sw[0]),.pcm_l(pcm_l),.pcm_r(pcm_r),.clk(mclk),.resetn(resetn),.color(color),.cycle(cycle),.scanline(scanline),.sample(sample>>1),.aspect_8x7(1'b1),
 .overlay(overlay),.overlay_x(overlay_x),.overlay_y(overlay_y),.overlay_color(overlay_color),
 .clk_pixel(hclk),.clk_5x_pixel(hclk5),.tmds_clk_p(tmds_clk_p),.tmds_clk_n(tmds_clk_n),.tmds_d_p(tmds_d_p),.tmds_d_n(tmds_d_n));
'''
(r/'rtl/nes_arcade_top.sv').write_text(prefix+body+tail)
