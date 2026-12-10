// SPDX-License-Identifier: GPL-3.0-or-later
// IOSys stream: magic 0x4e363441, ROM length, config, PIF length(1984),
// then PIF bytes and canonical big-endian .z64 bytes. All header words LE.
module n64_loader(
 input clk,resetn,loading,input [7:0] data,input valid,
 output busy,output reg loaded=0,error=0,
 output reg [26:0] rom_size=0,output reg [1:0] region=0,
 output reg [3:0] cic=1,output reg [2:0] save_type=0,
 output reg controller_pak=0,
 output reg [10:0] pif_addr=0,output reg [31:0] pif_data=0,output reg pif_we=0,
 output reg load_valid=0,output reg [28:0] load_addr=0,
 output reg [31:0] load_data=0,input load_ready
);
 reg loading_d=0;reg [27:0] count=0;reg [31:0] word_buf=0;
 wire [31:0] word_le={data,word_buf[23:0]};
 assign busy=load_valid;
 always @(posedge clk)begin
  loading_d<=loading;pif_we<=0;
  if(!resetn)begin
   loaded<=0;error<=0;count<=0;load_valid<=0;loading_d<=0;
  end else begin
   if(load_ready)load_valid<=0;
   if(loading && !loading_d)begin loaded<=0;error<=0;count<=0;end
   if(loading && valid)begin
    count<=count+1;word_buf[count[1:0]*8+:8]<=data;
    if(count[1:0]==3)begin
     case(count)
      3: if(word_le!=32'h4e363441)error<=1;
      7: begin
       rom_size<=word_le[26:0];
       if(word_le<4096 || word_le>32'h04000000 || word_le[1:0]!=0)error<=1;
      end
      11:begin region<=word_le[1:0];cic<=word_le[7:4];save_type<=word_le[10:8];controller_pak<=word_le[11];end
      15:if(word_le!=1984)error<=1;
      default:if(!error)begin
       if(count<2000)begin
        pif_addr<={region,(count[10:2]-9'd4)};
        pif_data<={word_buf[7:0],word_buf[15:8],word_buf[23:16],data};pif_we<=1;
       end else if(count<rom_size+2000)begin
        load_addr<=29'h11000000+{1'b0,count}-29'd2003;
        load_data<=word_le;load_valid<=1;
        if(load_valid && !load_ready)error<=1;
       end else error<=1;
      end
     endcase
    end
   end
   if(!loading && loading_d)begin
    if(!error && !load_valid && count==rom_size+2000)loaded<=1;
    else error<=1;
   end
  end
 end
endmodule
