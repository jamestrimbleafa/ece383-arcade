// SPDX-License-Identifier: GPL-3.0-or-later
// Capture the VI's fixed 640-pixel field into 24-bit RGB BRAM, scale to 720p60.
// Interlaced output is bob-deinterlaced. PAL fields are rate-converted to 60 Hz.
module n64_video(
 input clkvid,resetn,input ce,hblank,vblank,input [7:0] r,g,b,
 input [15:0] sample_l,sample_r,input pal,core_loaded,
 input clk_pixel,clk_5x_pixel,hdmi_select,
 input overlay,input [15:0] overlay_color,
 output [10:0] overlay_x,output [9:0] overlay_y,
 output [15:0] pcm_l,pcm_r,
 output tmds_clk_p,tmds_clk_n,output [2:0] tmds_d_p,tmds_d_n
);
 (* ASYNC_REG="TRUE" *) reg [1:0] capture_reset=0,display_reset=0;
 // Time both reset edges in the destination domain. In particular the
 // capture reset gates BRAM writes and must never assert asynchronously.
 always @(posedge clkvid)capture_reset<={capture_reset[0],resetn};
 always @(posedge clk_pixel)display_reset<={display_reset[0],resetn};
 (* ASYNC_REG="TRUE" *) reg [1:0] loaded_vi_sync=0,loaded_pixel_sync=0;
 always @(posedge clkvid)loaded_vi_sync<={loaded_vi_sync[0],core_loaded};
 always @(posedge clk_pixel)loaded_pixel_sync<={loaded_pixel_sync[0],core_loaded};
 reg [9:0] in_x=0;reg [8:0] in_y=0;reg hb_d=1;
 wire [17:0] write_addr=in_y*640+in_x;
 (* ram_style="block",cascade_height=1 *) reg [23:0] frame[0:184319];
 always @(posedge clkvid)begin
  hb_d<=hblank;
  if(!capture_reset[1])begin in_x<=0;in_y<=0;hb_d<=1;end
  else begin
   if(vblank)in_y<=0;
   else if(hblank && !hb_d)in_y<=in_y+1;
   if(hblank)in_x<=0;
   else if(ce)begin
    if(!vblank && in_x<640 && in_y<288)frame[write_addr]<={r,g,b};
    in_x<=in_x+1;
   end
  end
 end
 wire [10:0] cx,frame_width;wire [9:0] cy,frame_height;
 assign overlay_x=cx;assign overlay_y=cy;
 (* ASYNC_REG="TRUE" *) reg [1:0] pal_sync=0,mode_sync=0;
 always @(posedge clk_pixel)begin pal_sync<={pal_sync[0],pal};mode_sync<={mode_sync[0],hdmi_select};end
 // Four-cycle lookahead: registered address, BRAM read, BRAM output
 // register, and RGB. Incremental scaling avoids a divide/add address chain.
 wire [10:0] look_x=cx>=1646 ? cx-1646 : cx+4;
 wire [9:0] look_y=cx>=1646 ? (cy==749 ? 0 : cy+1) : cy;
 wire active=loaded_pixel_sync[1] && look_x>=160 && look_x<1120 && look_y<720;
 reg [9:0] source_x=0;reg [1:0] xphase=0;reg [2:0] yphase=0;
 reg [17:0] row_base=0,read_addr=0;
 reg [2:0] active_pipe=0;
 reg [23:0] pixel=0,pixel_pipe=0,rgb=0;
 always @(posedge clk_pixel)begin
  // floor(x*2/3): advance source by 0,1,1 over each three output pixels.
  if(look_x<160 || look_x>=1120)begin source_x<=0;xphase<=0;end
  else begin
   if(xphase!=0)source_x<=source_x+1;
   xphase<=xphase==2 ? 0 : xphase+1;
  end
  if(look_x==0)begin
   if(look_y==0)begin row_base<=0;yphase<=0;end
   else if(pal_sync[1])begin
    // floor(y*2/5): rows advance after phases 2 and 4.
    if(yphase==2 || yphase==4)row_base<=row_base+640;
    yphase<=yphase==4 ? 0 : yphase+1;
   end else begin
    if(yphase==2)row_base<=row_base+640;
    yphase<=yphase==2 ? 0 : yphase+1;
   end
  end
  read_addr<=active ? row_base+source_x : 18'b0;
  pixel<=frame[read_addr];pixel_pipe<=pixel;
  active_pipe<={active_pipe[1:0],active};
  rgb<=active_pipe[2] ? pixel_pipe : 24'b0;
  if(overlay)begin
   rgb<=active_pipe[2] ? {2'b0,pixel_pipe[23:18],2'b0,pixel_pipe[15:10],2'b0,pixel_pipe[7:2]} : 24'b0;
   if(cx>=256 && cx<1024 && cy>=24 && cy<696 && overlay_color[15])
    rgb<={overlay_color[4:0],3'b0,overlay_color[9:5],3'b0,overlay_color[14:10],3'b0};
  end
  if(!display_reset[1])begin
   rgb<=0;active_pipe<=0;read_addr<=0;source_x<=0;xphase<=0;row_base<=0;yphase<=0;
  end
 end
 wire [31:0] coherent;
 pcm_cdc samples(.src_clk(clkvid),.dst_clk(clk_pixel),.resetn(resetn),
 .sample_in(loaded_vi_sync[1] ? {sample_l,sample_r} : 32'b0),.sample_out(coherent));
 reg [26:0] audio_phase=0;reg clk_audio=0,hdmi_enabled=0;
 reg [15:0] sample_hold[1:0];
 always @(posedge clk_pixel)begin
  if(!display_reset[1])begin audio_phase<=0;clk_audio<=0;hdmi_enabled<=0;sample_hold[0]<=0;sample_hold[1]<=0;end
  else if(audio_phase>=74250000-96000)begin
   audio_phase<=audio_phase+96000-74250000;clk_audio<=!clk_audio;
   if(clk_audio)begin sample_hold[0]<=coherent[31:16];sample_hold[1]<=coherent[15:0];hdmi_enabled<=mode_sync[1];end
  end else audio_phase<=audio_phase+96000;
 end
 assign pcm_l=sample_hold[0];assign pcm_r=sample_hold[1];
 wire [15:0] hdmi_samples[1:0];
 assign hdmi_samples[0]=hdmi_enabled ? sample_hold[0] : 16'b0;
 assign hdmi_samples[1]=hdmi_enabled ? sample_hold[1] : 16'b0;
 wire [2:0] tmds;wire tmds_clock;
 hdmi #(.VIDEO_ID_CODE(4),.DVI_OUTPUT(0),.VIDEO_REFRESH_RATE(60.0),.AUDIO_RATE(48000),.AUDIO_BIT_WIDTH(16)) encoder(
 .clk_pixel_x5(clk_5x_pixel),.clk_pixel(clk_pixel),.clk_audio(clk_audio),.rgb(rgb),.reset(!display_reset[1]),
 .audio_sample_word(hdmi_samples),.tmds(tmds),.tmds_clock(tmds_clock),.cx(cx),.cy(cy),.frame_width(frame_width),.frame_height(frame_height));
 OBUFDS tmds_buf[3:0](.I({tmds_clock,tmds}),.O({tmds_clk_p,tmds_d_p}),.OB({tmds_clk_n,tmds_d_n}));
endmodule
