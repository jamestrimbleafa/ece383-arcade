`timescale 1ns/1ps
module tb_firmware;
reg clk=0;always #5 clk=~clk;
reg resetn=0;
wire valid,ready;wire [22:0] addr;wire [31:0] wdata,rdata;wire [3:0] wstrb;
wire loading,do_valid;wire [7:0] dout;wire overlay;
integer busy_cycles=0;
arcade_iosys #(.CORE_ID(1),.FREQ(100000)) iosys(
 .clk(clk),.hclk(clk),.resetn(resetn),.rom_busy(busy_cycles!=0),.sd_present(1'b0),
 .overlay(overlay),.overlay_x(11'b0),.overlay_y(10'b0),.overlay_color(),
 .joy1(12'b0),.joy2(12'b0),.rom_loading(loading),.rom_do(dout),.rom_do_valid(do_valid),
 .rv_valid(valid),.rv_ready(ready),.rv_addr(addr),.rv_wdata(wdata),.rv_wstrb(wstrb),.rv_rdata(rdata),
 .ram_busy(1'b0),.flash_spi_miso(1'b1),.uart_rx(1'b1),.uart_tx(),
 .sd_clk(),.sd_cmd(),.sd_dat0(1'b1),.sd_dat1(),.sd_dat2(),.sd_dat3());
firmware_ram ram(.clk(clk),.resetn(resetn),.valid(valid),.ready(ready),.addr(addr),.wdata(wdata),.wstrb(wstrb),.rdata(rdata),
 .save_addr(17'b0),.save_din(8'b0),.save_we(1'b0),.save_dout());
reg [7:0] rom[0:24591];initial $readmemh("diagnostic.hex",rom);
integer count=0;reg was_loading=0;
always @(posedge clk)begin
 if(busy_cycles>0)busy_cycles<=busy_cycles-1;
 if(do_valid)begin
   if(!loading)$fatal(1,"Byte emitted outside loading window");
   if(dout!==rom[count])$fatal(1,"Firmware stream mismatch at %d got %x",count,dout);
   count<=count+1;
   if(count%4==3)busy_cycles<=17;
 end
 was_loading<=loading;
 if(was_loading&&!loading)begin
   if(count!=24592)$fatal(1,"Incorrect loader byte count %d",count);
   $display("PASS: embedded firmware boots and streams all 24592 diagnostic bytes with backpressure");$finish;
 end
end
initial begin repeat(10)@(negedge clk);resetn=1;repeat(5000000)@(negedge clk);$fatal(1,"Firmware boot timeout PC=%x",iosys.rv32.reg_pc);end
endmodule
