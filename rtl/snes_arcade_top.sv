// Nexys Video standalone SNESTang port. GPL-3.0; see upstream license.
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
wire [23:0] ROM_ADDR;
wire ROM_CE_N, ROM_OE_N, ROM_WE_N, ROM_WORD;
wire [15:0] ROM_D;
wire [15:0] ROM_Q;


wire [16:0] WRAM_ADDR;
wire        WRAM_CE_N;
wire        WRAM_OE_N;
wire        WRAM_RD_N;
wire        WRAM_WE_N;

wire  [7:0] WRAM_Q;
wire  [7:0] WRAM_D;
wire        wram_rd = ~WRAM_CE_N & ~WRAM_RD_N;
wire        wram_wr = ~WRAM_CE_N & ~WRAM_WE_N;

wire [19:0] BSRAM_ADDR;
wire        BSRAM_CE_N;
wire        BSRAM_OE_N;
wire        BSRAM_WE_N;
wire        BSRAM_RD_N;
wire [7:0] BSRAM_Q;
wire  [7:0] BSRAM_D;

wire [15:0] VRAM1_ADDR;
wire        VRAM1_WE_N;
wire  [7:0] VRAM1_D, VRAM1_Q;
wire [15:0] VRAM2_ADDR;
wire        VRAM2_WE_N;
wire  [7:0] VRAM2_D, VRAM2_Q;
wire        VRAM_OE_N;

wire [15:0] ARAM_ADDR;
wire        ARAM_CE_N;
wire        ARAM_OE_N;
wire        ARAM_WE_N;
wire [15:0] aram_dout;
wire [7:0] ARAM_Q;
wire  [7:0] ARAM_D;
wire        aram_16 = 0;

main_gated #(.USE_DSPn(0), .USE_GSU(0)) main (
    .MCLK(core_clk), .MEMCLK(mclk), .RESET_N(resetn & ~loading), .ENABLE(loaded && calib_sync[1]), 
    .SYSCLKF_CE(sysclkf_ce), .SYSCLKR_CE(sysclkr_ce), .REFRESH(refresh),

    .ROM_TYPE(rom_type), .ROM_MASK(rom_mask), .RAM_MASK(ram_mask),

    .ROM_ADDR(ROM_ADDR), .ROM_D(ROM_D), .ROM_Q(ROM_Q),
    .ROM_CE_N(ROM_CE_N), .ROM_OE_N(ROM_OE_N), .ROM_WE_N(ROM_WE_N),
    .ROM_WORD(ROM_WORD),

    .BSRAM_ADDR(BSRAM_ADDR), .BSRAM_D(BSRAM_D),	.BSRAM_Q(BSRAM_Q),
    .BSRAM_CE_N(BSRAM_CE_N), .BSRAM_OE_N(BSRAM_OE_N), .BSRAM_WE_N(BSRAM_WE_N),
    .BSRAM_RD_N(BSRAM_RD_N),

    .WRAM_ADDR(WRAM_ADDR), .WRAM_D(WRAM_D),	.WRAM_Q(WRAM_Q),
    .WRAM_CE_N(WRAM_CE_N), .WRAM_OE_N(WRAM_OE_N), .WRAM_WE_N(WRAM_WE_N),
    .WRAM_RD_N(WRAM_RD_N),

    .VRAM1_ADDR(VRAM1_ADDR), .VRAM1_DI(VRAM1_Q), .VRAM1_DO(VRAM1_D),
    .VRAM1_WE_N(VRAM1_WE_N), .VRAM2_ADDR(VRAM2_ADDR), .VRAM2_DI(VRAM2_Q),
    .VRAM2_DO(VRAM2_D), .VRAM2_WE_N(VRAM2_WE_N), .VRAM_OE_N(VRAM_OE_N),

    .ARAM_ADDR(ARAM_ADDR), .ARAM_Q(ARAM_Q), .ARAM_D(ARAM_D), 
    .ARAM_CE_N(ARAM_CE_N), .ARAM_OE_N(ARAM_OE_N), .ARAM_WE_N(ARAM_WE_N),

    .BLEND(1'b0), .PAL(1'b0), .HIGH_RES(), .FIELD(), .INTERLACE(), .DIS_SHORTLINE(1'b0),
    .DOTCLK(dotclk), .RGB_OUT(rgb_out), .HBLANKn(hblankn),
    .VBLANKn(vblankn), .X_OUT(x_out), .Y_OUT(y_out),

    .JOY1_DI(overlay?2'b11:snes_joy1_di), .JOY2_DI(overlay?2'b11:snes_joy2_di), .JOY_STRB(snes_joy_strb), 
    .JOY1_CLK(snes_joy1_clk), .JOY2_CLK(snes_joy2_clk), 

    .AUDIO_L(audio_l), .AUDIO_R(audio_r), .AUDIO_READY(audio_ready), .AUDIO_EN(audio_en),

    .JOY1_P6(), .JOY2_P6(), .JOY2_P6_in(1'b1), .DOT_CLK_CE(DOT_CLK_CE), .EXT_RTC(65'b0),
    .SPC_MODE(1'b0), .IO_ADDR(17'b0), .IO_DAT(16'b0), .IO_WR(1'b0), 

    .DBG_SEL(8'b0), .DBG_REG(8'b0), .DBG_REG_WR(1'b0), .DBG_DAT_IN(8'b0), 
    .DBG_DAT_OUT(), .DBG_BREAK()
);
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
  arcade_ddr3 u_arcade_ddr3 (

    // Memory interface ports
    .ddr3_addr                      (ddr3_addr),  // output [14:0]		ddr3_addr
    .ddr3_ba                        (ddr3_ba),  // output [2:0]		ddr3_ba
    .ddr3_cas_n                     (ddr3_cas_n),  // output			ddr3_cas_n
    .ddr3_ck_n                      (ddr3_ck_n),  // output [0:0]		ddr3_ck_n
    .ddr3_ck_p                      (ddr3_ck_p),  // output [0:0]		ddr3_ck_p
    .ddr3_cke                       (ddr3_cke),  // output [0:0]		ddr3_cke
    .ddr3_ras_n                     (ddr3_ras_n),  // output			ddr3_ras_n
    .ddr3_reset_n                   (ddr3_reset_n),  // output			ddr3_reset_n
    .ddr3_we_n                      (ddr3_we_n),  // output			ddr3_we_n
    .ddr3_dq                        (ddr3_dq),  // inout [15:0]		ddr3_dq
    .ddr3_dqs_n                     (ddr3_dqs_n),  // inout [1:0]		ddr3_dqs_n
    .ddr3_dqs_p                     (ddr3_dqs_p),  // inout [1:0]		ddr3_dqs_p
    .init_calib_complete            (calibrated),  // output			init_calib_complete
      
    .ddr3_dm                        (ddr3_dm),  // output [1:0]		ddr3_dm
    .ddr3_odt                       (ddr3_odt),  // output [0:0]		ddr3_odt
    // Application interface ports
    .ui_clk                         (ui_clk),  // output			ui_clk
    .ui_clk_sync_rst                (ui_rst),  // output			ui_clk_sync_rst
    .ui_addn_clk_0                  (),  // output			ui_addn_clk_0
    .ui_addn_clk_1                  (),  // output			ui_addn_clk_1
    .ui_addn_clk_2                  (),  // output			ui_addn_clk_2
    .ui_addn_clk_3                  (),  // output			ui_addn_clk_3
    .ui_addn_clk_4                  (),  // output			ui_addn_clk_4
    .mmcm_locked                    (),  // output			mmcm_locked
    .aresetn                        (!ui_rst),  // input			aresetn
    .app_sr_req                     (1'b0),  // input			app_sr_req
    .app_ref_req                    (1'b0),  // input			app_ref_req
    .app_zq_req                     (1'b0),  // input			app_zq_req
    .app_sr_active                  (),  // output			app_sr_active
    .app_ref_ack                    (),  // output			app_ref_ack
    .app_zq_ack                     (),  // output			app_zq_ack
    // Slave Interface Write Address Ports
    .s_axi_awid                     (2'b0),  // input [1:0]			s_axi_awid
    .s_axi_awaddr                   (awaddr),  // input [28:0]			s_axi_awaddr
    .s_axi_awlen                    (8'd0),  // input [7:0]			s_axi_awlen
    .s_axi_awsize                   (3'd2),  // input [2:0]			s_axi_awsize
    .s_axi_awburst                  (2'b01),  // input [1:0]			s_axi_awburst
    .s_axi_awlock                   (1'b0),  // input [0:0]			s_axi_awlock
    .s_axi_awcache                  (4'b0011),  // input [3:0]			s_axi_awcache
    .s_axi_awprot                   (3'b0),  // input [2:0]			s_axi_awprot
    .s_axi_awqos                    (4'b0),  // input [3:0]			s_axi_awqos
    .s_axi_awvalid                  (awvalid),  // input			s_axi_awvalid
    .s_axi_awready                  (awready),  // output			s_axi_awready
    // Slave Interface Write Data Ports
    .s_axi_wdata                    (wdata),  // input [31:0]			s_axi_wdata
    .s_axi_wstrb                    (4'b1111),  // input [3:0]			s_axi_wstrb
    .s_axi_wlast                    (1'b1),  // input			s_axi_wlast
    .s_axi_wvalid                   (wvalid),  // input			s_axi_wvalid
    .s_axi_wready                   (wready),  // output			s_axi_wready
    // Slave Interface Write Response Ports
    .s_axi_bid                      (),  // output [1:0]			s_axi_bid
    .s_axi_bresp                    (bresp),  // output [1:0]			s_axi_bresp
    .s_axi_bvalid                   (bvalid),  // output			s_axi_bvalid
    .s_axi_bready                   (bready),  // input			s_axi_bready
    // Slave Interface Read Address Ports
    .s_axi_arid                     (2'b0),  // input [1:0]			s_axi_arid
    .s_axi_araddr                   (araddr),  // input [28:0]			s_axi_araddr
    .s_axi_arlen                    (8'd3),  // input [7:0]			s_axi_arlen
    .s_axi_arsize                   (3'd2),  // input [2:0]			s_axi_arsize
    .s_axi_arburst                  (2'b01),  // input [1:0]			s_axi_arburst
    .s_axi_arlock                   (1'b0),  // input [0:0]			s_axi_arlock
    .s_axi_arcache                  (4'b0011),  // input [3:0]			s_axi_arcache
    .s_axi_arprot                   (3'b0),  // input [2:0]			s_axi_arprot
    .s_axi_arqos                    (4'b0),  // input [3:0]			s_axi_arqos
    .s_axi_arvalid                  (arvalid),  // input			s_axi_arvalid
    .s_axi_arready                  (arready),  // output			s_axi_arready
    // Slave Interface Read Data Ports
    .s_axi_rid                      (),  // output [1:0]			s_axi_rid
    .s_axi_rdata                    (rdata),  // output [31:0]			s_axi_rdata
    .s_axi_rresp                    (rresp),  // output [1:0]			s_axi_rresp
    .s_axi_rlast                    (rlast),  // output			s_axi_rlast
    .s_axi_rvalid                   (rvalid),  // output			s_axi_rvalid
    .s_axi_rready                   (rready),  // input			s_axi_rready
    // System Clock Ports
    .sys_clk_i                       (sys100),
    // Reference Clock Ports
    .clk_ref_i                      (ref200),
    .sys_rst                        (locked && cpu_resetn) // input sys_rst
    );

endmodule
