`timescale 1ns/1ps
// GPL-3.0. Nexys Video ADAU1761 line-out, SW0 low = analog.
// 12 MHz MCLK; codec PLL = 12 MHz * (4 + 12/125) = 49.152 MHz.
// Codec generates BCLK/LRCLK (64 bits/frame), FPGA supplies stereo I2S.
module arcade_audio #(parameter integer RATE_32K=0, I2C_DIV=250,
                                      STARTUP_CYCLES=1000000)(
 input clk,pcm_clk,resetn,hdmi_select,input [15:0] pcm_l,pcm_r,
 input ac_bclk,ac_lrclk,output reg ac_dac_sdata=0,
 inout scl,sda,output reg ready=0,output reg fault=0);
 wire [31:0] pcm;
 pcm_cdc samples(.src_clk(pcm_clk),.dst_clk(clk),.resetn(resetn),
                 .sample_in({pcm_l,pcm_r}),.sample_out(pcm));
 (* ASYNC_REG="TRUE" *) reg [1:0] hdmi_sync=0;
 (* ASYNC_REG="TRUE" *) reg [2:0] bclk_sync=0,lrclk_sync=0;
 reg last_lr=1,frame_mute=1;reg [15:0] frame_right=0;
 reg [31:0] shift=0;
 always @(posedge clk)begin
  hdmi_sync<={hdmi_sync[0],hdmi_select};
  bclk_sync<={bclk_sync[1:0],ac_bclk};lrclk_sync<={lrclk_sync[1:0],ac_lrclk};
  if(!resetn)begin
   hdmi_sync<=0;bclk_sync<=0;lrclk_sync<=0;last_lr<=1;
   frame_mute<=1;frame_right<=0;shift<=0;ac_dac_sdata<=0;
  end else if(bclk_sync[2] && !bclk_sync[1])begin
   // LRCLK changes on the falling edge one BCLK before the channel MSB.
   // Synchronized LRCLK[1] matches BCLK[1], while [2] detects the edge.
   last_lr<=lrclk_sync[1];
   if(lrclk_sync[1]!=last_lr)begin
    ac_dac_sdata<=0;
    if(!lrclk_sync[1])begin
     frame_mute<=hdmi_sync[1] || !ready;
     frame_right<=pcm[15:0];
     shift<=(hdmi_sync[1] || !ready)?32'b0:{pcm[31:16],16'b0};
    end else shift<=frame_mute?32'b0:{frame_right,16'b0};
   end else begin ac_dac_sdata<=shift[31];shift<={shift[30:0],1'b0};end
  end
 end
 wire busy,done,error;wire [47:0] rx;
 reg start=0;reg [71:0] tx=0;reg [3:0] tx_len=0,rx_len=0;
 codec_i2c #(.DIV(I2C_DIV)) i2c(.clk(clk),.resetn(resetn),.start(start),
  .tx_data(tx),.tx_len(tx_len),.rx_len(rx_len),.rx_data(rx),
  .busy(busy),.done(done),.error(error),.scl(scl),.sda(sda));
 reg [5:0] step=0;reg waiting=0;integer delay_count=0;
 // Explicitly reset all playback routing used here: codec may retain the
 // previous FPGA game's settings when another bitstream is loaded.
 function [23:0] setting(input [5:0] n);
  case(n)
   0:setting=24'h400000; // core off before PLL configuration
   3:setting=24'h40000f; // use locked PLL, core on
   4:setting=24'h40f500; // DSP disabled: serial input goes directly to DAC
   5:setting=24'h40f600;
   6:setting=24'h40f97f; // clock engines, including analog volume slew
   7:setting=24'h40fa03; // converter and serial clocks
   8:setting={16'h4017, RATE_32K ? 8'h05 : 8'h00};
   9:setting={16'h40f8, RATE_32K ? 8'h05 : 8'h00};
   10:setting=24'h401500; // configure I2S while codec serial port is subordinate
   11:setting=24'h401600; // I2S, 1-bit delay, 64 BCLK/frame
   12:setting=24'h40f400; // use audio pin functions
   13:setting=24'h40f201; // serial L0/R0 directly to DAC L/R
   14:setting=24'h402500; // mute line outs during setup
   15:setting=24'h402600;
   16:setting=24'h402300; // headphones unused
   17:setting=24'h402400;
   18:setting=24'h402700; // mono output unused
   19:setting=24'h401c21; // left DAC -> left playback mixer
   20:setting=24'h401d00; // no analog input bypass
   21:setting=24'h401e41; // right DAC -> right playback mixer
   22:setting=24'h401f00;
   23:setting=24'h402003; // left playback mixer -> left line-out
   24:setting=24'h402109; // right playback mixer -> right line-out
   25:setting=24'h402200;
   26:setting=24'h402800; // enable pop suppression and volume slew
   27:setting=24'h402903; // playback both channels on
   28:setting=24'h402a03; // stereo DACs on
   29:setting=24'h402b00; // no digital attenuation
   30:setting=24'h402c00;
   31:setting=24'h401900; // ADC/digital microphone off; preserve 64 BCLK/frame
   32:setting=24'h40f700; // codec-controlled output slew, not the disabled DSP
   33:setting=24'h401501; // codec supplies BCLK and LRCLK
   34:setting=24'h4025e6; // line-out, 0 dB, unmute
   35:setting=24'h4026e6;
   default:setting=24'h400000;
  endcase
 endfunction
 always @(posedge clk)begin
  start<=0;
  if(!resetn)begin step<=0;waiting<=0;ready<=0;fault<=0;delay_count<=STARTUP_CYCLES;end
  else if(delay_count!=0)delay_count<=delay_count-1;
  else if(waiting)begin
   if(done)begin
    waiting<=0;
    if(error)begin fault<=1;ready<=0;step<=0;delay_count<=STARTUP_CYCLES;end
    else if(step==2 && !rx[1])begin delay_count<=STARTUP_CYCLES;end // poll PLL lock
    else if(step==35)begin ready<=1;fault<=0;end
    else begin step<=step+1;if(step==1)delay_count<=STARTUP_CYCLES;end
   end
  end else if(!ready && !busy)begin
   tx_len<=4;rx_len<=0;tx<={8'h76,setting(step),40'b0};
   if(step==1)begin tx<=72'h764002007d000c2101;tx_len<=9;end
   if(step==2)begin tx<=72'h764002000000000000;tx_len<=3;rx_len<=6;end
   start<=1;waiting<=1;
  end
 end
endmodule
