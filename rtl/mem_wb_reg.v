// =============================================================================
// MEM/WB Pipeline Register
// Signal names match single-cycle submodule ports exactly
// =============================================================================
module mem_wb_reg (
    input         clk,
    input         rst,

    // ---- Control signals ----
    input         reg_wen_m,
    input  [2:0]  result_src_m,

    // ---- Datapath values from MEM ----
    input  [31:0] alu_result_m,
    input  [31:0] loaded_data_m,      // loaded_data_out from load_unit
    input  [31:0] pc_plus4_m,
    input  [31:0] added_data_m,       // added_data_out from imm_adder (AUIPC)
    input  [31:0] imm_out_m,          // imm_out from extend_unit (LUI)
    input  [4:0]  rd_m,               // destination register

    // ---- Outputs to WB stage ----
    output reg        reg_wen_w,
    output reg [2:0]  result_src_w,

    output reg [31:0] alu_result_w,
    output reg [31:0] loaded_data_w,
    output reg [31:0] pc_plus4_w,
    output reg [31:0] added_data_w,
    output reg [31:0] imm_out_w,
    output reg [4:0]  rd_w
);

    always @(posedge clk) begin
        if (rst) begin
            reg_wen_w     <= 1'b0;
            result_src_w  <= 3'b000;
            alu_result_w  <= 32'b0;
            loaded_data_w <= 32'b0;
            pc_plus4_w    <= 32'b0;
            added_data_w  <= 32'b0;
            imm_out_w     <= 32'b0;
            rd_w          <= 5'b0;
        end
        else begin
            reg_wen_w     <= reg_wen_m;
            result_src_w  <= result_src_m;
            alu_result_w  <= alu_result_m;
            loaded_data_w <= loaded_data_m;
            pc_plus4_w    <= pc_plus4_m;
            added_data_w  <= added_data_m;
            imm_out_w     <= imm_out_m;
            rd_w          <= rd_m;
        end
    end

endmodule