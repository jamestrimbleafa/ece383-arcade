`timescale 1ns/1ps
// GPL-3.0. Coherent latest-sample mailbox, not an audio FIFO.
// Both clocks run continuously. Data stays held until the round-trip ack.
module pcm_cdc(input src_clk, dst_clk, resetn, input [31:0] sample_in,
               output reg [31:0] sample_out=0);
 (* ASYNC_REG="TRUE" *) reg [1:0] src_reset=0,dst_reset=0;
 always @(posedge src_clk or negedge resetn)
  if(!resetn)src_reset<=0;else src_reset<={src_reset[0],1'b1};
 always @(posedge dst_clk or negedge resetn)
  if(!resetn)dst_reset<=0;else dst_reset<={dst_reset[0],1'b1};
 reg [31:0] held=0;
 reg req=0,ack=0;
 (* ASYNC_REG="TRUE" *) reg [1:0] req_sync=0,ack_sync=0;
 always @(posedge src_clk) begin
   ack_sync<={ack_sync[0],ack};
   if(!src_reset[1]) begin held<=0;req<=0;ack_sync<=0;end
   else if(ack_sync[1]==req) begin held<=sample_in;req<=!req;end
 end
 always @(posedge dst_clk) begin
   req_sync<={req_sync[0],req};
   if(!dst_reset[1]) begin sample_out<=0;ack<=0;req_sync<=0;end
   else if(req_sync[1]!=ack) begin sample_out<=held;ack<=req_sync[1];end
 end
endmodule
