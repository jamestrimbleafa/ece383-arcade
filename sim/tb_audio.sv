`timescale 1ns/1ps
module tb_audio #(parameter RATE32=0);
 reg clk=0,pcm_clk=0,resetn=0,hdmi=0;
 always #5 clk=~clk;
 always #6.734 pcm_clk=~pcm_clk;
 reg [15:0] left=16'h1234,right=16'hfedc;
 reg bclk=1,lrclk=1;wire sdata,ready,fault;
 tri1 scl,sda;reg slave_low=0;
 assign sda=slave_low?1'b0:1'bz;
 arcade_audio #(.RATE_32K(RATE32),.I2C_DIV(12),.STARTUP_CYCLES(30)) dut(
  .clk(clk),.pcm_clk(pcm_clk),.resetn(resetn),.hdmi_select(hdmi),.pcm_l(left),.pcm_r(right),
  .ac_bclk(bclk),.ac_lrclk(lrclk),.ac_dac_sdata(sdata),.scl(scl),.sda(sda),.ready(ready),.fault(fault));
 integer bits=0,byte_no=0,read_no=0,starts=0,pll_reads=0,nacks=1;
 reg [7:0] received=0;reg reading=0,active=0,ack_value=0;
 reg [15:0] address=0;reg [7:0] regs[0:65535];
 reg [47:0] pll_value=48'h007d000c2101;
 reg [7:0] response;
 always @(negedge sda)if(scl===1'b1)begin
  active=1;bits=0;byte_no=0;reading=0;slave_low=0;starts=starts+1;
 end
 always @(posedge sda)if(scl===1'b1)begin active=0;slave_low=0;end
 always @(posedge scl)if(active)begin
  if(bits<8)begin
   if(!reading)received={received[6:0],sda};
   bits=bits+1;
   if(bits==8 && !reading)begin
    ack_value=0;
    if(byte_no==0)begin
     if(received!=8'h76 && received!=8'h77)$fatal(1,"Wrong codec address %h",received);
     if(nacks>0)begin ack_value=1;nacks=nacks-1;end
    end else if(byte_no==1)address[15:8]=received;
    else if(byte_no==2)address[7:0]=received;
    else begin
     regs[address+byte_no-3]=received;
     if(address==16'h4000 && received[0] && pll_reads<2)$fatal(1,"Core enabled before PLL lock");
    end
   end
  end else begin
   if(reading)begin
    if(sda!==(read_no==5 ? 1'b1:1'b0))$fatal(1,"Incorrect read ACK at byte %0d",read_no);
    read_no=read_no+1;
   end else if(byte_no==0 && received==8'h77)begin
    reading=1;read_no=0;pll_reads=pll_reads+1;
    pll_value=(pll_reads>=2)?48'h007d000c2103:48'h007d000c2101;
   end
   bits=0;byte_no=byte_no+1;
  end
 end
 always @(negedge scl)if(active)begin
  if(bits==8)slave_low=reading?0:!ack_value;
  else if(reading && read_no<6)begin
   response=pll_value >> ((5-read_no)*8);slave_low=~response[7-bits];
  end else slave_low=0;
 end else slave_low=0;
 task half(input reg channel,input [31:0] expected);
  reg [31:0] got;integer j;
  begin
   lrclk=channel;bclk=0;#160;bclk=1;#160;
   got=0;
   // 31 data clocks, then next LRCLK edge supplies final (zero) padding bit.
   for(j=0;j<31;j=j+1)begin
    bclk=0;#160;bclk=1;#10;got={got[30:0],sdata};#150;
   end
   got={got[30:0],1'b0};
   if(got!==expected)$fatal(1,"Channel %0d got %h expected %h",channel,got,expected);
  end
 endtask
 initial begin
  #200;resetn=1;wait(ready);#1000;
  if(fault || starts<36 || pll_reads<2)$fatal(1,"Initialization retry/PLL test failed");
  if({regs[16'h4002],regs[16'h4003],regs[16'h4004],regs[16'h4005],regs[16'h4006],regs[16'h4007]}!==48'h007d000c2101)$fatal(1,"PLL burst incorrect");
  if(regs[16'h4015]!==1 || regs[16'h4016]!==0 || regs[16'h40f2]!==1 || regs[16'h4025]!==8'he6 || regs[16'h4026]!==8'he6)$fatal(1,"Codec routing incorrect");
  if(regs[16'h4017] !== (RATE32?8'h05:8'h00) || regs[16'h40f8] !== (RATE32?8'h05:8'h00))$fatal(1,"Sample rate incorrect");
  half(0,32'h12340000);half(1,32'hfedc0000);
  hdmi=1;#1000;half(0,0);half(1,0);
  hdmi=0;#1000;half(0,32'h12340000);hdmi=1;#1000;half(1,32'hfedc0000);
  half(0,0);half(1,0);
  hdmi=0;left=16'h8000;right=16'h7fff;#1000;
  half(0,32'h80000000);half(1,32'h7fff0000);
  resetn=0;#100; if(sdata!==0 || ready!==0)$fatal(1,"Reset did not mute");
  $display("PASS: I2C NACK retry, PLL polling, routing, stereo I2S, SW0 frame alignment and reset");$finish;
 end
 initial begin #10000000;$fatal(1,"Timeout state=%d step=%d ready=%b",dut.i2c.state,dut.step,ready);end
endmodule
