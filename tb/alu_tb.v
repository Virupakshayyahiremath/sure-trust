module alu_tb;
    reg [31:0] operand_1;
    reg [31:0] operand_2;
    reg [3:0] alu_control;
    wire [31:0] alu_result;

    alu DUT (
        .operand_1(operand_1),
        .operand_2(operand_2),
        .alu_control(alu_control),
        .alu_result(alu_result)
    );

    task initialize;
        begin
            operand_1 = 0;
            operand_2 = 0;
            alu_control = 0;
            #10;
        end
    endtask

    task alu_operation(input [31:0] op1, input [31:0] op2, input [3:0] control);
        begin
            operand_1 = op1;
            operand_2 = op2;
            alu_control = control;
            #10;
        end
    endtask

    initial
        begin
            initialize;

            // ADD
            alu_operation(32'h00000005, 32'h00000003, 4'b0000);
            $display("ADD: %h + %h = %h", operand_1, operand_2, alu_result);

            // SUB
            alu_operation(32'h00000005, 32'h00000003, 4'b0001);
            $display("SUB: %h - %h = %h", operand_1, operand_2, alu_result);

            // AND
            alu_operation(32'h00000005, 32'h00000003, 4'b0010);
            $display("AND: %h && %h = %h", operand_1, operand_2, alu_result);

            // OR
            alu_operation(32'h00000005, 32'h00000003, 4'b0011);
            $display("OR: %h || %h = %h", operand_1, operand_2, alu_result);

            // XOR
            alu_operation(32'h00000005, 32'h00000003, 4'b0100);
            $display("XOR: %h ^ %h = %h", operand_1, operand_2, alu_result);

            // SLL
            alu_operation(32'h00000001, 32'h00000002, 4'b0101);
            $display("SLL: %h << %d = %h", operand_1, operand_2[4:0], alu_result);

            // SRL
            alu_operation(32'h80000000, 32'h00000001, 4'b0110);
            $display("SRL: %h >> %d = %h", operand_1, operand_2[4:0], alu_result);

            // SRA
            alu_operation(32'h80000000, 32'h00000001, 4'b0111);
            $display("SRA: %h >>> %d = %h", operand_1, operand_2[4:0], alu_result);

            // Test SLT
            alu_operation(32'hFFFFFFFF, 32'h00000001, 4'b1000);
            $display("SLT: %h < %h = %0d", operand_1, operand_2, alu_result);

            // Test SLTU
            alu_operation(32'hFFFFFFFF, 32'h00000001, 4'b1001);
            $display("SLTU: %h < %h = %0d", operand_1, operand_2, alu_result);
            $finish;
        end
    initial
        begin
            $dumpfile("alu.vcd");
            $dumpvars(0, alu_tb);
        end
endmodule