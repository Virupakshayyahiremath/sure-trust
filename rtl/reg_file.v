module reg_file(
    input              clk,
    input              rst,
    input              we,

    input [4:0]        rs1_addr,
    input [4:0]        rs2_addr,
    input [4:0]        rd_addr,

    input [31:0]       wr_data,

    output reg [31:0]  rs1_data,
    output reg [31:0]  rs2_data
);

    reg [31:0] mem [31:0];
    integer i;

    //Write logic
    always @(posedge clk)
        begin
            if (rst)
                begin
                    for (i = 0; i < 32; i = i + 1)
                        begin
                            mem[i] <= 32'd0;
                        end
                end
            else if (we && rd_addr != 5'd0)
                begin
                    mem[rd_addr] <= wr_data;
                end
        end

    //Read logic
    always @(*)
        begin
            rs1_data = mem[rs1_addr];
            rs2_data = mem[rs2_addr];
        end
endmodule