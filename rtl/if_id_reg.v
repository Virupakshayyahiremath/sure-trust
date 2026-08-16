// =============================================================================
// IF/ID Pipeline Register
// Signal names match single-cycle submodule ports exactly
// =============================================================================
module if_id_reg (
    input         clk,
    input         rst,
    input         flush,          // 1 = insert NOP (branch taken)
    input         stall,          // 1 = hold values (load-use hazard)

    // Inputs — from IF stage
    input  [31:0] instruction_f,
    input  [31:0] pc_f,
    input  [31:0] pc_plus4_f,

    // Outputs — to ID stage
    output reg [31:0] instruction_d,
    output reg [31:0] pc_d,
    output reg [31:0] pc_plus4_d
);

    always @(posedge clk) begin
        if (rst || flush) begin
            instruction_d <= 32'h0000_0013;  // NOP: ADDI x0,x0,0
            pc_d          <= 32'b0;
            pc_plus4_d    <= 32'b0;
        end
        else if (!stall) begin
            instruction_d <= instruction_f;
            pc_d          <= pc_f;
            pc_plus4_d    <= pc_plus4_f;
        end
        // stall=1: hold all outputs (no assignment = keep previous value)
    end

endmodule