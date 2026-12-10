module firmware_ram(input clk,resetn,valid,input [22:0] addr,input [31:0] wdata,input [3:0] wstrb,
 output reg ready=0,output reg [31:0] rdata=0);
 (* ram_style="block", cascade_height=1 *) reg [31:0] mem[0:32767];
 initial $readmemh("firmware.hex",mem);
 wire fire=resetn && valid && !ready;
 always @(posedge clk)begin
  ready<=fire;
  if(fire)begin
   if(addr[22:17]==0)begin
    rdata<=mem[addr[16:2]];
    for(integer i=0;i<4;i=i+1)if(wstrb[i])mem[addr[16:2]][i*8+:8]<=wdata[i*8+:8];
   end else rdata<=0;
  end
 end
endmodule
