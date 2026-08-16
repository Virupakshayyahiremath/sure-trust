module control_unit_tb;
    reg  [6:0] opcode;
    reg  [2:0] funct3;
    reg  [6:0] funct7;

    wire        reg_wen_out;
    wire [2:0]  imm_type_out;
    wire        imm_src_out;
    wire        alu_src_out;
    wire [3:0]  alu_control_out;
    wire        dm_wen_out;
    wire [7:0]  branch_cond_out;
    wire        load_unsigned_out;
    wire [1:0]  mem_size_out;
    wire [2:0]  result_src_out;

    // -------------------------------------------------------------------------
    // DUT instantiation
    // -------------------------------------------------------------------------
    control_unit DUT (
        .opcode            (opcode),
        .funct3            (funct3),
        .funct7            (funct7),
        .reg_wen_out       (reg_wen_out),
        .imm_type_out      (imm_type_out),
        .imm_src_out       (imm_src_out),
        .alu_src_out       (alu_src_out),
        .alu_control_out   (alu_control_out),
        .dm_wen_out        (dm_wen_out),
        .branch_cond_out   (branch_cond_out),
        .load_unsigned_out (load_unsigned_out),
        .mem_size_out      (mem_size_out),
        .result_src_out    (result_src_out)
    );

    // -------------------------------------------------------------------------
    // Task: apply_instr — drive opcode/funct3/funct7 and wait for settling
    // -------------------------------------------------------------------------
    task apply_instr (
        input [6:0] op,
        input [2:0] f3,
        input [6:0] f7
    );
        begin
            opcode = op;
            funct3 = f3;
            funct7 = f7;
            #10;
        end
    endtask

    // -------------------------------------------------------------------------
    // VCD dump
    // -------------------------------------------------------------------------
    initial begin
        $dumpfile("control_unit_tb.vcd");
        $dumpvars(0, control_unit_tb);
    end

    // -------------------------------------------------------------------------
    // Stimulus
    // -------------------------------------------------------------------------
    initial begin

        // initialize to known state
        opcode = 7'b0;
        funct3 = 3'b0;
        funct7 = 7'b0;
        #10;

        //==================================================
        // R-TYPE instructions
        //==================================================
        $display("=== R-TYPE ===");

        apply_instr(7'b0110011, 3'b000, 7'b0000000);
        $display("ADD   : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b dm_wen=%b result_src=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, dm_wen_out, result_src_out);

        apply_instr(7'b0110011, 3'b000, 7'b0100000);
        $display("SUB   : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b dm_wen=%b result_src=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, dm_wen_out, result_src_out);

        apply_instr(7'b0110011, 3'b111, 7'b0000000);
        $display("AND   : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b dm_wen=%b result_src=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, dm_wen_out, result_src_out);

        apply_instr(7'b0110011, 3'b110, 7'b0000000);
        $display("OR    : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b dm_wen=%b result_src=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, dm_wen_out, result_src_out);

        apply_instr(7'b0110011, 3'b100, 7'b0000000);
        $display("XOR   : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b dm_wen=%b result_src=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, dm_wen_out, result_src_out);

        apply_instr(7'b0110011, 3'b001, 7'b0000000);
        $display("SLL   : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b dm_wen=%b result_src=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, dm_wen_out, result_src_out);

        apply_instr(7'b0110011, 3'b101, 7'b0000000);
        $display("SRL   : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b dm_wen=%b result_src=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, dm_wen_out, result_src_out);

        apply_instr(7'b0110011, 3'b101, 7'b0100000);
        $display("SRA   : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b dm_wen=%b result_src=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, dm_wen_out, result_src_out);

        apply_instr(7'b0110011, 3'b010, 7'b0000000);
        $display("SLT   : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b dm_wen=%b result_src=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, dm_wen_out, result_src_out);

        apply_instr(7'b0110011, 3'b011, 7'b0000000);
        $display("SLTU  : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b dm_wen=%b result_src=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, dm_wen_out, result_src_out);

        //==================================================
        // I-TYPE ALU instructions
        //==================================================
        $display("=== I-TYPE ALU ===");

        apply_instr(7'b0010011, 3'b000, 7'b0000000);
        $display("ADDI  : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b imm_type=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, imm_type_out);

        apply_instr(7'b0010011, 3'b010, 7'b0000000);
        $display("SLTI  : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b imm_type=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, imm_type_out);

        apply_instr(7'b0010011, 3'b011, 7'b0000000);
        $display("SLTIU : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b imm_type=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, imm_type_out);

        apply_instr(7'b0010011, 3'b100, 7'b0000000);
        $display("XORI  : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b imm_type=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, imm_type_out);

        apply_instr(7'b0010011, 3'b110, 7'b0000000);
        $display("ORI   : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b imm_type=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, imm_type_out);

        apply_instr(7'b0010011, 3'b111, 7'b0000000);
        $display("ANDI  : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b imm_type=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, imm_type_out);

        apply_instr(7'b0010011, 3'b001, 7'b0000000);
        $display("SLLI  : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b imm_type=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, imm_type_out);

        apply_instr(7'b0010011, 3'b101, 7'b0000000);
        $display("SRLI  : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b imm_type=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, imm_type_out);

        apply_instr(7'b0010011, 3'b101, 7'b0100000);
        $display("SRAI  : reg_wen=%b alu_src=%b imm_src=%b alu_ctrl=%b imm_type=%b",
                  reg_wen_out, alu_src_out, imm_src_out, alu_control_out, imm_type_out);

        //==================================================
        // LOAD instructions
        //==================================================
        $display("=== LOAD ===");

        apply_instr(7'b0000011, 3'b000, 7'b0000000);
        $display("LB    : reg_wen=%b alu_src=%b result_src=%b mem_size=%b load_unsigned=%b",
                  reg_wen_out, alu_src_out, result_src_out, mem_size_out, load_unsigned_out);

        apply_instr(7'b0000011, 3'b001, 7'b0000000);
        $display("LH    : reg_wen=%b alu_src=%b result_src=%b mem_size=%b load_unsigned=%b",
                  reg_wen_out, alu_src_out, result_src_out, mem_size_out, load_unsigned_out);

        apply_instr(7'b0000011, 3'b010, 7'b0000000);
        $display("LW    : reg_wen=%b alu_src=%b result_src=%b mem_size=%b load_unsigned=%b",
                  reg_wen_out, alu_src_out, result_src_out, mem_size_out, load_unsigned_out);

        apply_instr(7'b0000011, 3'b100, 7'b0000000);
        $display("LBU   : reg_wen=%b alu_src=%b result_src=%b mem_size=%b load_unsigned=%b",
                  reg_wen_out, alu_src_out, result_src_out, mem_size_out, load_unsigned_out);

        apply_instr(7'b0000011, 3'b101, 7'b0000000);
        $display("LHU   : reg_wen=%b alu_src=%b result_src=%b mem_size=%b load_unsigned=%b",
                  reg_wen_out, alu_src_out, result_src_out, mem_size_out, load_unsigned_out);

        //==================================================
        // STORE instructions
        //==================================================
        $display("=== STORE ===");

        apply_instr(7'b0100011, 3'b000, 7'b0000000);
        $display("SB    : dm_wen=%b alu_src=%b imm_type=%b mem_size=%b",
                  dm_wen_out, alu_src_out, imm_type_out, mem_size_out);

        apply_instr(7'b0100011, 3'b001, 7'b0000000);
        $display("SH    : dm_wen=%b alu_src=%b imm_type=%b mem_size=%b",
                  dm_wen_out, alu_src_out, imm_type_out, mem_size_out);

        apply_instr(7'b0100011, 3'b010, 7'b0000000);
        $display("SW    : dm_wen=%b alu_src=%b imm_type=%b mem_size=%b",
                  dm_wen_out, alu_src_out, imm_type_out, mem_size_out);

        //==================================================
        // BRANCH instructions
        //==================================================
        $display("=== BRANCH ===");

        apply_instr(7'b1100011, 3'b000, 7'b0000000);
        $display("BEQ   : branch_cond=%b imm_type=%b reg_wen=%b dm_wen=%b",
                  branch_cond_out, imm_type_out, reg_wen_out, dm_wen_out);

        apply_instr(7'b1100011, 3'b001, 7'b0000000);
        $display("BNE   : branch_cond=%b imm_type=%b reg_wen=%b dm_wen=%b",
                  branch_cond_out, imm_type_out, reg_wen_out, dm_wen_out);

        apply_instr(7'b1100011, 3'b100, 7'b0000000);
        $display("BLT   : branch_cond=%b imm_type=%b reg_wen=%b dm_wen=%b",
                  branch_cond_out, imm_type_out, reg_wen_out, dm_wen_out);

        apply_instr(7'b1100011, 3'b101, 7'b0000000);
        $display("BGE   : branch_cond=%b imm_type=%b reg_wen=%b dm_wen=%b",
                  branch_cond_out, imm_type_out, reg_wen_out, dm_wen_out);

        apply_instr(7'b1100011, 3'b110, 7'b0000000);
        $display("BLTU  : branch_cond=%b imm_type=%b reg_wen=%b dm_wen=%b",
                  branch_cond_out, imm_type_out, reg_wen_out, dm_wen_out);

        apply_instr(7'b1100011, 3'b111, 7'b0000000);
        $display("BGEU  : branch_cond=%b imm_type=%b reg_wen=%b dm_wen=%b",
                  branch_cond_out, imm_type_out, reg_wen_out, dm_wen_out);

        //==================================================
        // JAL
        //==================================================
        $display("=== JAL ===");

        apply_instr(7'b1101111, 3'b000, 7'b0000000);
        $display("JAL   : reg_wen=%b imm_src=%b alu_src=%b imm_type=%b result_src=%b branch_cond=%b",
                  reg_wen_out, imm_src_out, alu_src_out, imm_type_out, result_src_out, branch_cond_out);

        //==================================================
        // JALR
        //==================================================
        $display("=== JALR ===");

        apply_instr(7'b1100111, 3'b000, 7'b0000000);
        $display("JALR  : reg_wen=%b imm_src=%b alu_src=%b imm_type=%b result_src=%b branch_cond=%b",
                  reg_wen_out, imm_src_out, alu_src_out, imm_type_out, result_src_out, branch_cond_out);

        //==================================================
        // LUI
        //==================================================
        $display("=== LUI ===");

        apply_instr(7'b0110111, 3'b000, 7'b0000000);
        $display("LUI   : reg_wen=%b imm_type=%b result_src=%b dm_wen=%b branch_cond=%b",
                  reg_wen_out, imm_type_out, result_src_out, dm_wen_out, branch_cond_out);

        //==================================================
        // AUIPC
        //==================================================
        $display("=== AUIPC ===");

        apply_instr(7'b0010111, 3'b000, 7'b0000000);
        $display("AUIPC : reg_wen=%b imm_src=%b alu_src=%b imm_type=%b result_src=%b",
                  reg_wen_out, imm_src_out, alu_src_out, imm_type_out, result_src_out);

        $display("=== Simulation complete ===");
        $finish;
    end

endmodule