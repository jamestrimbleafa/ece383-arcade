// Two read-only cartridge caches reuse the SNES DDR mailbox. Writable NES RAM
// remains on-chip, with independent CPU/PPU ports and one-cycle read latency.
module nes_memory(
 input clk,resetn,loading,loaded,core_enable,chr_ram,
 input [21:0] cpu_addr,ppu_addr,input cpu_read,ppu_read,cpu_write,ppu_write,
 input [7:0] cpu_din,ppu_din,output [7:0] cpu_dout,ppu_dout,
 input loader_write,input [21:0] loader_addr,input [7:0] loader_data,
 output busy,stall,output reg req=0,output reg req_write=0,
 output reg [23:0] req_addr=0,output reg [31:0] req_data=0,
 input ack,input [127:0] response);
 wire cpu_rom=cpu_addr[21:20]!=2'b11 && !(chr_ram && cpu_addr[21:20]==2'b10);
 wire ppu_rom=ppu_addr[21:20]!=2'b11 && !(chr_ram && ppu_addr[21:20]==2'b10);
 wire [15:0] cpu_cached,ppu_cached;
 wire cs,ps,cb,pb,c_req,p_req,c_write,p_write;
 wire [23:0] ca,pa;wire [31:0] cd,pd;
 reg c_ack=0,p_ack=0;reg [127:0] cr=0,pr=0;
 reg [31:0] packed_data=0;reg [23:0] packed_addr=0;reg packed_valid=0;
 always @(posedge clk) begin
   packed_valid<=0;
   if(loader_write)begin
     packed_data[loader_addr[1:0]*8+:8]<=loader_data;
     packed_addr<={2'b0,loader_addr[21:2],2'b0};
     if(loader_addr[1:0]==3)packed_valid<=1;
   end
 end
 cart_cache cache(.clk(clk),.resetn(resetn),.loading(loading),.loaded(loaded),
 .rom_addr({2'b0,cpu_addr}),.rom_select(cpu_read && cpu_rom),.rom_word(1'b0),.rom_data(cpu_cached),.stall(cs),
 .wr_valid(packed_valid),.wr_addr(packed_addr),.wr_data(packed_data),.busy(cb),
 .req(c_req),.req_write(c_write),.req_addr(ca),.req_data(cd),.ack(c_ack),.response(cr));
 cart_cache ppu_cache(.clk(clk),.resetn(resetn),.loading(loading),.loaded(loaded),
 .rom_addr({2'b0,ppu_addr}),.rom_select(ppu_read && ppu_rom),.rom_word(1'b0),.rom_data(ppu_cached),.stall(ps),
 .wr_valid(1'b0),.wr_addr(24'b0),.wr_data(32'b0),.busy(pb),
 .req(p_req),.req_write(p_write),.req_addr(pa),.req_data(pd),.ack(p_ack),.response(pr));
 (* ASYNC_REG="TRUE" *) reg [1:0] ack_sync=0;
 reg active=0,owner=0;
 always @(posedge clk) begin
   ack_sync<={ack_sync[0],ack};
   if(!resetn)begin req<=0;c_ack<=0;p_ack<=0;active<=0;end
   else if(active)begin
     if(req==ack_sync[1])begin
       if(owner)begin p_ack<=p_req;pr<=response;end
       else begin c_ack<=c_req;cr<=response;end
       active<=0;
     end
   end else if(c_req!=c_ack)begin
     req_addr<=ca;req_data<=cd;req_write<=c_write;req<=~req;owner<=0;active<=1;
   end else if(p_req!=p_ack)begin
     req_addr<=pa;req_data<=pd;req_write<=p_write;req<=~req;owner<=1;active<=1;
   end
 end
 reg loading_r=0,clearing=1;reg [17:0] clear_addr=0;
 always @(posedge clk)begin
   loading_r<=loading;
   if(!resetn || (loading && !loading_r))begin clearing<=1;clear_addr<=0;end
   else if(clearing)begin
     clear_addr<=clear_addr+1'b1;
     if(&clear_addr)clearing<=0;
   end
 end
 assign busy=cb || packed_valid || clearing;
 assign stall=cs || ps || clearing;
 // Bank 0: 256 KiB CHR RAM; 1: 64 KiB nametable RAM; 2: CPU 2 KiB;
 // 3: 256 KiB cartridge work RAM. iNES limits are checked in firmware.
 wire [1:0] cpu_bank=cpu_addr[21:20]==2'b10 ? 0 : cpu_addr[19] ? (cpu_addr[18] ? 3 : 2) : 1;
 wire [1:0] ppu_bank=ppu_addr[21:20]==2'b10 ? 0 : ppu_addr[19] ? (ppu_addr[18] ? 3 : 2) : 1;
 wire [7:0] cpu_q[0:3],ppu_q[0:3];
 reg [1:0] cpu_bank_q,ppu_bank_q;
 always @(posedge clk)begin cpu_bank_q<=cpu_bank;ppu_bank_q<=ppu_bank;end
 for(genvar bank=0;bank<4;bank=bank+1)begin:banks
   localparam AW=bank==1 ? 16 : bank==2 ? 11 : 18;
   (* ram_style="block", cascade_height=1 *) reg [7:0] mem[0:(1<<AW)-1];
   reg [7:0] cq,pq;
   assign cpu_q[bank]=cq;assign ppu_q[bank]=pq;
   wire [AW-1:0] a=clearing ? clear_addr[AW-1:0] : cpu_addr[AW-1:0];
   always @(posedge clk)begin
     cq<=mem[a];
     if(clearing)mem[a]<=0;
     else if(core_enable && cpu_write && !cpu_rom && cpu_bank==bank)mem[a]<=cpu_din;
   end
   always @(posedge clk)begin
     pq<=mem[ppu_addr[AW-1:0]];
     if(!clearing && core_enable && ppu_write && !ppu_rom && ppu_bank==bank)mem[ppu_addr[AW-1:0]]<=ppu_din;
   end
 end
 assign cpu_dout=cpu_rom ? cpu_cached[7:0] : cpu_q[cpu_bank_q];
 assign ppu_dout=ppu_rom ? ppu_cached[7:0] : ppu_q[ppu_bank_q];
endmodule
