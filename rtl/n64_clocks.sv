module n64_clocks(input clk,resetn,pal,core_enable,output sys100,ref200,clk1x,clk93,clk2x,clkvid,hclk,hclk5,ac_mclk,output locked,
 output core_clk1x,core_clk93,core_clk2x);
 wire raw100; IBUF ib(.I(clk),.O(raw100));BUFG sysbuf(.I(raw100),.O(sys100));
 wire [4:0] lock;wire [4:0] fb,fb_buf;
 for(genvar i=0;i<5;i=i+1)begin: feedback BUFG b(.I(fb[i]),.O(fb_buf[i]));end
 wire r1,r93,r2,r200,rcodec,rh,rh5,rntsc,rpal;
 MMCME2_BASE #(.CLKIN1_PERIOD(10.0),.CLKFBOUT_MULT_F(7.125),.DIVCLK_DIVIDE(1),
 .CLKOUT0_DIVIDE_F(12.0),.CLKOUT1_DIVIDE(8),.CLKOUT2_DIVIDE(6)) main(
 .CLKIN1(sys100),.CLKFBIN(fb_buf[0]),.CLKFBOUT(fb[0]),.CLKOUT0(r1),.CLKOUT1(r93),.CLKOUT2(r2),.RST(!resetn),.PWRDWN(1'b0),.LOCKED(lock[0]));
 MMCME2_BASE #(.CLKIN1_PERIOD(10.0),.CLKFBOUT_MULT_F(6.0),.DIVCLK_DIVIDE(1),
 .CLKOUT0_DIVIDE_F(3.0),.CLKOUT1_DIVIDE(50)) io_clocks(
 .CLKIN1(sys100),.CLKFBIN(fb_buf[1]),.CLKFBOUT(fb[1]),.CLKOUT0(r200),.CLKOUT1(rcodec),.RST(!resetn),.PWRDWN(1'b0),.LOCKED(lock[1]));
 MMCME2_BASE #(.CLKIN1_PERIOD(10.0),.CLKFBOUT_MULT_F(37.125),.DIVCLK_DIVIDE(5),
 .CLKOUT0_DIVIDE_F(10.0),.CLKOUT1_DIVIDE(2)) hdmi_clocks(
 .CLKIN1(sys100),.CLKFBIN(fb_buf[2]),.CLKFBOUT(fb[2]),.CLKOUT0(rh),.CLKOUT1(rh5),.RST(!resetn),.PWRDWN(1'b0),.LOCKED(lock[2]));
 // 48.682170543 MHz; error 7.24 ppm.
 MMCME2_BASE #(.CLKIN1_PERIOD(10.0),.CLKFBOUT_MULT_F(39.25),.DIVCLK_DIVIDE(5),.CLKOUT0_DIVIDE_F(16.125)) video_3(
 .CLKIN1(sys100),.CLKFBIN(fb_buf[3]),.CLKFBOUT(fb[3]),.CLKOUT0(rntsc),.RST(!resetn),.PWRDWN(1'b0),.LOCKED(lock[3]));
 // 49.656357388 MHz; error 3.48 ppm.
 MMCME2_BASE #(.CLKIN1_PERIOD(10.0),.CLKFBOUT_MULT_F(36.125),.DIVCLK_DIVIDE(6),.CLKOUT0_DIVIDE_F(12.125)) video_4(
 .CLKIN1(sys100),.CLKFBIN(fb_buf[4]),.CLKFBOUT(fb[4]),.CLKOUT0(rpal),.RST(!resetn),.PWRDWN(1'b0),.LOCKED(lock[4]));
 BUFG b_clk1x(.I(r1),.O(clk1x));
 BUFG b_clk93(.I(r93),.O(clk93));
 BUFG b_clk2x(.I(r2),.O(clk2x));
 // The host and bridge clocks run first. Start the core only after DDR and
 // the async queues are ready, so its initial memory-clear pulses cannot drop.
 (* ASYNC_REG="TRUE" *) reg [1:0] core_en1=0,core_en93=0,core_en2=0;
 always @(posedge clk1x)core_en1<={core_en1[0],core_enable};
 always @(posedge clk93)core_en93<={core_en93[0],core_enable};
 always @(posedge clk2x)core_en2<={core_en2[0],core_enable};
 BUFGCE #(.SIM_DEVICE("7SERIES")) core_buf1(.I(r1),.CE(core_en1[1]),.O(core_clk1x));
 BUFGCE #(.SIM_DEVICE("7SERIES")) core_buf93(.I(r93),.CE(core_en93[1]),.O(core_clk93));
 BUFGCE #(.SIM_DEVICE("7SERIES")) core_buf2(.I(r2),.CE(core_en2[1]),.O(core_clk2x));
 BUFG b_ref200(.I(r200),.O(ref200));
 BUFG b_ac_mclk(.I(rcodec),.O(ac_mclk));
 BUFG b_hclk(.I(rh),.O(hclk));
 BUFG b_hclk5(.I(rh5),.O(hclk5));
 // Region changes only while core reset is asserted during ROM loading.
 BUFGMUX_CTRL video_mux(.I0(rntsc),.I1(rpal),.S(pal),.O(clkvid));
 assign locked=&lock;
endmodule
