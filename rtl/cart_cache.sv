// Read-only cartridge cache. One outstanding mailbox transaction; payload stays
// stable until the synchronized acknowledgement. 4KB, 256 x 16-byte lines.
module cart_cache(
 input clk, resetn, loading, loaded,
 input [23:0] rom_addr, input rom_select, input rom_word,
 output [15:0] rom_data, output stall,
 input wr_valid, input [23:0] wr_addr, input [31:0] wr_data,
 output busy,
 output reg req=0, output reg req_write=0,
 output reg [23:0] req_addr=0, output reg [31:0] req_data=0,
 input ack, input [127:0] response);
 (* ASYNC_REG="TRUE" *) reg [1:0] ack_sync=0;
 reg [255:0] valid=0;
 reg [11:0] tags[0:255];
 (* ram_style="distributed" *) reg [127:0] data[0:255];
 wire hit=valid[rom_addr[11:4]] && tags[rom_addr[11:4]]==rom_addr[23:12];
 wire [127:0] line_data=data[rom_addr[11:4]];
 wire [15:0] word_data=line_data[{rom_addr[3:1],4'b0000} +:16];
 assign rom_data=(!rom_word && rom_addr[0]) ? {word_data[7:0],word_data[15:8]} : word_data;
 assign busy=req!=ack_sync[1];
 // The SNES has a registered ROM-data input. Keep it paused for one
 // extra cycle after filling a line so that register receives the new byte.
 reg refill_hold=0;
 assign stall=loaded && rom_select && (!hit || refill_hold);
 reg pending_read=0;
 always @(posedge clk) begin
   ack_sync<={ack_sync[0],ack};
   refill_hold<=0;
   if(!resetn) begin req<=0;valid<=0;pending_read<=0; end
   else begin
     if(loading) valid<=0;
     if(pending_read && !busy) begin
       data[req_addr[11:4]]<=response;
       tags[req_addr[11:4]]<=req_addr[23:12];
       valid[req_addr[11:4]]<=1;
       refill_hold<=1;
       pending_read<=0;
     end
     if(!busy && !pending_read) begin
       if(wr_valid) begin
         req_addr<=wr_addr;req_data<=wr_data;req_write<=1;req<=~req;
       end else if(loaded && rom_select && !hit && !loading) begin
         req_addr<={rom_addr[23:4],4'b0};req_write<=0;req<=~req;pending_read<=1;
       end
     end
   end
 end
endmodule
