// =============================================================================
// RV32I 5-Stage Pipeline — Top Module (Step 2: With Hazard Unit)
// All signal names match your single-cycle submodule ports exactly
// Stages: IF → ID → EX → MEM → WB
// Hazard unit handles: forwarding, load-use stall, branch flush
// =============================================================================
module risc_v_pipeline (
    input         clk_in,
    input         rst_in,

    // Instruction Memory interface
    input  [31:0] instruction_in,
    output [31:0] instr_addr_out,

    // Data Memory interface
    input  [31:0] dm_data_in,
    output        dm_wren_out,
    output [3:0]  dm_mask_out,
    output [31:0] dm_addr_out,
    output [31:0] dm_data_out
);

    // =========================================================================
    // Hazard unit outputs — drive stall/flush/forward signals
    // =========================================================================
    wire        stall_f;
    wire        stall_d;
    wire        flush_d;
    wire        flush_e;
    wire [1:0]  forward_a_e;
    wire [1:0]  forward_b_e;

    // =========================================================================
    // ---- IF STAGE ----
    // =========================================================================

    // Branch taken and target from EX stage
    wire        branch_taken_out_e;
    wire [31:0] added_data_out_e;

    // pc ports: clk, rst, jt, immbj, pc_out, pc_plus4_out
    // stall_f: when high, PC must hold — add stall to pc module
    // Since your pc module has no stall port, we gate jt and use
    // a stall-aware PC wrapper using the existing pc module:
    // When stall_f=1: feed pc_out back as immbj with jt=1 (hold PC)
    wire [31:0] pc_out_f;
    wire [31:0] pc_plus4_out_f;

    // PC next mux: stall → hold current PC | branch → jump target | else → PC+4
    wire        pc_jt    = stall_f ? 1'b1 : branch_taken_out_e;
    wire [31:0] pc_immbj = stall_f ? pc_out_f : added_data_out_e;

    pc u_pc (
        .clk          (clk_in),
        .rst          (rst_in),
        .jt           (pc_jt),
        .immbj        (pc_immbj),
        .pc_out       (pc_out_f),
        .pc_plus4_out (pc_plus4_out_f)
    );

    assign instr_addr_out = pc_out_f;

    // =========================================================================
    // ---- IF/ID PIPELINE REGISTER ----
    // =========================================================================
    wire [31:0] instruction_d;
    wire [31:0] pc_d;
    wire [31:0] pc_plus4_d;

    if_id_reg u_if_id (
        .clk           (clk_in),
        .rst           (rst_in),
        .flush         (flush_d),
        .stall         (stall_d),
        .instruction_f (instruction_in),
        .pc_f          (pc_out_f),
        .pc_plus4_f    (pc_plus4_out_f),
        .instruction_d (instruction_d),
        .pc_d          (pc_d),
        .pc_plus4_d    (pc_plus4_d)
    );

    // =========================================================================
    // ---- ID STAGE ----
    // =========================================================================

    // Instruction field extraction
    wire [6:0] opcode_d = instruction_d[6:0];
    wire [4:0] rs1_d    = instruction_d[19:15];
    wire [4:0] rs2_d    = instruction_d[24:20];
    wire [4:0] rd_d     = instruction_d[11:7];
    wire [2:0] funct3_d = instruction_d[14:12];
    wire [6:0] funct7_d = instruction_d[31:25];

    // Control unit outputs
    wire        reg_wen_d;
    wire [2:0]  imm_type_d;
    wire        imm_src_d;
    wire        alu_imm_src_d;
    wire        alu_src_d;
    wire [3:0]  alu_control_d;
    wire        dm_wen_d;
    wire [7:0]  branch_cond_d;
    wire        load_unsigned_d;
    wire [1:0]  mem_size_d;
    wire [2:0]  result_src_d;

    control_unit u_ctrl (
        .opcode            (opcode_d),
        .funct3            (funct3_d),
        .funct7            (funct7_d),
        .reg_wen_out       (reg_wen_d),
        .imm_type_out      (imm_type_d),
        .imm_src_out       (imm_src_d),
        .alu_imm_src_out   (alu_imm_src_d),
        .alu_src_out       (alu_src_d),
        .alu_control_out   (alu_control_d),
        .dm_wen_out        (dm_wen_d),
        .branch_cond_out   (branch_cond_d),
        .load_unsigned_out (load_unsigned_d),
        .mem_size_out      (mem_size_d),
        .result_src_out    (result_src_d)
    );

    // WB signals fed back to register file
    wire        reg_wen_w;
    wire [4:0]  rd_w;
    wire [31:0] wr_data_w;

    wire [31:0] rs1_data_d;
    wire [31:0] rs2_data_d;

    // reg_file ports: clk, rst, we, rs1_addr, rs2_addr, rd_addr,
    //                 wr_data, rs1_data, rs2_data
    reg_file u_regfile (
        .clk      (clk_in),
        .rst      (rst_in),
        .we       (reg_wen_w),
        .rs1_addr (rs1_d),
        .rs2_addr (rs2_d),
        .rd_addr  (rd_w),
        .wr_data  (wr_data_w),
        .rs1_data (rs1_data_d),
        .rs2_data (rs2_data_d)
    );

    // extend_unit ports: instr_in, imm_type_in, imm_out
    wire [31:0] imm_out_d;

    extend_unit u_ext (
        .instr_in    (instruction_d[31:7]),
        .imm_type_in (imm_type_d),
        .imm_out     (imm_out_d)
    );

    // =========================================================================
    // ---- ID/EX PIPELINE REGISTER ----
    // =========================================================================
    wire        reg_wen_e;
    wire [2:0]  result_src_e;
    wire [1:0]  mem_size_e;
    wire        load_unsigned_e;
    wire        dm_wen_e;
    wire [7:0]  branch_cond_e;
    wire [3:0]  alu_control_e;
    wire        alu_src_e;
    wire        imm_src_e;
    wire        alu_imm_src_e;
    wire [2:0]  imm_type_e;
    wire [31:0] rs1_data_e;
    wire [31:0] rs2_data_e;
    wire [31:0] pc_e;
    wire [31:0] imm_out_e;
    wire [31:0] pc_plus4_e;
    wire [4:0]  rd_e;
    wire [4:0]  rs1_addr_e;
    wire [4:0]  rs2_addr_e;

    id_ex_reg u_id_ex (
        .clk             (clk_in),
        .rst             (rst_in),
        .flush           (flush_e),
        .reg_wen_d       (reg_wen_d),
        .result_src_d    (result_src_d),
        .mem_size_d      (mem_size_d),
        .load_unsigned_d (load_unsigned_d),
        .dm_wen_d        (dm_wen_d),
        .branch_cond_d   (branch_cond_d),
        .alu_control_d   (alu_control_d),
        .alu_src_d       (alu_src_d),
        .imm_src_d       (imm_src_d),
        .alu_imm_src_d   (alu_imm_src_d),
        .imm_type_d      (imm_type_d),
        .rs1_data_d      (rs1_data_d),
        .rs2_data_d      (rs2_data_d),
        .pc_d            (pc_d),
        .imm_out_d       (imm_out_d),
        .pc_plus4_d      (pc_plus4_d),
        .rd_d            (rd_d),
        .rs1_addr_d      (rs1_d),
        .rs2_addr_d      (rs2_d),
        .reg_wen_e       (reg_wen_e),
        .result_src_e    (result_src_e),
        .mem_size_e      (mem_size_e),
        .load_unsigned_e (load_unsigned_e),
        .dm_wen_e        (dm_wen_e),
        .branch_cond_e   (branch_cond_e),
        .alu_control_e   (alu_control_e),
        .alu_src_e       (alu_src_e),
        .imm_src_e       (imm_src_e),
        .alu_imm_src_e   (alu_imm_src_e),
        .imm_type_e      (imm_type_e),
        .rs1_data_e      (rs1_data_e),
        .rs2_data_e      (rs2_data_e),
        .pc_e            (pc_e),
        .imm_out_e       (imm_out_e),
        .pc_plus4_e      (pc_plus4_e),
        .rd_e            (rd_e),
        .rs1_addr_e      (rs1_addr_e),
        .rs2_addr_e      (rs2_addr_e)
    );

    // =========================================================================
    // ---- EX STAGE ----
    // =========================================================================

    // MEM and WB values needed for forwarding
    wire [31:0] alu_result_m;
    // wr_data_w defined in WB stage below

    // -----------------------------------------------------------------
    // Forwarding muxes — operand A (rs1)
    // forward_a_e: 00=reg file, 01=WB forward, 10=MEM forward
    // -----------------------------------------------------------------
    wire [31:0] forward_mux_a_e =
        (forward_a_e == 2'b10) ? alu_result_m :  // forward from MEM
        (forward_a_e == 2'b01) ? wr_data_w    :  // forward from WB
                                  rs1_data_e;     // register file

    // -----------------------------------------------------------------
    // Forwarding muxes — operand B (rs2)
    // forward_b_e: 00=reg file, 01=WB forward, 10=MEM forward
    // -----------------------------------------------------------------
    wire [31:0] forward_mux_b_e =
        (forward_b_e == 2'b10) ? alu_result_m :  // forward from MEM
        (forward_b_e == 2'b01) ? wr_data_w    :  // forward from WB
                                  rs2_data_e;     // register file

    // -----------------------------------------------------------------
    // ALU operand muxes (after forwarding)
    // alu_imm_src_e: 0=rs1, 1=pc  (JAL/AUIPC use PC as operand A)
    // alu_src_e:     0=rs2, 1=imm (immediate instructions)
    // -----------------------------------------------------------------
    wire [31:0] operand_1_e = alu_imm_src_e ? pc_e : forward_mux_a_e;
    wire [31:0] operand_2_e = alu_src_e     ? imm_out_e : forward_mux_b_e;

    // alu ports: operand_1, operand_2, alu_control, alu_result
    wire [31:0] alu_result_e;

    alu u_alu (
        .operand_1   (operand_1_e),
        .operand_2   (operand_2_e),
        .alu_control (alu_control_e),
        .alu_result  (alu_result_e)
    );

    // imm_adder ports: ladder_src_in, pc_in, src_data1_in, imm_data_in, added_data_out
    imm_adder u_imm_adder (
        .ladder_src_in  (imm_src_e),
        .pc_in          (pc_e),
        .src_data1_in   (forward_mux_a_e),   // forwarded rs1 for JALR
        .imm_data_in    (imm_out_e),
        .added_data_out (added_data_out_e)
    );

    // branch_unit ports: src_data1_in, src_data2_in, branch_cond_in, branch_taken_out
    branch_unit u_branch (
        .src_data1_in    (forward_mux_a_e),  // forwarded rs1
        .src_data2_in    (forward_mux_b_e),  // forwarded rs2
        .branch_cond_in  (branch_cond_e),
        .branch_taken_out(branch_taken_out_e)
    );

    // =========================================================================
    // ---- EX/MEM PIPELINE REGISTER ----
    // =========================================================================
    wire        reg_wen_m;
    wire [2:0]  result_src_m;
    wire        load_unsigned_m;
    wire        dm_wen_m;
    wire [1:0]  mem_size_m;
    wire [31:0] rs2_data_m;
    wire [31:0] pc_plus4_m;
    wire [31:0] added_data_m;
    wire [31:0] imm_out_m;
    wire [4:0]  rd_m;

    ex_mem_reg u_ex_mem (
        .clk             (clk_in),
        .rst             (rst_in),
        .reg_wen_e       (reg_wen_e),
        .result_src_e    (result_src_e),
        .load_unsigned_e (load_unsigned_e),
        .dm_wen_e        (dm_wen_e),
        .mem_size_e      (mem_size_e),
        .alu_result_e    (alu_result_e),
        .rs2_data_e      (forward_mux_b_e),  // forwarded rs2 for store
        .pc_plus4_e      (pc_plus4_e),
        .added_data_e    (added_data_out_e),
        .imm_out_e       (imm_out_e),
        .rd_e            (rd_e),
        .reg_wen_m       (reg_wen_m),
        .result_src_m    (result_src_m),
        .load_unsigned_m (load_unsigned_m),
        .dm_wen_m        (dm_wen_m),
        .mem_size_m      (mem_size_m),
        .alu_result_m    (alu_result_m),
        .rs2_data_m      (rs2_data_m),
        .pc_plus4_m      (pc_plus4_m),
        .added_data_m    (added_data_m),
        .imm_out_m       (imm_out_m),
        .rd_m            (rd_m)
    );

    // =========================================================================
    // ---- MEM STAGE ----
    // =========================================================================

    // store_unit ports: dm_wren_in, func3_in, added_data_in,
    //                   src_data2_in, dm_addr_out, dm_wrdata_out,
    //                   dm_wrmask_out, dm_wren_out
    store_unit u_store (
        .dm_wren_in    (dm_wen_m),
        .func3_in      (mem_size_m),
        .added_data_in (alu_result_m),
        .src_data2_in  (rs2_data_m),
        .dm_addr_out   (dm_addr_out),
        .dm_wrdata_out (dm_data_out),
        .dm_wrmask_out (dm_mask_out),
        .dm_wren_out   (dm_wren_out)
    );

    // load_unit ports: read_data_in, load_size_in, load_unsigned_in, loaded_data_out
    wire [31:0] loaded_data_out_m;

    load_unit u_load (
        .read_data_in     (dm_data_in),
        .load_size_in     (mem_size_m),
        .load_unsigned_in (load_unsigned_m),
        .loaded_data_out  (loaded_data_out_m)
    );

    // =========================================================================
    // ---- MEM/WB PIPELINE REGISTER ----
    // =========================================================================
    wire [31:0] alu_result_w;
    wire [31:0] loaded_data_w;
    wire [31:0] pc_plus4_w;
    wire [31:0] added_data_w;
    wire [31:0] imm_out_w;
    wire [2:0]  result_src_w;

    mem_wb_reg u_mem_wb (
        .clk           (clk_in),
        .rst           (rst_in),
        .reg_wen_m     (reg_wen_m),
        .result_src_m  (result_src_m),
        .alu_result_m  (alu_result_m),
        .loaded_data_m (loaded_data_out_m),
        .pc_plus4_m    (pc_plus4_m),
        .added_data_m  (added_data_m),
        .imm_out_m     (imm_out_m),
        .rd_m          (rd_m),
        .reg_wen_w     (reg_wen_w),
        .result_src_w  (result_src_w),
        .alu_result_w  (alu_result_w),
        .loaded_data_w (loaded_data_w),
        .pc_plus4_w    (pc_plus4_w),
        .added_data_w  (added_data_w),
        .imm_out_w     (imm_out_w),
        .rd_w          (rd_w)
    );

    // =========================================================================
    // ---- WB STAGE ----
    // result_src_out encoding (same as single-cycle):
    //   000: alu_result   (R-type, I-type ALU)
    //   001: loaded_data  (LOAD)
    //   010: pc_plus4     (JAL/JALR link)
    //   011: imm_out      (LUI)
    //   100: added_data   (AUIPC = PC + U-imm)
    // =========================================================================
    assign wr_data_w =
        (result_src_w == 3'b000) ? alu_result_w  :
        (result_src_w == 3'b001) ? loaded_data_w :
        (result_src_w == 3'b010) ? pc_plus4_w    :
        (result_src_w == 3'b011) ? imm_out_w     :
        (result_src_w == 3'b100) ? added_data_w  :
        32'b0;

    // =========================================================================
    // ---- HAZARD UNIT ----
    // =========================================================================
    hazard_unit u_hazard (
        // EX stage source registers
        .rs1_addr_e      (rs1_addr_e),
        .rs2_addr_e      (rs2_addr_e),

        // EX stage destination (load-use detection)
        .rd_e            (rd_e),
        .reg_wen_e       (reg_wen_e),
        .result_src_e    (result_src_e),

        // MEM stage destination (forwarding)
        .rd_m            (rd_m),
        .reg_wen_m       (reg_wen_m),

        // WB stage destination (forwarding)
        .rd_w            (rd_w),
        .reg_wen_w       (reg_wen_w),

        // ID stage source registers (load-use stall)
        .rs1_addr_d      (rs1_d),
        .rs2_addr_d      (rs2_d),

        // Branch taken from EX (control hazard)
        .branch_taken_e  (branch_taken_out_e),

        // Outputs
        .forward_a_e     (forward_a_e),
        .forward_b_e     (forward_b_e),
        .stall_f         (stall_f),
        .stall_d         (stall_d),
        .flush_d         (flush_d),
        .flush_e         (flush_e)
    );

endmodule