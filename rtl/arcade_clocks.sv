module arcade_clocks(input clk,resetn,output sys100,ref200,mclk,hclk,hclk5,ac_mclk,output locked);
 wire raw100; IBUF ib(.I(clk),.O(raw100)); BUFG bg(.I(raw100),.O(sys100));
 wire fb0,fb0b,raw200,rawm,rawcodec,lock0;
 MMCME2_BASE #(.CLKIN1_PERIOD(10.0),.CLKFBOUT_MULT_F(6.0),.DIVCLK_DIVIDE(1),
   .CLKOUT0_DIVIDE_F(3.0),.CLKOUT1_DIVIDE(28),.CLKOUT2_DIVIDE(50)) mm0(
   .CLKIN1(sys100),.CLKFBIN(fb0b),.CLKFBOUT(fb0),.CLKOUT0(raw200),.CLKOUT1(rawm),.CLKOUT2(rawcodec),
   .RST(!resetn),.PWRDWN(1'b0),.LOCKED(lock0));
 BUFG fb0buf(.I(fb0),.O(fb0b));BUFG refbuf(.I(raw200),.O(ref200));BUFG mbuf(.I(rawm),.O(mclk));
 wire fb1,fb1b,rawh,rawh5,lock1;
 MMCME2_BASE #(.CLKIN1_PERIOD(10.0),.CLKFBOUT_MULT_F(37.125),.DIVCLK_DIVIDE(5),
   .CLKOUT0_DIVIDE_F(10.0),.CLKOUT1_DIVIDE(2)) mm1(
   .CLKIN1(sys100),.CLKFBIN(fb1b),.CLKFBOUT(fb1),.CLKOUT0(rawh),.CLKOUT1(rawh5),
   .RST(!resetn),.PWRDWN(1'b0),.LOCKED(lock1));
 BUFG fb1buf(.I(fb1),.O(fb1b));BUFG hbuf(.I(rawh),.O(hclk));BUFG h5buf(.I(rawh5),.O(hclk5));
 BUFG codecbuf(.I(rawcodec),.O(ac_mclk));
 assign locked=lock0&&lock1;
endmodule
