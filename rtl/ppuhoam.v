
// PPU HOAM: 32 bytes dual-port

module ppuhoam (
    input clock,
    input [4:0] address_a,
    input [6:0] address_b,
    input [7:0] data_a,
    input [1:0] data_b,
    input wren_a,
    input wren_b,
    output [7:0] q_a,
    output [1:0] q_b
);



reg [1:0] mem [0:127];
reg [7:0] douta;
reg [1:0] doutb;
assign q_a = douta;
assign q_b = doutb; 

always @(posedge clock) begin
    douta <= {mem[{address_a, 2'd3}], mem[{address_a, 2'd2}], mem[{address_a, 2'd1}], mem[{address_a, 2'd0}]};
    doutb <= mem[address_b];
    if (wren_a) begin
        mem[{address_a, 2'd3}] <= data_a[7:6];
        mem[{address_a, 2'd2}] <= data_a[5:4];
        mem[{address_a, 2'd1}] <= data_a[3:2];
        mem[{address_a, 2'd0}] <= data_a[1:0];
    end 
    if (wren_b) begin
        mem[address_b] <= data_b;
    end
end





endmodule
