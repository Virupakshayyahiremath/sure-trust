// =============================================================================
// Hazard Unit
// Handles 3 types of hazards:
//   1. RAW Data Hazard    → Forwarding (forward_a_e, forward_b_e)
//   2. Load-Use Hazard    → Stall 1 cycle (stall_f, stall_d, flush_e)
//   3. Control Hazard     → Flush 2 stages (flush_d, flush_e)
// =============================================================================
module hazard_unit (
    // ---- Source registers in EX stage (for forwarding) ----
    input  [4:0]  rs1_addr_e,       // rs1 address flowing through ID/EX
    input  [4:0]  rs2_addr_e,       // rs2 address flowing through ID/EX

    // ---- Destination in EX stage (for load-use detection) ----
    input  [4:0]  rd_e,
    input         reg_wen_e,
    input  [2:0]  result_src_e,     // 001 = LOAD instruction

    // ---- Destination in MEM stage (for forwarding) ----
    input  [4:0]  rd_m,
    input         reg_wen_m,

    // ---- Destination in WB stage (for forwarding) ----
    input  [4:0]  rd_w,
    input         reg_wen_w,

    // ---- Source registers in ID stage (for load-use stall) ----
    input  [4:0]  rs1_addr_d,
    input  [4:0]  rs2_addr_d,

    // ---- Branch taken from EX stage (for control hazard flush) ----
    input         branch_taken_e,

    // ---- Forwarding mux selects (to EX stage) ----
    // 2'b00 = use register file value (rs_data_e)
    // 2'b01 = forward from WB  (wr_data_w)
    // 2'b10 = forward from MEM (alu_result_m)
    output reg [1:0] forward_a_e,
    output reg [1:0] forward_b_e,

    // ---- Stall signals ----
    output        stall_f,          // stall PC (hold current PC)
    output        stall_d,          // stall IF/ID register

    // ---- Flush signals ----
    output        flush_d,          // flush IF/ID (branch taken)
    output        flush_e           // flush ID/EX (load-use OR branch taken)
);

    // =========================================================================
    // 1. FORWARDING LOGIC
    // Priority: MEM forwarding > WB forwarding > no forwarding
    // Only forward when destination != x0 (x0 always reads 0)
    // =========================================================================

    // Forward to ALU operand A (rs1)
    always @(*) begin
        if (reg_wen_m && (rd_m != 5'b0) && (rd_m == rs1_addr_e))
            forward_a_e = 2'b10;        // forward from MEM stage
        else if (reg_wen_w && (rd_w != 5'b0) && (rd_w == rs1_addr_e))
            forward_a_e = 2'b01;        // forward from WB stage
        else
            forward_a_e = 2'b00;        // no forwarding — use rs1_data_e
    end

    // Forward to ALU operand B (rs2)
    always @(*) begin
        if (reg_wen_m && (rd_m != 5'b0) && (rd_m == rs2_addr_e))
            forward_b_e = 2'b10;        // forward from MEM stage
        else if (reg_wen_w && (rd_w != 5'b0) && (rd_w == rs2_addr_e))
            forward_b_e = 2'b01;        // forward from WB stage
        else
            forward_b_e = 2'b00;        // no forwarding — use rs2_data_e
    end

    // =========================================================================
    // 2. LOAD-USE HAZARD DETECTION
    // Condition: instruction in EX is a LOAD (result_src_e == 001)
    //            AND its destination matches rs1 or rs2 of instruction in ID
    // Action:    stall PC + IF/ID for 1 cycle, flush ID/EX (insert bubble)
    // =========================================================================
    wire load_use_hazard = (result_src_e == 3'b001) &&
                           reg_wen_e &&
                           (rd_e != 5'b0) &&
                           ((rd_e == rs1_addr_d) || (rd_e == rs2_addr_d));

    // =========================================================================
    // 3. CONTROL HAZARD (Branch taken)
    // Branch resolved at end of EX stage
    // Two instructions already fetched after branch — must flush them
    // Action: flush IF/ID and ID/EX (insert 2 NOPs)
    // =========================================================================

    // =========================================================================
    // Output assignments
    // =========================================================================

    // Stall PC and IF/ID when load-use hazard detected
    assign stall_f = load_use_hazard;
    assign stall_d = load_use_hazard;

    // Flush IF/ID when branch taken
    // (the instruction fetched after the branch is wrong)
    assign flush_d = branch_taken_e;

    // Flush ID/EX when:
    //   - load-use hazard: insert bubble into EX (the stalled instruction
    //     re-enters ID next cycle, so EX must see a NOP this cycle)
    //   - branch taken: the instruction in ID is wrong
    assign flush_e = load_use_hazard | branch_taken_e;

endmodule