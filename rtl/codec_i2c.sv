`timescale 1ns/1ps
// GPL-3.0. Single-controller I2C, 100 kHz at 100 MHz with DIV=250.
// Up to nine write bytes, optionally followed by repeated START + six read bytes.
// Open drain, ACK checking, clock-stretch wait and bounded timeout.
module codec_i2c #(parameter integer DIV=250)(
 input clk,resetn,start,input [71:0] tx_data,input [3:0] tx_len,
 input [3:0] rx_len,output reg [47:0] rx_data=0,
 output reg busy=0,done=0,error=0,inout scl,sda);
 localparam IDLE=0,START0=1,START1=2,TX0=3,TX1=4,TX2=5,TX3=6,
 ACK0=7,ACK1=8,ACK2=9,ACK3=10,REP0=11,REP1=12,REP2=13,
 RX0=14,RX1=15,RX2=16,RX3=17,RA0=18,RA1=19,RA2=20,RA3=21,
 STOP0=22,STOP1=23,STOP2=24,FINISH=25;
 reg [4:0] state=IDLE;
 reg scl_low=0,sda_low=0;
 assign scl=scl_low?1'b0:1'bz;
 assign sda=sda_low?1'b0:1'bz;
 (* ASYNC_REG="TRUE" *) reg [1:0] scl_sync=3,sda_sync=3;
 reg [71:0] tx=0;reg [3:0] remaining=0,reads=0;
 reg [7:0] byte_out=0;reg [2:0] bit_index=7;
 reg read_address=0,nack=0;
 integer divider=0,watchdog=0;
 always @(posedge clk) begin
  scl_sync<={scl_sync[0],scl};sda_sync<={sda_sync[0],sda};
  done<=0;
  if(!resetn)begin
   state<=IDLE;busy<=0;done<=0;error<=0;scl_low<=0;sda_low<=0;
   divider<=0;watchdog<=0;rx_data<=0;
  end else if(state==IDLE)begin
   divider<=0;watchdog<=0;
   if(start)begin
    tx<=tx_data;remaining<=tx_len;reads<=rx_len;rx_data<=0;
    byte_out<=tx_data[71:64];bit_index<=7;read_address<=0;
    busy<=1;error<=0;state<=START0;
   end
  end else if(watchdog==DIV*8000)begin
   // A missing/stuck codec must not hang the game or leave either bus driven.
   busy<=0;done<=1;error<=1;scl_low<=0;sda_low<=0;state<=IDLE;
  end else begin
   watchdog<=watchdog+1;
   if(divider!=DIV-1)divider<=divider+1;
   else begin
    divider<=0;
    case(state)
     START0:if(scl_sync[1] && sda_sync[1])begin sda_low<=1;state<=START1;end
     START1:begin scl_low<=1;state<=TX0;end
     TX0:begin sda_low<=!byte_out[bit_index];state<=TX1;end
     TX1:begin scl_low<=0;state<=TX2;end
     TX2:if(scl_sync[1])state<=TX3;
     TX3:begin scl_low<=1;if(bit_index==0)state<=ACK0;else begin bit_index<=bit_index-1;state<=TX0;end end
     ACK0:begin sda_low<=0;state<=ACK1;end
     ACK1:begin scl_low<=0;state<=ACK2;end
     ACK2:if(scl_sync[1])begin nack<=sda_sync[1];state<=ACK3;end
     ACK3:begin
      scl_low<=1;bit_index<=7;
      if(nack)begin error<=1;state<=STOP0;end
      else if(read_address)state<=RX0;
      else if(remaining>1)begin
       tx<={tx[63:0],8'b0};byte_out<=tx[63:56];remaining<=remaining-1;state<=TX0;
      end else if(reads!=0)state<=REP0;
      else state<=STOP0;
     end
     REP0:begin sda_low<=0;state<=REP1;end
     REP1:begin scl_low<=0;state<=REP2;end
     REP2:if(scl_sync[1])begin
      sda_low<=1;byte_out<=8'h77;read_address<=1;state<=START1;
     end
     RX0:begin sda_low<=0;state<=RX1;end
     RX1:begin scl_low<=0;state<=RX2;end
     RX2:if(scl_sync[1])begin rx_data<={rx_data[46:0],sda_sync[1]};state<=RX3;end
     RX3:begin scl_low<=1;if(bit_index==0)state<=RA0;else begin bit_index<=bit_index-1;state<=RX0;end end
     RA0:begin sda_low<=(reads>1);state<=RA1;end
     RA1:begin scl_low<=0;state<=RA2;end
     RA2:if(scl_sync[1])state<=RA3;
     RA3:begin
      scl_low<=1;bit_index<=7;reads<=reads-1;
      if(reads==1)state<=STOP0;else state<=RX0;
     end
     STOP0:begin sda_low<=1;state<=STOP1;end
     STOP1:begin scl_low<=0;state<=STOP2;end
     STOP2:if(scl_sync[1])begin sda_low<=0;state<=FINISH;end
     FINISH:begin busy<=0;done<=1;state<=IDLE;end
     default:state<=IDLE;
    endcase
   end
  end
 end
endmodule
