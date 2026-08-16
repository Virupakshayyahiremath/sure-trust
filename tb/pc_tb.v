module pc_tb();
    reg clk;
    reg rst;
    reg jt;
    reg [31:0] immbj;
    wire [31:0] pc_out;
    wire [31:0] pc_plus4_out;

    pc dut (
        .clk(clk),
        .rst(rst),
        .jt(jt),
        .immbj(immbj),
        .pc_out(pc_out),
        .pc_plus4_out(pc_plus4_out)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    task initialize;
        begin
            rst = 0;
            jt = 0;
            immbj = 32'b0;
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

    task take_branch(input [31:0] imm);
        begin
            @(negedge clk);
            jt = 1'b1;
            immbj = imm;
            @(negedge clk);
            jt = 1'b0;
        end
    endtask

    initial
        begin
           $dumpfile("pc_tb.vcd");
           $dumpvars(0, pc_tb);
        end

    initial
        begin
            initialize;
            apply_reset;

            $display("--- Test 1: Reset ---");
            @(negedge clk);
            $display("pc_out = %h  pc_plus4_out = %h", pc_out, pc_plus4_out);

            $display("--- Test 2: Sequential increment (4 cycles) ---");
            repeat(4)
                begin
                    @(negedge clk);
                    $display("pc_out = %h  pc_plus4_out = %h", pc_out, pc_plus4_out);
                end

            $display("--- Test 3: Jump taken to 0x00000010 ---");
            take_branch(32'h0000_0010);
            @(negedge clk);
            $display("pc_out = %h  pc_plus4_out = %h", pc_out, pc_plus4_out);

            $display("--- Test 4: Sequential increment after jump (3 cycles) ---");
            repeat(3)
                begin
                    @(negedge clk);
                    $display("pc_out = %h  pc_plus4_out = %h", pc_out, pc_plus4_out);
                end

            $display("--- Test 5: Reset mid-execution ---");
            apply_reset;
            @(negedge clk);
            $display("pc_out = %h  pc_plus4_out = %h", pc_out, pc_plus4_out);

            $display("--- Simulation complete ---");
            $finish;
        end
endmodule