from pathlib import Path
import re
r=Path(__file__).resolve().parents[1]
s=(r/'upstream/snestang/src/snestang_top.v').read_text()
# Retain the original main-core named-port wiring and signal declarations.
a=s.index('wire [23:0] ROM_ADDR;');b=s.index('wire BLEND',a)
decl=s[a:b]
decl=decl.replace('assign      ROM_Q = (ROM_WORD || ~ROM_ADDR[0]) ? cpu_port0 : { cpu_port0[7:0], cpu_port0[15:8] };','')
decl=re.sub(r'wire  \[7:0\] WRAM_SD_Q[^;]+;', '', decl)
decl=decl.replace('wire  [7:0] BSRAM_Q = bsram_dout;', 'wire [7:0] BSRAM_Q;')
decl=re.sub(r'wire  \[7:0\] ARAM_Q[^;]+;', 'wire [7:0] ARAM_Q;',decl)
a=s.index('main #(');b=s.index('\n);',a)+3
core=s[a:b].replace('.USE_DSPn(USE_DSPn), .USE_GSU(USE_GSU)', '.USE_DSPn(0), .USE_GSU(0)')
core=core.replace('main #(', 'main_gated #(',1)
core=core.replace('.MCLK(mclk)', '.MCLK(core_clk), .MEMCLK(mclk)',1)
core=core.replace('.ENABLE(enable)', '.ENABLE(loaded && calib_sync[1])',1)
core=core.replace('.WRAM_Q(WRAM_SD_Q)', '.WRAM_Q(WRAM_Q)')
core=core.replace('.BLEND(BLEND), .PAL(PAL)', '.BLEND(1\'b0), .PAL(1\'b0)')
core=core.replace('.DIS_SHORTLINE()', '.DIS_SHORTLINE(1\'b0)').replace('.EXT_RTC()', '.EXT_RTC(65\'b0)')
core=core.replace('.SPC_MODE()', '.SPC_MODE(1\'b0)').replace('.IO_ADDR()', '.IO_ADDR(17\'b0)').replace('.IO_DAT()', '.IO_DAT(16\'b0)').replace('.IO_WR()', '.IO_WR(1\'b0)')
core=core.replace('.JOY2_P6_in()', '.JOY2_P6_in(1\'b1)')
for name,width in [('dbg_sel',8),('dbg_reg',8),('dbg_reg_wr',1),('dbg_dat_in',8)]:
    core=core.replace('('+name+')',"("+str(width)+"'b0)")
core=core.replace('.DBG_DAT_OUT(dbg_dat_out)', '.DBG_DAT_OUT()').replace('.DBG_BREAK(dbg_break)', '.DBG_BREAK()')
top='''// Nexys Video standalone SNESTang port. GPL-3.0; see upstream license.
module snes_arcade_top(
 input clk,cpu_resetn, input nes1_data,nes2_data,
 output nes1_latch,nes1_pulse,nes2_latch,nes2_pulse,
 input btnu,btnd,btnl,btnr,btnc,input [2:0] sw,
 input sd_cd,sd_dat0,output sd_clk,sd_cmd,sd_dat1,sd_dat2,sd_dat3,sd_reset,
 input uart_rx,output uart_tx, output [7:0] led,
 output tmds_clk_p,tmds_clk_n,output [2:0] tmds_d_p,tmds_d_n,
 input ac_bclk,ac_lrclk,output ac_mclk,ac_dac_sdata,inout scl,sda,
 output [14:0] ddr3_addr,output [2:0] ddr3_ba,
 output ddr3_cas_n,ddr3_ck_n,ddr3_ck_p,ddr3_cke,ddr3_ras_n,ddr3_reset_n,ddr3_we_n,
 inout [15:0] ddr3_dq,inout [1:0] ddr3_dqs_n,ddr3_dqs_p,
 output [1:0] ddr3_dm,output ddr3_odt);
wire sys100,ref200,mclk,hclk,hclk5,locked;
arcade_clocks clocks(.*,.resetn(cpu_resetn));
(* ASYNC_REG="TRUE" *) reg [2:0] rst_pipe=0;
always @(posedge mclk or negedge locked)
 if(!locked)rst_pipe<=0;else rst_pipe<={rst_pipe[1:0],1'b1};
wire resetn=rst_pipe[2];
assign sd_reset=0;
(* ASYNC_REG="TRUE" *) reg [8:0] inputs_meta=0,inputs_sync=0;
always @(posedge mclk)begin inputs_meta<={sd_cd,sw,btnc,btnr,btnl,btnd,btnu};inputs_sync<=inputs_meta;end
wire [11:0] joy1_raw,joy2;
nes_input nes1(.clk(mclk),.resetn(resetn),.data(nes1_data),.latch(nes1_latch),.pulse(nes1_pulse),.buttons(joy1_raw));
nes_input nes2(.clk(mclk),.resetn(resetn),.data(nes2_data),.latch(nes2_latch),.pulse(nes2_pulse),.buttons(joy2));
wire [11:0] board_buttons={3'b0,(inputs_sync[4] && inputs_sync[7:6]==0),inputs_sync[3:0],
 (inputs_sync[4] && inputs_sync[7:6]==2), (inputs_sync[4] && inputs_sync[7:6]==3),1'b0,
 (inputs_sync[4] && inputs_sync[7:6]==1)};
wire [11:0] joy1=joy1_raw|board_buttons;
wire snes_joy_strb,snes_joy1_clk,snes_joy2_clk;
wire [1:0] snes_joy1_di,snes_joy2_di;
controller_adapter joy1_adapter(.clk(mclk),.snes_buttons({4'b0,joy1}),.snes_joy_strb(snes_joy_strb),.snes_joy_clk(snes_joy1_clk),.snes_joy_di(snes_joy1_di[0]));
controller_adapter joy2_adapter(.clk(mclk),.snes_buttons({4'b0,joy2}),.snes_joy_strb(snes_joy_strb),.snes_joy_clk(snes_joy2_clk),.snes_joy_di(snes_joy2_di[0]));
assign snes_joy1_di[1]=1;assign snes_joy2_di[1]=1;
wire overlay,loading,loader_do_valid,header_finished;
wire [7:0] overlay_x,overlay_y,loader_do;
wire [14:0] overlay_color;
wire rv_valid,rv_ready; wire [22:0] rv_addr;wire [31:0] rv_wdata,rv_rdata;wire [3:0] rv_wstrb;
wire rom_busy,calibrated;
arcade_iosys #(.CORE_ID(2),.FREQ(21428571)) iosys(
 .clk(mclk),.hclk(hclk),.resetn(resetn),.rom_busy(rom_busy),.sd_present(!inputs_sync[8]),
 .overlay(overlay),.overlay_x(overlay_x),.overlay_y(overlay_y),.overlay_color(overlay_color),
 .joy1(joy1),.joy2(joy2),.rom_loading(loading),.rom_do(loader_do),.rom_do_valid(loader_do_valid),
 .rv_valid(rv_valid),.rv_ready(rv_ready),.rv_addr(rv_addr),.rv_wdata(rv_wdata),.rv_wstrb(rv_wstrb),.rv_rdata(rv_rdata),
 .ram_busy(1'b0),.flash_spi_miso(1'b1),.uart_rx(uart_rx),.uart_tx(uart_tx),
 .sd_clk(sd_clk),.sd_cmd(sd_cmd),.sd_dat0(sd_dat0),.sd_dat1(sd_dat1),.sd_dat2(sd_dat2),.sd_dat3(sd_dat3));
wire [7:0] rom_type;wire [23:0] rom_mask,ram_mask;wire [3:0] rom_size,ram_size;
reg loading_r=0,loaded=0;
reg [23:0] loader_addr=0;
reg [31:0] load_word=0;
reg cart_wr=0;
reg [23:0] cart_wr_addr;
smc_parser parser(.clk(mclk),.resetn(resetn && !(loading && !loading_r)),.rom_d(loader_do),.rom_strb(loader_do_valid),
 .rom_type(rom_type),.rom_mask(rom_mask),.ram_mask(ram_mask),.rom_size(rom_size),.ram_size(ram_size),.header_finished(header_finished));
always @(posedge mclk) begin
 loading_r<=loading;cart_wr<=0;
 if(!resetn)begin loaded<=0;loader_addr<=0;end
 else begin
   if(loading && !loading_r)begin loaded<=0;loader_addr<=0;end
   if(loading && loader_do_valid && header_finished)begin
     load_word[loader_addr[1:0]*8+:8]<=loader_do;
     loader_addr<=loader_addr+1;
     if(loader_addr[1:0]==3)begin cart_wr<=1;cart_wr_addr<={loader_addr[23:2],2'b0};end
   end
   if(!loading && loading_r)loaded<=1;
 end
end
wire mem_req,mem_ack,mem_write,cache_busy,rom_stall;
wire [23:0] mem_addr;wire [31:0] mem_data;wire [127:0] mem_response;
assign rom_busy=cache_busy|cart_wr;
(* ASYNC_REG="TRUE" *) reg [1:0] calib_sync=0;
always @(posedge mclk) calib_sync<={calib_sync[0],calibrated};
wire enable=loaded && !rom_stall && calib_sync[1];
// Pause every SNES state machine together; upstream ENABLE alone leaves
// sprite and clock-phase machinery running. Memory input registers stay on mclk.
wire core_clk;
BUFGCE core_clock_buffer(.I(mclk),
 .CE(!loaded || loading || !calib_sync[1] || !rom_stall), .O(core_clk));
wire refresh,sysclkf_ce,sysclkr_ce,DOT_CLK_CE,dotclk,hblankn,vblankn;
wire [14:0] rgb_out;wire [8:0] x_out,y_out;wire [15:0] audio_l,audio_r;wire audio_ready,audio_en;
'''+decl+core+'''
cart_cache cache(.clk(mclk),.resetn(resetn),.loading(loading),.loaded(loaded),
 .rom_addr(ROM_ADDR),.rom_select(!ROM_CE_N),.rom_word(ROM_WORD),.rom_data(ROM_Q),.stall(rom_stall),
 .wr_valid(cart_wr),.wr_addr(cart_wr_addr),.wr_data(load_word),.busy(cache_busy),
 .req(mem_req),.req_write(mem_write),.req_addr(mem_addr),.req_data(mem_data),.ack(mem_ack),.response(mem_response));
arcade_ram #(.AW(17)) wram(.clk(mclk),.addr(WRAM_ADDR),.din(WRAM_D),.we(!WRAM_CE_N && !WRAM_WE_N && enable),.dout(WRAM_Q));
arcade_ram #(.AW(16)) aram(.clk(mclk),.addr(ARAM_ADDR),.din(ARAM_D),.we(!ARAM_CE_N && !ARAM_WE_N && enable),.dout(ARAM_Q));
arcade_ram #(.AW(15)) vram1(.clk(mclk),.addr(VRAM1_ADDR[14:0]),.din(VRAM1_D),.we(!VRAM1_WE_N && enable),.dout(VRAM1_Q));
arcade_ram #(.AW(15)) vram2(.clk(mclk),.addr(VRAM2_ADDR[14:0]),.din(VRAM2_D),.we(!VRAM2_WE_N && enable),.dout(VRAM2_Q));
firmware_ram firmware(.clk(mclk),.resetn(resetn),.valid(rv_valid),.ready(rv_ready),.addr(rv_addr),.wdata(rv_wdata),.wstrb(rv_wstrb),.rdata(rv_rdata),
 .save_addr(BSRAM_ADDR[16:0]),.save_din(BSRAM_D),.save_we(!BSRAM_CE_N && !BSRAM_WE_N && enable),.save_dout(BSRAM_Q));
wire [15:0] pcm_l,pcm_r;
wire codec_ready,codec_fault;
(* ASYNC_REG="TRUE" *) reg [2:0] audio_reset_pipe=0;
always @(posedge sys100 or negedge locked)
 if(!locked)audio_reset_pipe<=0;else audio_reset_pipe<={audio_reset_pipe[1:0],1'b1};
arcade_audio #(.RATE_32K(1)) audio_out(.clk(sys100),.pcm_clk(hclk),.resetn(audio_reset_pipe[2]),
 .hdmi_select(sw[0]),.pcm_l(pcm_l),.pcm_r(pcm_r),.ac_bclk(ac_bclk),.ac_lrclk(ac_lrclk),
 .ac_dac_sdata(ac_dac_sdata),.scl(scl),.sda(sda),.ready(codec_ready),.fault(codec_fault));
snes2hdmi video(.hdmi_select(sw[0]),.pcm_l(pcm_l),.pcm_r(pcm_r),.clk(mclk),.resetn(resetn),.snes_refresh(refresh),.pause_snes_for_frame_sync(),
 .dotclk(dotclk),.hblank(!hblankn),.vblank(!vblankn),.rgb5(rgb_out),.xs(x_out),.ys(y_out),
 .overlay(overlay),.overlay_x(overlay_x),.overlay_y(overlay_y),.overlay_color(overlay_color),
 .audio_l(audio_l),.audio_r(audio_r),.audio_ready(audio_ready && enable),.audio_en(audio_en),
 .clk_pixel(hclk),.clk_5x_pixel(hclk5),.locked(locked),
 .tmds_clk_p(tmds_clk_p),.tmds_clk_n(tmds_clk_n),.tmds_d_p(tmds_d_p),.tmds_d_n(tmds_d_n));
wire ui_clk,ui_rst,axi_error;
wire [28:0] awaddr,araddr;wire [31:0] wdata,rdata;
wire awvalid,awready,wvalid,wready,bvalid,bready,arvalid,arready,rvalid,rready,rlast;
wire [1:0] bresp,rresp;
cart_axi bridge(.clk(ui_clk),.resetn(!ui_rst),.calibrated(calibrated),
 .req(mem_req),.req_write(mem_write),.req_addr(mem_addr),.req_data(mem_data),.ack(mem_ack),.response(mem_response),.error(axi_error),
 .awaddr(awaddr),.awvalid(awvalid),.awready(awready),.wdata(wdata),.wvalid(wvalid),.wready(wready),
 .bvalid(bvalid),.bready(bready),.bresp(bresp),.araddr(araddr),.arvalid(arvalid),.arready(arready),
 .rdata(rdata),.rvalid(rvalid),.rready(rready),.rresp(rresp),.rlast(rlast));
assign led={axi_error,rom_stall,loaded,loading,overlay,!inputs_sync[8],calibrated,locked};
'''
veo=(r/'build/project/snes_arcade.gen/sources_1/ip/arcade_ddr3/arcade_ddr3.veo').read_text()
a=veo.index('  arcade_ddr3 u_arcade_ddr3');b=veo.index('    );',a)+7
inst=veo[a:b]
mapping={'init_calib_complete':'calibrated','ui_clk_sync_rst':'ui_rst','aresetn':'!ui_rst','sys_clk_i':'sys100','clk_ref_i':'ref200','sys_rst':'locked && cpu_resetn'}
for n in ['app_sr_req','app_ref_req','app_zq_req']: mapping[n]="1'b0"
for n in ['ui_addn_clk_0','ui_addn_clk_1','ui_addn_clk_2','ui_addn_clk_3','ui_addn_clk_4','mmcm_locked','app_sr_active','app_ref_ack','app_zq_ack']: mapping[n]=''
for prefix in ['aw','ar']:
    for suffix,val in [('id',"2'b0"),('len',"8'd0" if prefix=='aw' else "8'd3"),('size',"3'd2"),('burst',"2'b01"),('lock',"1'b0"),('cache',"4'b0011"),('prot',"3'b0"),('qos',"4'b0")]:mapping['s_axi_'+prefix+suffix]=val
for n in ['awaddr','awvalid','awready','wdata','wvalid','wready','bvalid','bready','bresp','araddr','arvalid','arready','rdata','rvalid','rready','rresp','rlast']:mapping['s_axi_'+n]=n
mapping.update({'s_axi_wstrb':"4'b1111",'s_axi_wlast':"1'b1",'s_axi_bid':'','s_axi_rid':''})
for n,v in mapping.items():inst=re.sub(r'(\.'+n+r'\s*\()[^)]*\)',lambda m:m[1]+v+')',inst)
top+=inst+'\nendmodule\n'
(r/'rtl/snes_arcade_top.sv').write_text(top)
