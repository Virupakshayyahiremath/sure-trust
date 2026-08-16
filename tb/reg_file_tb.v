module reg_file_tb;
    reg clk;
    reg rst;
    reg we;
    reg [4:0] rs1_addr;
    reg [4:0] rs2_addr;
    reg [4:0] rd_addr;
    reg [31:0] wr_data;
    wire [31:0] rs1_data;
    wire [31:0] rs2_data;

    reg_file DUT (
        .clk(clk),
        .rst(rst),
        .we(we),
        .rs1_addr(rs1_addr),
        .rs2_addr(rs2_addr),
        .rd_addr(rd_addr),
        .wr_data(wr_data),
        .rs1_data(rs1_data),
        .rs2_data(rs2_data)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task initialize;
        begin
            rst = 0;
            we = 0;
            rs1_addr = 0;
            rs2_addr = 0;
            rd_addr = 0;
            wr_data = 0;
        end
    endtask

    task apply_reset;
        begin
            @(negedge clk);
            rst = 1'b1;
            @(negedge clk);
            rst = 1'b0;
        end
    endtask

    task value_write(input [4:0] addr, input [31:0] data);
        begin
            @(negedge clk);
            we = 1'b1;
            rd_addr = addr;
            wr_data = data;
            @(negedge clk);
            we = 1'b0;
        end
    endtask

    task value_read(input [4:0] rs1, input [4:0] rs2);
        begin
            @(negedge clk);
            rs1_addr = rs1;
            rs2_addr = rs2;
            #2;
        end
    endtask

    initial
        begin
            $dumpfile("reg_file.vcd");
            $dumpvars(0, reg_file_tb);
        end
    initial
        begin
            initialize;
            apply_reset;


            value_write(5'd1, 32'hDEADBEEF);
            value_read(5'd1, 5'd1);


            value_write(5'd0, 32'hFFFFFFFF);
            value_read(5'd0, 5'd0);


            value_write(5'd2, 32'hAAAAAAAA);
            value_read(5'd2, 5'd3);
            #500;

            $finish;
        end
endmodule