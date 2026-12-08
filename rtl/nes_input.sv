// NES shift register: A B Select Start Up Down Left Right, active low.
// Poll each 1ms; latch and clock halves are 12us. Missing controller is released.
module nes_input #(parameter CLK_HZ=21428571)(
 input clk,resetn,data, output reg latch=0, output reg pulse=0,
 output reg [11:0] buttons=0);
 (* ASYNC_REG="TRUE" *) reg [1:0] data_sync=2'b11;
 localparam TICK=CLK_HZ/1000000;
 reg [7:0] div=0; reg [9:0] us=0;
 reg [7:0] bits=0;
 always @(posedge clk) begin
   data_sync <= {data_sync[0],data};
   if (!resetn) begin div<=0;us<=0;latch<=0;pulse<=0;buttons<=0;bits<=0; end
   else if (div==TICK-1) begin
     div<=0;
     if(us==999) us<=0; else us<=us+1;
     if(us==0) begin latch<=1;pulse<=0;end
     if(us==12) latch<=0;
     for(integer n=0;n<8;n=n+1) begin
       if(us==24+n*24) begin bits[n]<=!data_sync[1];pulse<=1;end
       if(us==36+n*24) pulse<=0;
     end
     // Map NES A->SNES A, NES B->SNES B. X/Y/L/R remain released.
     if(us==230) buttons<={3'b000,bits[0],bits[7:2],1'b0,bits[1]};
   end else div<=div+1;
 end
endmodule
