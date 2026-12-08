// Portable replacement, same port contract and 1-cycle latency.
module gowin_dpb_menu(input clka,reseta,ocea,cea,wrea,clkb,resetb,oceb,ceb,wreb,
 input [10:0] ada,adb, input [7:0] dina,dinb, output reg [7:0] douta,doutb);
 (* ram_style="block" *) reg [7:0] mem[0:2047];
 initial $readmemh("menu.hex",mem);
 always @(posedge clka) if(cea) begin douta<=mem[ada]; if(wrea) mem[ada]<=dina; end
 always @(posedge clkb) if(ceb) begin doutb<=mem[adb]; if(wreb) mem[adb]<=dinb; end
endmodule
