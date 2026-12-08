// Mailbox to MIG AXI4: one 32-bit write or four-beat cache-line read.
module cart_axi(
 input clk,resetn,calibrated,
 input req,req_write,input [23:0] req_addr,input [31:0] req_data,
 output reg ack=0,output reg [127:0] response=0,output reg error=0,
 output reg [28:0] awaddr,output reg awvalid=0,input awready,
 output reg [31:0] wdata,output reg wvalid=0,input wready,
 input bvalid,input [1:0] bresp,output bready,
 output reg [28:0] araddr,output reg arvalid=0,input arready,
 input [31:0] rdata,input rvalid,rlast,input [1:0] rresp,output rready);
 (* ASYNC_REG="TRUE" *) reg [1:0] req_sync=0;
 reg [2:0] state=0; reg [1:0] beat=0;
 assign bready=state==2; assign rready=state==4;
 always @(posedge clk) begin
   req_sync<={req_sync[0],req};
   if(!resetn) begin state<=0;ack<=0;awvalid<=0;wvalid<=0;arvalid<=0;error<=0;end
   else case(state)
     0: if(calibrated && req_sync[1]!=ack) begin
       if(req_write) begin awaddr<={5'b0,req_addr};wdata<=req_data;awvalid<=1;wvalid<=1;state<=1;end
       else begin araddr<={5'b0,req_addr};arvalid<=1;beat<=0;state<=3;end
     end
     1: begin
       if(awready) awvalid<=0;
       if(wready) wvalid<=0;
       if((!awvalid || awready) && (!wvalid || wready)) state<=2;
     end
     2: if(bvalid) begin error<=error || bresp!=0;ack<=req_sync[1];state<=0;end
     3: if(arready) begin arvalid<=0;state<=4;end
     4: if(rvalid) begin
       response[beat*32+:32]<=rdata;beat<=beat+1;
       if(rresp!=0) error<=1;
       if(rlast) begin if(beat!=3) error<=1;ack<=req_sync[1];state<=0;end
     end
   endcase
 end
endmodule
