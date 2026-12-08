module arcade_ram #(parameter AW=16, WIDTH=8)(
 input clk, input [AW-1:0] addr, input [WIDTH-1:0] din,
 input we, output reg [WIDTH-1:0] dout);
 (* ram_style="block", cascade_height=1 *) reg [WIDTH-1:0] mem[0:(1<<AW)-1];
 always @(posedge clk) begin dout<=mem[addr]; if(we)mem[addr]<=din;end
endmodule

// 256KB executable firmware, plus 128KB SNES save RAM at 0x700000.
module firmware_ram(
 input clk,resetn,valid,input [22:0] addr,input [31:0] wdata,input [3:0] wstrb,
 output reg ready=0,output [31:0] rdata,
 input [16:0] save_addr,input [7:0] save_din,input save_we,output [7:0] save_dout);
 (* ram_style="block", cascade_height=1 *) reg [31:0] fw[0:65535];
 reg [31:0] fw_q;
 wire [31:0] save_a,save_b;
 reg save_selected=0,fw_selected=0;
 reg [1:0] save_byte;
 wire fire=resetn && valid && !ready;
 wire save_sel=addr[22:17]==6'b111000;
 wire fw_sel=addr[22:18]==0;
 initial $readmemh("firmware.hex",fw);
 always @(posedge clk) begin
   ready<=fire;
   if(fire)begin save_selected<=save_sel;fw_selected<=fw_sel;end
   save_byte<=save_addr[1:0];
 end
 // Read register is directly at the RAM output, before the address-space mux.
 always @(posedge clk) begin
   if(fire && fw_sel) begin
     fw_q<=fw[addr[17:2]];
     for(integer i=0;i<4;i=i+1)
       if(wstrb[i])fw[addr[17:2]][8*i+:8]<=wdata[8*i+:8];
   end
 end
 for(genvar bank=0;bank<4;bank=bank+1)begin: save_bank
   (* ram_style="block", cascade_height=1 *) reg [7:0] mem[0:32767];
   reg [7:0] qa,qb;
   assign save_a[bank*8+:8]=qa;
   assign save_b[bank*8+:8]=qb;
   always @(posedge clk) if(fire && save_sel)begin
     qa<=mem[addr[16:2]];
     if(wstrb[bank])mem[addr[16:2]]<=wdata[bank*8+:8];
   end
   always @(posedge clk)begin
     qb<=mem[save_addr[16:2]];
     if(save_we && save_addr[1:0]==bank)mem[save_addr[16:2]]<=save_din;
   end
 end
 assign rdata=save_selected ? save_a : fw_selected ? fw_q : 32'b0;
 assign save_dout=save_b[save_byte*8+:8];
endmodule
