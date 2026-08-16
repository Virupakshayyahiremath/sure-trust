module imm_adder (
    input         ladder_src_in,       // 0: Src_Data1_In (RD1)
                                       // 1: PC_In
    input  [31:0] pc_in,
    input  [31:0] src_data1_in,        // RD1 from register file
    input  [31:0] imm_data_in,         // immediate from extend unit
    output [31:0] added_data_out
);

    wire [31:0] operand_a;

    assign operand_a     = ladder_src_in ? pc_in : src_data1_in;
    assign added_data_out = operand_a + imm_data_in;

endmodule