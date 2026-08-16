module alu(
    input [31:0] operand_1,
    input [31:0] operand_2,
    input [3:0]  alu_control,

    output reg [31:0] alu_result
);

    always @(*)
        begin
            case (alu_control)
                4'b0000: alu_result = operand_1 + operand_2; // ADD
                4'b0001: alu_result = operand_1 - operand_2; // SUB
                4'b0010: alu_result = operand_1 & operand_2; // Logical AND
                4'b0011: alu_result = operand_1 | operand_2; // Logical OR
                4'b0100: alu_result = operand_1 ^ operand_2; // XOR
                4'b0101: alu_result = operand_1 << operand_2[4:0]; // SLL
                4'b0110: alu_result = operand_1 >> operand_2[4:0]; // SRL
                4'b0111: alu_result = $signed(operand_1) >>> operand_2[4:0]; // SRA
                4'b1000: alu_result = ($signed(operand_1) < $signed(operand_2)) ? 32'd1 : 32'd0; // SLT
                4'b1001: alu_result = (operand_1 < operand_2) ? 32'd1 : 32'd0; // SLTU
                default: alu_result = 32'd0;
            endcase
        end
endmodule