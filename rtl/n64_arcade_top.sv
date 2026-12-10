// SPDX-License-Identifier: GPL-3.0-or-later
module n64_arcade_top(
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

wire sys100,ref200,clk1x,clk93,clk2x,clkvid,hclk,hclk5,locked;
wire core_clk1x,core_clk93,core_clk2x;
wire [1:0] region;
// The front-panel reset restarts the host/core without resetting DDR in the
// middle of an outstanding transaction. PLL/DDR reset is power-on only.
reg [7:0] power_counter=0;
always @(posedge sys100)if(!(&power_counter))power_counter<=power_counter+1;
wire power_ready=&power_counter;
reg core_enable=0;
n64_clocks clocks(.*,.resetn(power_ready),.pal(region==1));
wire platform_ready=locked && cpu_resetn;
(* ASYNC_REG="TRUE" *) reg [2:0] rst_pipe=0;
// Both reset edges are synchronized; this reset controls firmware BRAM ports.
always @(posedge clk1x)rst_pipe<={rst_pipe[1:0],platform_ready};
wire resetn=rst_pipe[2];
(* ASYNC_REG="TRUE" *) reg [1:0] uart_sync=3;
always @(posedge clk1x)uart_sync<={uart_sync[0],uart_rx};
assign sd_reset=0;
(* ASYNC_REG="TRUE" *) reg [8:0] inputs_meta=0,inputs_sync=0;
always @(posedge clk1x)begin inputs_meta<={sd_cd,sw,btnc,btnr,btnl,btnd,btnu};inputs_sync<=inputs_meta;end
wire [11:0] joy1_raw,joy2;
nes_input #(.CLK_HZ(62500000)) nes1(.clk(clk1x),.resetn(resetn),.data(nes1_data),.latch(nes1_latch),.pulse(nes1_pulse),.buttons(joy1_raw));
nes_input #(.CLK_HZ(62500000)) nes2(.clk(clk1x),.resetn(resetn),.data(nes2_data),.latch(nes2_latch),.pulse(nes2_pulse),.buttons(joy2));
wire [11:0] board_buttons={3'b0,(inputs_sync[4] && inputs_sync[7:6]==0),inputs_sync[3:0],
 (inputs_sync[4] && inputs_sync[7:6]==2),(inputs_sync[4] && inputs_sync[7:6]==3),1'b0,
 (inputs_sync[4] && inputs_sync[7:6]==1)};
wire [11:0] joy1=joy1_raw|board_buttons;
wire overlay,loading,loader_valid,rom_busy,loaded,loader_error;
wire [7:0] loader_data;
wire [10:0] overlay_x;wire [9:0] overlay_y;wire [15:0] overlay_color;
wire rv_valid,rv_ready;wire [22:0] rv_addr;wire [31:0] rv_wdata,rv_rdata;wire [3:0] rv_wstrb;
wire calibrated;
(* ASYNC_REG="TRUE" *) reg [1:0] calib_sync=0;
always @(posedge clk1x)calib_sync<={calib_sync[0],calibrated};
// XPM FIFOs need clocks after reset deasserts. At least 64 clk1x cycles
// after calibration gives >1us, beyond the reset-busy synchronization window.
reg [5:0] core_start_wait=0;
always @(posedge clk1x)if(!core_enable)begin
 if(!locked || !calib_sync[1])core_start_wait<=0;
 else if(&core_start_wait)core_enable<=1;
 else core_start_wait<=core_start_wait+1;
end
arcade_iosys #(.CORE_ID(3),.FREQ(62500000),.COLOR_LOGO(15'b00000_01000_11111)) iosys(
 .clk(clk1x),.hclk(hclk),.resetn(resetn),.rom_busy(rom_busy || !calib_sync[1]),.sd_present(!inputs_sync[8]),
 .overlay(overlay),.overlay_x(overlay_x),.overlay_y(overlay_y),.overlay_color(overlay_color),
 .joy1(joy1),.joy2(joy2),.rom_loading(loading),.rom_do(loader_data),.rom_do_valid(loader_valid),
 .rv_valid(rv_valid),.rv_ready(rv_ready),.rv_addr(rv_addr),.rv_wdata(rv_wdata),.rv_wstrb(rv_wstrb),.rv_rdata(rv_rdata),
 .ram_busy(1'b0),.flash_spi_miso(1'b1),.uart_rx(uart_sync[1]),.uart_tx(uart_tx),
 .sd_clk(sd_clk),.sd_cmd(sd_cmd),.sd_dat0(sd_dat0),.sd_dat1(sd_dat1),.sd_dat2(sd_dat2),.sd_dat3(sd_dat3));
firmware_ram firmware(.clk(clk1x),.resetn(resetn),.valid(rv_valid),.ready(rv_ready),.addr(rv_addr),.wdata(rv_wdata),.wstrb(rv_wstrb),.rdata(rv_rdata));
wire [26:0] rom_size;wire [3:0] cic;wire [2:0] save_type;wire controller_pak;
wire [10:0] pif_addr;wire [31:0] pif_data;wire pif_we;
wire load_valid,load_ready;wire [28:0] load_addr;wire [31:0] load_data;
n64_loader loader(.clk(clk1x),.resetn(resetn),.loading(loading),.data(loader_data),.valid(loader_valid),
 .busy(rom_busy),.loaded(loaded),.error(loader_error),.rom_size(rom_size),.region(region),.cic(cic),.save_type(save_type),.controller_pak(controller_pak),
 .pif_addr(pif_addr),.pif_data(pif_data),.pif_we(pif_we),.load_valid(load_valid),.load_addr(load_addr),.load_data(load_data),.load_ready(load_ready));
wire [1:0] pad_a,pad_b,pad_z,pad_start;wire [3:0] pad_c[0:1];wire [7:0] pad_h[0:1],pad_v[0:1];
wire [7:0] joybits[0:1];assign joybits[0]={joy1[7:2],joy1[0],joy1[8]};assign joybits[1]={joy2[7:2],joy2[0],joy2[8]};
for(genvar i=0;i<2;i=i+1)begin: pads
 arcade_controls controls(.buttons(joybits[i]),.menu_active(overlay),.a(pad_a[i]),.b(pad_b[i]),.z(pad_z[i]),.start(pad_start[i]),
 .c_buttons(pad_c[i]),.analog_h(pad_h[i]),.analog_v(pad_v[i]),.menu_request());
end
wire ddr_rd,ddr_we,ddr_busy,ddr_ready;wire [28:0] ddr_addr;wire [7:0] ddr_burst,ddr_be;wire [63:0] ddr_din,ddr_dout;
wire cart_ena,cart_rnw,cart_processed,cart_done;wire [26:0] cart_addr;wire [3:0] cart_be;wire [31:0] cart_din,cart_dout;
wire [15:0] sound_l,sound_r;wire video_ce,video_hb,video_vb;wire [7:0] video_r,video_g,video_b;
integer savestate_number=0;
n64_board_core core(
 .clk1x(core_clk1x),
 .clk93(core_clk93),
 .clk2x(core_clk2x),
 .clkvid(clkvid),
 .reset(!resetn || !loaded),
 .softreset(1'b0),
 .pause(overlay),
 .errorCodesOn(1'b0),
 .fpscountOn(1'b0),
 .REGION(region),
 .FIXEDBLANKS(1'b1),
 .CROPVERTICAL('0),
 .VI_BILINEAROFF(1'b0),
 .VI_DEBLUR(1'b0),
 .VI_GAMMAOFF(1'b0),
 .VI_DEDITHEROFF(1'b0),
 .VI_DEDITHERFORCE(1'b0),
 .VI_AAOFF(1'b0),
 .VI_DIVOTOFF(1'b0),
 .VI_NOISEOFF(1'b0),
 .VI_7BITPERCOLOR(1'b1),
 .VI_DIRECTFBMODE(1'b0),
 .CICTYPE(cic),
 .RAMSIZE8(1'b1),
 .FASTRAM(1'b0),
 .FASTROM(1'b0),
 .INSTRCACHEON(1'b1),
 .DATACACHEON(1'b1),
 .DATACACHESLOW('0),
 .DATACACHEFORCEWEB(1'b0),
 .DATACACHETLBON(1'b1),
 .RANDOMMISS('0),
 .DISABLE_BOOTCOUNT(1'b0),
 .DISABLE_DTLBMINI(1'b0),
 .DDR3SLOW('0),
 .DISABLEFILTER(1'b0),
 .DISABLEDITHER(1'b0),
 .DISABLELOD(1'b0),
 .write9(1'b1),
 .read9(1'b1),
 .wait9(1'b1),
 .writeZ(1'b1),
 .readZ(1'b1),
 .increaseSSHeaderCount(1'b1),
 .save_state(1'b0),
 .load_state(1'b0),
 .savestate_number(savestate_number),
 .state_loaded(),
 .pifrom_wraddress(pif_addr),
 .pifrom_wrdata(pif_data),
 .pifrom_wren(pif_we),
 .ddr3_BUSY(ddr_busy),
 .ddr3_DOUT(ddr_dout),
 .ddr3_DOUT_READY(ddr_ready),
 .ddr3_BURSTCNT(ddr_burst),
 .ddr3_ADDR(ddr_addr),
 .ddr3_DIN(ddr_din),
 .ddr3_BE(ddr_be),
 .ddr3_WE(ddr_we),
 .ddr3_RD(ddr_rd),
 .cartAvailable(loaded),
 .romcopy_start(1'b0),
 .romcopy_size(rom_size),
 .ddDiskAvailable(1'b0),
 .ddIplAvailable(1'b0),
 .ddDevMode(1'b0),
 .hpsRTC('0),
 .sdram_ena(cart_ena),
 .sdram_rnw(cart_rnw),
 .sdram_Adr(cart_addr),
 .sdram_be(cart_be),
 .sdram_dataWrite(cart_din),
 .sdram_reqprocessed(cart_processed),
 .sdram_done(cart_done),
 .sdram_dataRead(cart_dout),
 .PADTYPE0((controller_pak ? 3'b010 : 3'b000)),
 .PADTYPE1((controller_pak ? 3'b010 : 3'b000)),
 .PADTYPE2(3'b001),
 .PADTYPE3(3'b001),
 .MOUSETYPE('0),
 .PADDPADSWAP(1'b0),
 .rumble(),
 .pad_A({2'b0,pad_a}),
 .pad_B({2'b0,pad_b}),
 .pad_Z({2'b0,pad_z}),
 .pad_START({2'b0,pad_start}),
 .pad_DPAD_UP('0),
 .pad_DPAD_DOWN('0),
 .pad_DPAD_LEFT('0),
 .pad_DPAD_RIGHT('0),
 .pad_L('0),
 .pad_R('0),
 .pad_C_UP({2'b0,pad_c[1][0],pad_c[0][0]}),
 .pad_C_DOWN({2'b0,pad_c[1][1],pad_c[0][1]}),
 .pad_C_LEFT({2'b0,pad_c[1][2],pad_c[0][2]}),
 .pad_C_RIGHT({2'b0,pad_c[1][3],pad_c[0][3]}),
 .pad_0_analog_h(pad_h[0]),
 .pad_0_analog_v(pad_v[0]),
 .pad_1_analog_h(pad_h[1]),
 .pad_1_analog_v(pad_v[1]),
 .pad_2_analog_h('0),
 .pad_2_analog_v('0),
 .pad_3_analog_h('0),
 .pad_3_analog_v('0),
 .MouseEvent(1'b0),
 .MouseLeft(1'b0),
 .MouseRight(1'b0),
 .MouseMiddle(1'b0),
 .MouseX('0),
 .MouseY('0),
 .KeyboardPS2Key('0),
 .KeyBoardLED(),
 .PIFCOMPARE(1'b0),
 .snac(),
 .command_startSNAC(),
 .command_padindexSNAC(),
 .command_sendCntSNAC(),
 .command_receiveCntSNAC(),
 .toPad_enaSNAC(),
 .toPad_dataSNAC(),
 .toPad_readySNAC(1'b1),
 .toPIF_timeoutSNAC(1'b0),
 .toPIF_enaSNAC(1'b0),
 .toPIF_dataSNAC('0),
 .DISABLE_AI(1'b0),
 .DISABLE_AI_IRQ(1'b0),
 .sound_out_left(sound_l),
 .sound_out_right(sound_r),
 .SAVETYPE(save_type),
 .CONTROLLERPAK(controller_pak),
 .TRANSFERPAK(1'b0),
 .save(1'b0),
 .load(1'b0),
 .mounted(1'b0),
 .changePending(),
 .save_ongoing(),
 .save_rd(),
 .save_wr(),
 .save_lba(),
 .save_ack(1'b0),
 .save_write(1'b0),
 .save_addr('0),
 .save_dataIn('0),
 .save_dataOut(),
 .video_hsync(),
 .video_vsync(),
 .video_hblank(video_hb),
 .video_vblank(video_vb),
 .video_ce(video_ce),
 .video_interlace(),
 .video_r(video_r),
 .video_g(video_g),
 .video_b(video_b),
 .video_FB_en(),
 .video_FB_base(),
 .video_FB_sizeX(),
 .video_FB_sizeY()
);

wire [15:0] pcm_l,pcm_r;wire codec_ready,codec_fault;
(* ASYNC_REG="TRUE" *) reg [2:0] audio_reset_pipe=0;
always @(posedge sys100 or negedge platform_ready)
 if(!platform_ready)audio_reset_pipe<=0;else audio_reset_pipe<={audio_reset_pipe[1:0],1'b1};
arcade_audio #(.RATE_32K(0)) audio_out(.clk(sys100),.pcm_clk(hclk),.resetn(audio_reset_pipe[2]),
 .hdmi_select(sw[0]),.pcm_l(pcm_l),.pcm_r(pcm_r),.ac_bclk(ac_bclk),.ac_lrclk(ac_lrclk),
 .ac_dac_sdata(ac_dac_sdata),.scl(scl),.sda(sda),.ready(codec_ready),.fault(codec_fault));
(* ASYNC_REG="TRUE" *) reg [1:0] overlay_sync=3;
always @(posedge hclk)overlay_sync<={overlay_sync[0],overlay};
n64_video video(.clkvid(clkvid),.resetn(resetn),.ce(video_ce),.hblank(video_hb),.vblank(video_vb),.r(video_r),.g(video_g),.b(video_b),
 .sample_l(sound_l),.sample_r(sound_r),.core_loaded(loaded),.pal(region==1),.clk_pixel(hclk),.clk_5x_pixel(hclk5),.hdmi_select(sw[0]),
 .overlay(overlay_sync[1]),.overlay_color(overlay_color),.overlay_x(overlay_x),.overlay_y(overlay_y),.pcm_l(pcm_l),.pcm_r(pcm_r),
 .tmds_clk_p(tmds_clk_p),.tmds_clk_n(tmds_clk_n),.tmds_d_p(tmds_d_p),.tmds_d_n(tmds_d_n));
wire ui_clk,ui_rst,axi_error;
wire [28:0] awaddr,araddr;wire [63:0] wdata,rdata;wire [7:0] wstrb,arlen;
wire awvalid,awready,wvalid,wready,wlast,bvalid,bready,arvalid,arready,rvalid,rready,rlast;
wire [1:0] bresp,rresp;
n64_memory memory(.reset(!locked || ui_rst),.clk2x(clk2x),.ddr_rd(ddr_rd),.ddr_we(ddr_we),.ddr_addr(ddr_addr),
 .ddr_burst(ddr_burst),.ddr_be(ddr_be),.ddr_din(ddr_din),.ddr_busy(ddr_busy),.ddr_dout(ddr_dout),.ddr_ready(ddr_ready),
 .clk1x(clk1x),.cart_ena(cart_ena),.cart_rnw(cart_rnw),.cart_addr(cart_addr),.cart_be(cart_be),.cart_din(cart_din),
 .cart_processed(cart_processed),.cart_done(cart_done),.cart_dout(cart_dout),.load_valid(load_valid),.load_addr(load_addr),.load_data(load_data),.load_be(4'hf),.load_ready(load_ready),
 .ui_clk(ui_clk),.calibrated(calibrated),.error(axi_error),
 .awaddr(awaddr),.awvalid(awvalid),.awready(awready),.wdata(wdata),.wstrb(wstrb),.wvalid(wvalid),.wready(wready),.wlast(wlast),
 .bvalid(bvalid),.bready(bready),.bresp(bresp),.araddr(araddr),.arlen(arlen),.arvalid(arvalid),.arready(arready),
 .rdata(rdata),.rvalid(rvalid),.rready(rready),.rresp(rresp),.rlast(rlast));
assign led={axi_error|loader_error,codec_fault,loaded,loading,overlay,!inputs_sync[8],calibrated,locked};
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
    .s_axi_awsize                   (3'd3),  // input [2:0]			s_axi_awsize
    .s_axi_awburst                  (2'b01),  // input [1:0]			s_axi_awburst
    .s_axi_awlock                   (1'b0),  // input [0:0]			s_axi_awlock
    .s_axi_awcache                  (4'b0011),  // input [3:0]			s_axi_awcache
    .s_axi_awprot                   (3'b0),  // input [2:0]			s_axi_awprot
    .s_axi_awqos                    (4'b0),  // input [3:0]			s_axi_awqos
    .s_axi_awvalid                  (awvalid),  // input			s_axi_awvalid
    .s_axi_awready                  (awready),  // output			s_axi_awready
    // Slave Interface Write Data Ports
    .s_axi_wdata                    (wdata),  // input [31:0]			s_axi_wdata
    .s_axi_wstrb                    (wstrb),  // input [3:0]			s_axi_wstrb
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
    .s_axi_arlen                    (arlen),  // input [7:0]			s_axi_arlen
    .s_axi_arsize                   (3'd3),  // input [2:0]			s_axi_arsize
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
    .sys_rst                        (locked) // input sys_rst
    );

endmodule
