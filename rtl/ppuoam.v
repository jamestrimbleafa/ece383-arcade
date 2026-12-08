
// PPU OAM: 512 bytes dual port

module ppuoam (
    input clock,
    input [7:0] address_a,
    input [6:0] address_b,
    input [15:0] data_a,
    input [31:0] data_b,
    input wren_a,
    input wren_b,
    output [15:0] q_a,
    output [31:0] q_b
);



reg [15:0] mem [0:255];
reg [15:0] douta;
reg [31:0] doutb;
assign q_a = douta;
assign q_b = doutb; 

always @(posedge clock) begin
    douta <= mem[address_a];
    doutb <= {mem[{address_b, 1'd1}], mem[{address_b, 1'd0}]};
    if (wren_a) begin
        mem[address_a] <= data_a;
        // $display("OAM[%x] <= %x", address_a, data_a);
    end
    if (wren_b) begin
        mem[{address_b,1'b1}] <= data_b[31:16];
        mem[{address_b,1'b0}] <= data_b[15:0];
        // $display("OAM[%x] <= %x, OAM=[%x] <= %x", {address_b,1'b0}, data_b[15:0], {address_b,1'b1}, data_b[31:16]);
    end
end



endmodule
