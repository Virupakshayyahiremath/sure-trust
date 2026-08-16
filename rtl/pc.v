module pc(
    input clk,
    input rst,
    input jt,  //jump taken
    input [31:0] immbj,  //immediate for branch and jump
    output [31:0] pc_out,
    output [31:0] pc_plus4_out
);
    reg [31:0] pc_reg;

    always @(posedge clk)
        begin
            if(rst)
                pc_reg <= 32'b0;
            else if(jt)
                pc_reg <= immbj;
            else
                pc_reg <= pc_reg + 32'd4;
        end

    assign pc_out = pc_reg;
    assign pc_plus4_out = pc_reg + 32'd4;
endmodule