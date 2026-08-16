// =============================================================================
// EX/MEM Pipeline Register
// Signal names match single-cycle submodule ports exactly
// =============================================================================
module ex_mem_reg (
    input         clk,
    input         rst,

    // ---- Control signals (subset needed in MEM/WB) ----
    input         reg_wen_e,
    input  [2:0]  result_src_e,
    input         load_unsigned_e,
    input         dm_wen_e,
    input  [1:0]  mem_size_e,

    // ---- Datapath values from EX ----
    input  [31:0] alu_result_e,       // alu_result from alu
    input  [31:0] rs2_data_e,         // rs2_data — store data
    input  [31:0] pc_plus4_e,
    input  [31:0] added_data_e,       // added_data_out from imm_adder
    input  [31:0] imm_out_e,          // imm_out from extend_unit (for LUI)
    input  [4:0]  rd_e,               // destination register

    // ---- Outputs to MEM stage ----
    output reg        reg_wen_m,
    output reg [2:0]  result_src_m,
    output reg        load_unsigned_m,
    output reg        dm_wen_m,
    output reg [1:0]  mem_size_m,

    output reg [31:0] alu_result_m,
    output reg [31:0] rs2_data_m,
    output reg [31:0] pc_plus4_m,
    output reg [31:0] added_data_m,
    output reg [31:0] imm_out_m,
    output reg [4:0]  rd_m
);

    always @(posedge clk) begin
        if (rst) begin
            reg_wen_m       <= 1'b0;
            result_src_m    <= 3'b000;
            load_unsigned_m <= 1'b0;
            dm_wen_m        <= 1'b0;
            mem_size_m      <= 2'b00;
            alu_result_m    <= 32'b0;
            rs2_data_m      <= 32'b0;
            pc_plus4_m      <= 32'b0;
            added_data_m    <= 32'b0;
            imm_out_m       <= 32'b0;
            rd_m            <= 5'b0;
        end
        else begin
            reg_wen_m       <= reg_wen_e;
            result_src_m    <= result_src_e;
            load_unsigned_m <= load_unsigned_e;
            dm_wen_m        <= dm_wen_e;
            mem_size_m      <= mem_size_e;
            alu_result_m    <= alu_result_e;
            rs2_data_m      <= rs2_data_e;
            pc_plus4_m      <= pc_plus4_e;
            added_data_m    <= added_data_e;
            imm_out_m       <= imm_out_e;
            rd_m            <= rd_e;
        end
    end

endmodule