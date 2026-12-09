// Nexys Video standalone NEStang port. GPL-3.0; see upstream license.
module nes_arcade_top(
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
wire ui_clk,ui_rst,axi_error;
wire [28:0] awaddr,araddr;wire [31:0] wdata,rdata;
wire awvalid,awready,wvalid,wready,bvalid,bready,arvalid,arready,rvalid,rready,rlast;
wire [1:0] bresp,rresp;
cart_axi bridge(.clk(ui_clk),.resetn(!ui_rst),.calibrated(calibrated),
 .req(mem_req),.req_write(mem_write),.req_addr(mem_addr),.req_data(mem_data),.ack(mem_ack),.response(mem_response),.error(axi_error),
 .awaddr(awaddr),.awvalid(awvalid),.awready(awready),.wdata(wdata),.wvalid(wvalid),.wready(wready),
 .bvalid(bvalid),.bready(bready),.bresp(bresp),.araddr(araddr),.arvalid(arvalid),.arready(arready),
 .rdata(rdata),.rvalid(rvalid),.rready(rready),.rresp(rresp),.rlast(rlast));
assign led={axi_error|loader_fail,rom_stall,loaded,loading,overlay,!inputs_sync[8],calibrated,locked};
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
