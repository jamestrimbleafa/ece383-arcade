`timescale 1ns/1ps
module tb_timeout;
 reg clk=0,rst=0,start=0,hold_bus=1;always #5 clk=~clk;
 tri1 scl,sda;assign scl=hold_bus?1'b0:1'bz;
 wire [47:0] rx;wire busy,done,error;
 codec_i2c #(.DIV(4)) dut(clk,rst,start,72'h764000000000000000,4'd4,4'd0,rx,busy,done,error,scl,sda);
 initial begin
 #100;rst=1;#100;start=1;#10;start=0;
 wait(done);
 if(!error || busy || dut.scl_low || dut.sda_low)$fatal(1,"Stuck bus was not released on timeout");
 hold_bus=0;#100;
 if(scl!==1 || sda!==1)$fatal(1,"Bus not released");
 $display("PASS: stuck I2C bus times out and releases both open-drain lines");$finish;
 end
 initial begin #1000000;$fatal(1,"Missing timeout");end
endmodule
