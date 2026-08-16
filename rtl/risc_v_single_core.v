module risc_v_core (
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

    //=========================================================================
    // Internal wires
    //=========================================================================

    // --- PC ---
    wire [31:0] pc_out;
    wire [31:0] pc_plus4;

    // --- Instruction fields ---
    wire [6:0]  opcode = instruction_in[6:0];
    wire [4:0]  rs1    = instruction_in[19:15];
    wire [4:0]  rs2    = instruction_in[24:20];
    wire [4:0]  rd     = instruction_in[11:7];
    wire [2:0]  funct3 = instruction_in[14:12];
    wire [6:0]  funct7 = instruction_in[31:25];

    // --- Control unit outputs ---
    wire        reg_wen;
    wire [2:0]  imm_type;
    wire        imm_src;
    wire        alu_imm_src;
    wire        alu_src;
    wire [3:0]  alu_control;
    wire        dm_wen;
    wire [7:0]  branch_cond;
    wire        load_unsigned;
    wire [1:0]  mem_size;
    wire [2:0]  result_src;

    // --- Register file ---
    wire [31:0] rd1;
    wire [31:0] rd2;

    // --- Extend unit ---
    wire [31:0] imm_ext;

    // --- ALU ---
    wire [31:0] alu_op_a;
    wire [31:0] alu_op_b;
    wire [31:0] alu_result;

    // --- Imm adder ---
    wire [31:0] added_data;

    // --- Branch/jump ---
    wire        jump_taken;

    // --- Store unit ---
    wire [31:0] store_addr;
    wire [31:0] store_wrdata;
    wire [3:0]  store_mask;
    wire        store_wren;

    // --- Load unit ---
    wire [31:0] loaded_data;

    // --- Writeback ---
    wire [31:0] wb_data;

    //=========================================================================
    // PC
    //=========================================================================
    pc u_pc (
        .clk          (clk_in),
        .rst          (rst_in),
        .jt           (jump_taken),
        .immbj        (added_data),
        .pc_out       (pc_out),
        .pc_plus4_out (pc_plus4)
    );

    assign instr_addr_out = pc_out;

    //=========================================================================
    // Control Unit
    //=========================================================================
    control_unit u_ctrl (
        .opcode            (opcode),
        .funct3            (funct3),
        .funct7            (funct7),
        .reg_wen_out       (reg_wen),
        .imm_type_out      (imm_type),
        .imm_src_out       (imm_src),
        .alu_imm_src_out   (alu_imm_src),
        .alu_src_out       (alu_src),
        .alu_control_out   (alu_control),
        .dm_wen_out        (dm_wen),
        .branch_cond_out   (branch_cond),
        .load_unsigned_out (load_unsigned),
        .mem_size_out      (mem_size),
        .result_src_out    (result_src)
    );

    //=========================================================================
    // Register File
    //=========================================================================
    reg_file u_regfile (
        .clk      (clk_in),
        .rst      (rst_in),
        .we       (reg_wen),
        .rs1_addr (rs1),
        .rs2_addr (rs2),
        .rd_addr  (rd),
        .wr_data  (wb_data),
        .rs1_data (rd1),
        .rs2_data (rd2)
    );

    //=========================================================================
    // Extend Unit
    //=========================================================================
    extend_unit u_ext (
        .instr_in    (instruction_in[31:7]),
        .imm_type_in (imm_type),
        .imm_out     (imm_ext)
    );

    //=========================================================================
    // ALU operand muxes
    // Mux A: imm_src=0 → RD1,  imm_src=1 → PC
    // Mux B: alu_src=0 → RD2,  alu_src=1 → Immediate
    //=========================================================================
    // alu_imm_src=0 → RD1 (R/I/Load/Store/Branch/JALR)
    // alu_imm_src=1 → PC  (JAL, AUIPC only)
    assign alu_op_a = alu_imm_src ? pc_out : rd1;
    assign alu_op_b = alu_src     ? imm_ext : rd2;

    //=========================================================================
    // ALU
    //=========================================================================
    alu u_alu (
        .operand_1   (alu_op_a),
        .operand_2   (alu_op_b),
        .alu_control (alu_control),
        .alu_result  (alu_result)
    );

    //=========================================================================
    // Imm Adder - always computes branch/jump target
    // For BRANCH: imm_src=1 → PC + B-imm
    // For JAL:    imm_src=1 → PC + J-imm
    // For JALR:   imm_src=0 → rs1 + I-imm
    // For AUIPC:  imm_src=1 → PC + U-imm
    //=========================================================================
    imm_adder u_imm_adder (
        .ladder_src_in  (imm_src),
        .pc_in          (pc_out),
        .src_data1_in   (rd1),
        .imm_data_in    (imm_ext),
        .added_data_out (added_data)
    );

    //=========================================================================
    // Branch Unit
    // Evaluates rs1 vs rs2 directly — no ALU needed for branch comparison
    // ALU is now free to compute other things (e.g. AUIPC) without conflict
    //=========================================================================
    branch_unit u_branch (
        .src_data1_in    (rd1),
        .src_data2_in    (rd2),
        .branch_cond_in  (branch_cond),
        .branch_taken_out(jump_taken)
    );

    //=========================================================================
    // Store Unit
    //=========================================================================
    store_unit u_store (
        .dm_wren_in    (dm_wen),
        .func3_in      (mem_size),
        .added_data_in (alu_result),
        .src_data2_in  (rd2),
        .dm_addr_out   (store_addr),
        .dm_wrdata_out (store_wrdata),
        .dm_wrmask_out (store_mask),
        .dm_wren_out   (store_wren)
    );

    assign dm_addr_out = store_addr;
    assign dm_data_out = store_wrdata;
    assign dm_mask_out = store_mask;
    assign dm_wren_out = store_wren;

    //=========================================================================
    // Load Unit
    //=========================================================================
    load_unit u_load (
        .read_data_in     (dm_data_in),
        .load_size_in     (mem_size),
        .load_unsigned_in (load_unsigned),
        .loaded_data_out  (loaded_data)
    );

    //=========================================================================
    // Writeback MUX
    //=========================================================================
    assign wb_data =
        (result_src == 3'b000) ? alu_result  :
        (result_src == 3'b001) ? loaded_data :
        (result_src == 3'b010) ? pc_plus4    :
        (result_src == 3'b011) ? imm_ext     :
        (result_src == 3'b100) ? added_data  :
        32'b0;

endmodule