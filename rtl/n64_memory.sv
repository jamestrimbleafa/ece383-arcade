// SPDX-License-Identifier: GPL-3.0-or-later
// Three independently clocked clients share a 64-bit MIG AXI4 interface.
// Physical DDR map: 0..256 MiB upstream DDR; 256..384 MiB upstream SDRAM.
// All commands are ordered within each client. Read bursts split at 4 KiB.
module n64_async_fifo #(parameter WIDTH=8, DEPTH=32)(
 input reset,wr_clk,wr_en,input [WIDTH-1:0] din,output full,
 input rd_clk,rd_en,output [WIDTH-1:0] dout,output empty);
 // XPM_FIFO_ASYNC requires rst synchronous to its write clock. The MIG
 // reset originates in ui_clk; synchronize assertion and release for each
 // queue. The core starts only after all FIFO reset-busy windows have passed.
 (* ASYNC_REG="TRUE" *) reg [1:0] wr_reset=2'b11;
 always @(posedge wr_clk)wr_reset<={wr_reset[0],reset};
 wire wf,ef,wb,rb;
 assign full=wf || wb || wr_reset[1];assign empty=ef || rb;
 xpm_fifo_async #(.FIFO_MEMORY_TYPE("block"),.FIFO_WRITE_DEPTH(DEPTH),
 .WRITE_DATA_WIDTH(WIDTH),.READ_DATA_WIDTH(WIDTH),.READ_MODE("fwft"),
 .FIFO_READ_LATENCY(0),.CDC_SYNC_STAGES(2),.DOUT_RESET_VALUE("0"),
 .ECC_MODE("no_ecc"),.FULL_RESET_VALUE(1),.USE_ADV_FEATURES("0000"),
 .WR_DATA_COUNT_WIDTH($clog2(DEPTH)+1),.RD_DATA_COUNT_WIDTH($clog2(DEPTH)+1)) fifo(
 .rst(wr_reset[1]),.wr_clk(wr_clk),.wr_en(wr_en && !full),.din(din),.full(wf),.wr_rst_busy(wb),
 .rd_clk(rd_clk),.rd_en(rd_en && !empty),.dout(dout),.empty(ef),.rd_rst_busy(rb),
 .sleep(1'b0),.injectsbiterr(1'b0),.injectdbiterr(1'b0));
endmodule

module n64_memory(
 input reset, // asserted with all clocks running; resets FIFOs and all clients together
 input clk2x, input ddr_rd,ddr_we,input [28:0] ddr_addr,
 input [7:0] ddr_burst,ddr_be,input [63:0] ddr_din,
 output ddr_busy,output reg [63:0] ddr_dout=0,output reg ddr_ready=0,
 input clk1x,input cart_ena,cart_rnw,input [26:0] cart_addr,
 input [3:0] cart_be,input [31:0] cart_din,
 output cart_processed,cart_done,output [31:0] cart_dout,
 input load_valid,input [28:0] load_addr,input [31:0] load_data,
 input [3:0] load_be,output load_ready,
 input ui_clk,calibrated, output reg error=0,
 output reg [28:0] awaddr=0,output reg awvalid=0,input awready,
 output reg [63:0] wdata=0,output reg [7:0] wstrb=0,
 output reg wvalid=0,input wready,output wlast,
 input bvalid,input [1:0] bresp,output bready,
 output reg [28:0] araddr=0,output reg [7:0] arlen=0,
 output reg arvalid=0,input arready,input [63:0] rdata,
 input rvalid,rlast,input [1:0] rresp,output rready
);
 localparam CW=110; // write, count, address, data, byte enables
 (* ASYNC_REG="TRUE" *) reg [1:0] reset_1x=3,reset_2x=3,reset_ui=3;
 // Both reset edges are synchronous locally: these signals also gate RAM
 // enables, which must not change asynchronously to their port clocks.
 always @(posedge clk1x)reset_1x<={reset_1x[0],reset};
 always @(posedge clk2x)reset_2x<={reset_2x[0],reset};
 always @(posedge ui_clk)reset_ui<={reset_ui[0],reset};
 wire [CW-1:0] cmd0,cmd1,cmd2;
 wire [2:0] empty,full;reg [2:0] pop=0;
 wire ddr_fire=(ddr_rd || ddr_we) && !ddr_busy;
 assign ddr_busy=reset_2x[1] || full[0];
 n64_async_fifo #(.WIDTH(CW)) q0(reset,clk2x,ddr_fire,
  {ddr_we,ddr_we ? 8'd1 : ddr_burst,{1'b0,ddr_addr[24:0],3'b0},ddr_din,ddr_be},full[0],
  ui_clk,pop[0],cmd0,empty[0]);
 // SDRAM requests are pulses, never backpressured by the upstream module.
 // It waits for done before another write, and we deliver processed with done
 // for reads, so there is at most one transaction in this FIFO.
 // SDRAM BL2 reads wrap the low column bit; halfword-aligned reads
 // swap the two halfwords rather than crossing a 32-bit word boundary.
 // Its two single writes both address the high half when address[1]=1.
 wire [31:0] cart_write_word=cart_addr[1] ?
  {cart_be[3] ? cart_din[31:24] : cart_din[15:8],
   cart_be[2] ? cart_din[23:16] : cart_din[7:0],16'b0} : cart_din;
 wire [3:0] cart_write_be=cart_addr[1] ? {cart_be[3:2]|cart_be[1:0],2'b0} : cart_be;
 n64_async_fifo #(.WIDTH(CW)) q1(reset,clk1x,cart_ena,
  {!cart_rnw,8'd1,{2'b10,cart_addr[26:3],3'b0},
   cart_addr[2] ? {cart_write_word,32'b0} : {32'b0,cart_write_word},
   cart_addr[2] ? {cart_write_be,4'b0} : {4'b0,cart_write_be}},full[1],
  ui_clk,pop[1],cmd1,empty[1]);
 reg load_pending=0;
 wire load_ack;
 assign load_ready=load_pending && load_ack;
 always @(posedge clk1x)begin
  if(reset_1x[1])load_pending<=0;
  else begin
   if(load_valid && !load_pending && !full[2])load_pending<=1;
   if(load_ready)load_pending<=0;
  end
 end
 n64_async_fifo #(.WIDTH(CW)) q2(reset,clk1x,load_valid && !load_pending,
  {1'b1,8'd1,{load_addr[28:3],3'b0},
   load_addr[2] ? {load_data,32'b0} : {32'b0,load_data},
   load_addr[2] ? {load_be,4'b0} : {4'b0,load_be}},full[2],
  ui_clk,pop[2],cmd2,empty[2]);
 wire [2:0] respfull,respempty,push;
 wire [63:0] response=rdata;
 wire [63:0] ddr_response;
 n64_async_fifo #(.WIDTH(64),.DEPTH(512)) r0(reset,ui_clk,push[0],response,respfull[0],
  clk2x,!respempty[0],ddr_response,respempty[0]);
 // The core accepts variable read latency. Keep valid/data aligned while
 // isolating the response FIFO BRAM from the widely spread core consumers.
 always @(posedge clk2x)begin
  ddr_ready<=!respempty[0] && !reset_2x[1];
  if(!respempty[0] && !reset_2x[1])ddr_dout<=ddr_response;
 end
 wire [63:0] cart_response;
 n64_async_fifo #(.WIDTH(64)) r1(reset,ui_clk,push[1],response,respfull[1],
  clk1x,!respempty[1],cart_response,respempty[1]);
 reg cart_high=0,cart_half=0;
 always @(posedge clk1x)if(cart_ena)begin cart_high<=cart_addr[2];cart_half<=cart_addr[1];end
 wire [31:0] cart_word=cart_high ? cart_response[63:32] : cart_response[31:0];
 assign cart_dout=cart_half ? {cart_word[15:0],cart_word[31:16]} : cart_word;
 assign cart_done=!respempty[1] && !reset_1x[1];
 assign cart_processed=cart_done;
 wire unused_ack;
 n64_async_fifo #(.WIDTH(1)) r2(reset,ui_clk,push[2],1'b1,respfull[2],
  clk1x,load_ack,unused_ack,respempty[2]);
 assign load_ack=!respempty[2] && !reset_1x[1];
 // Round robin at complete transactions; writes have independent AW and W
 // handshakes. No request payload changes until both are accepted.
 localparam IDLE=0,WRITE=1,BRESP=2,READADDR=3,READDATA=4,READNEXT=5;
 reg [2:0] state=IDLE;
 reg [1:0] owner=0,last_owner=2;
 reg [8:0] left=0,chunk=0,beat=0;
 reg [28:0] read_addr=0;
 reg [CW-1:0] selected;
 reg [1:0] choice;
 reg found;
 always @* begin
  selected=0;choice=0;found=0;
  case(last_owner)
   0: if(!empty[1])begin choice=1;found=1;end
      else if(!empty[2])begin choice=2;found=1;end
      else if(!empty[0])begin choice=0;found=1;end
   1: if(!empty[2])begin choice=2;found=1;end
      else if(!empty[0])begin choice=0;found=1;end
      else if(!empty[1])begin choice=1;found=1;end
   default: if(!empty[0])begin choice=0;found=1;end
      else if(!empty[1])begin choice=1;found=1;end
      else if(!empty[2])begin choice=2;found=1;end
  endcase
  case(choice)0:selected=cmd0;1:selected=cmd1;default:selected=cmd2;endcase
 end
 wire [9:0] until_boundary=10'd512-{1'b0,read_addr[11:3]};
 wire [8:0] next_chunk=left<until_boundary ? left : until_boundary[8:0];
 assign wlast=1'b1;
 assign bready=!reset_ui[1] && state==BRESP && !respfull[owner];
 // Write the FIFO on the AXI handshake itself. Its full flag accounts for
 // that write, so back-to-back beats need neither a skid slot nor a bubble.
 assign rready=!reset_ui[1] && state==READDATA && !respfull[owner];
 assign push=((rvalid && rready) || (bvalid && bready && owner!=0)) ? (3'b001<<owner) : 3'b000;
 always @(posedge ui_clk)begin
  pop<=0;
  if(reset_ui[1])begin
   state<=IDLE;awvalid<=0;wvalid<=0;arvalid<=0;error<=0;
   owner<=0;last_owner<=2;pop<=0;
  end else case(state)
   IDLE:if(calibrated && found && !pop)begin
    pop[choice]<=1;owner<=choice;last_owner<=choice;
    if(selected[109])begin
     awaddr<=selected[100:72];wdata<=selected[71:8];wstrb<=selected[7:0];
     awvalid<=1;wvalid<=1;state<=WRITE;
    end else begin
     read_addr<=selected[100:72];left<={1'b0,selected[108:101]};state<=READNEXT;
     if(selected[108:101]==0)error<=1;
    end
   end
   WRITE:begin
    if(awvalid && awready)awvalid<=0;
    if(wvalid && wready)wvalid<=0;
    if((!awvalid || awready) && (!wvalid || wready))state<=BRESP;
   end
   BRESP:if(bvalid && bready)begin
    if(bresp!=0)error<=1;
    state<=IDLE;
   end
   READNEXT:begin
    if(left==0)begin error<=1;state<=IDLE;end
    else begin
     araddr<=read_addr;arlen<=next_chunk-1;chunk<=next_chunk;beat<=0;
     arvalid<=1;state<=READADDR;
    end
   end
   READADDR:if(arvalid && arready)begin arvalid<=0;state<=READDATA;end
   READDATA:if(rvalid && rready)begin
    beat<=beat+1;
    if(rresp!=0 || rlast!=(beat+1==chunk))error<=1;
    if(rlast)begin
     if(left==chunk)state<=IDLE;
     else begin left<=left-chunk;read_addr<=read_addr+(chunk<<3);state<=READNEXT;end
    end
   end
  endcase
 end
endmodule
