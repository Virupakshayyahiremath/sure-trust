// =============================================================================
// ID/EX Pipeline Register
// Signal names match single-cycle submodule ports exactly
// Control signal names use _out suffix from control_unit outputs
// Datapath signal names use same names as single-cycle internal wires
// =============================================================================
module id_ex_reg (
    input         clk,
    input         rst,
    input         flush,          // 1 = insert NOP (branch flush or load-use stall)

    // ---- Control signals from control_unit (suffix _d = Decode stage) ----
    input         reg_wen_d,          // from reg_wen_out
    input  [2:0]  result_src_d,       // from result_src_out
    input  [1:0]  mem_size_d,         // from mem_size_out
    input         load_unsigned_d,    // from load_unsigned_out
    input         dm_wen_d,           // from dm_wen_out
    input  [7:0]  branch_cond_d,      // from branch_cond_out
    input  [3:0]  alu_control_d,      // from alu_control_out
    input         alu_src_d,          // from alu_src_out
    input         imm_src_d,          // from imm_src_out
    input         alu_imm_src_d,      // from alu_imm_src_out
    input  [2:0]  imm_type_d,         // from imm_type_out

    // ---- Datapath values ----
    input  [31:0] rs1_data_d,         // from reg_file rs1_data
    input  [31:0] rs2_data_d,         // from reg_file rs2_data
    input  [31:0] pc_d,               // from IF/ID pc_d
    input  [31:0] imm_out_d,          // from extend_unit imm_out
    input  [31:0] pc_plus4_d,         // from IF/ID pc_plus4_d
    input  [4:0]  rd_d,               // destination register (instr[11:7])
    input  [4:0]  rs1_addr_d,         // rs1 address (instr[19:15]) — for hazard unit
    input  [4:0]  rs2_addr_d,         // rs2 address (instr[24:20]) — for hazard unit

    // ---- Outputs to EX stage ----
    output reg        reg_wen_e,
    output reg [2:0]  result_src_e,
    output reg [1:0]  mem_size_e,
    output reg        load_unsigned_e,
    output reg        dm_wen_e,
    output reg [7:0]  branch_cond_e,
    output reg [3:0]  alu_control_e,
    output reg        alu_src_e,
    output reg        imm_src_e,
    output reg        alu_imm_src_e,
    output reg [2:0]  imm_type_e,

    output reg [31:0] rs1_data_e,
    output reg [31:0] rs2_data_e,
    output reg [31:0] pc_e,
    output reg [31:0] imm_out_e,
    output reg [31:0] pc_plus4_e,
    output reg [4:0]  rd_e,
    output reg [4:0]  rs1_addr_e,
    output reg [4:0]  rs2_addr_e
);

    always @(posedge clk) begin
        if (rst || flush) begin
            // NOP — zero all control signals, data doesn't matter
            reg_wen_e       <= 1'b0;
            result_src_e    <= 3'b000;
            mem_size_e      <= 2'b00;
            load_unsigned_e <= 1'b0;
            dm_wen_e        <= 1'b0;
            branch_cond_e   <= 8'b0;
            alu_control_e   <= 4'b0000;
            alu_src_e       <= 1'b0;
            imm_src_e       <= 1'b0;
            alu_imm_src_e   <= 1'b0;
            imm_type_e      <= 3'b000;
            rs1_data_e      <= 32'b0;
            rs2_data_e      <= 32'b0;
            pc_e            <= 32'b0;
            imm_out_e       <= 32'b0;
            pc_plus4_e      <= 32'b0;
            rd_e            <= 5'b0;
            rs1_addr_e      <= 5'b0;
            rs2_addr_e      <= 5'b0;
        end
        else begin
            reg_wen_e       <= reg_wen_d;
            result_src_e    <= result_src_d;
            mem_size_e      <= mem_size_d;
            load_unsigned_e <= load_unsigned_d;
            dm_wen_e        <= dm_wen_d;
            branch_cond_e   <= branch_cond_d;
            alu_control_e   <= alu_control_d;
            alu_src_e       <= alu_src_d;
            imm_src_e       <= imm_src_d;
            alu_imm_src_e   <= alu_imm_src_d;
            imm_type_e      <= imm_type_d;
            rs1_data_e      <= rs1_data_d;
            rs2_data_e      <= rs2_data_d;
            pc_e            <= pc_d;
            imm_out_e       <= imm_out_d;
            pc_plus4_e      <= pc_plus4_d;
            rd_e            <= rd_d;
            rs1_addr_e      <= rs1_addr_d;
            rs2_addr_e      <= rs2_addr_d;
        end
    end

endmodule