`timescale 1ns/1ps
module tb_cdc;
 reg src=0,dst=0,rst=0;reg [31:0] data=32'h0000ffff;wire [31:0] out;
 always #11.3 src=~src;always #5 dst=~dst;
 pcm_cdc dut(src,dst,rst,data,out);
 always @(posedge src)if(rst)data<={data[31:16]+16'd1,~(data[31:16]+16'd1)};
 integer seen=0;
 always @(posedge dst)if(rst && out!=0)begin
  if(out[31:16]!==~out[15:0])$fatal(1,"Torn stereo sample %h",out);
  seen=seen+1;
 end
 initial begin
 #100;rst=1;#100000;rst=0;#200;
 if(out!==0)$fatal(1,"CDC reset failed");
 rst=1;#100000;
 if(seen<1000)$fatal(1,"No progress");
 $display("PASS: coherent changing stereo data across independent clocks, reset and restart");$finish;
 end
endmodule
