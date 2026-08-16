// =============================================================================
// RV32I Single Cycle Core — Task-Based Testbench (with Branch Unit)
//
// Test program:
//   TC1  : ADDI  x1, x0, 10        → x1 = 10
//   TC2  : ADDI  x2, x0, 20        → x2 = 20
//   TC3  : ADD   x3, x1, x2        → x3 = 30
//   TC4  : SUB   x4, x2, x1        → x4 = 10
//   TC5  : AND   x5, x1, x2        → x5 = 0
//   TC6  : OR    x6, x1, x2        → x6 = 30
//   TC7  : SW    x1, 0(x0)         → dmem[0] = 10
//   TC8  : LW    x7, 0(x0)         → x7 = 10
//   TC9  : BEQ   x1, x1, +8        → branch taken, word9 skipped
//   TC10 : BNE   x1, x2, +8        → branch taken (x1!=x2), word11 skipped
//   TC11 : ADDI  x11, x0, 5        → x11 = 5  (for BLT test)
//   TC12 : BLT   x11, x1, +8       → branch taken (5<10), word13 skipped
//   TC13 : BGE   x1,  x11, +8      → branch taken (10>=5), word14 skipped
//   TC14 : JAL   x8,  +8           → x8=PC+4, jump, word15 skipped
//   TC15 : LUI   x9,  0xABCDE      → x9 = 0xABCDE000
//   TC16 : AUIPC x10, 1            → x10 = PC + 0x1000
// =============================================================================

// =============================================================================
// RV32I Single Cycle Core - Task-Based Testbench (with Branch Unit)
//
// Test program:
//   TC1  : ADDI  x1, x0, 10        → x1 = 10
//   TC2  : ADDI  x2, x0, 20        → x2 = 20
//   TC3  : ADD   x3, x1, x2        → x3 = 30
//   TC4  : SUB   x4, x2, x1        → x4 = 10
//   TC5  : AND   x5, x1, x2        → x5 = 0
//   TC6  : OR    x6, x1, x2        → x6 = 30
//   TC7  : SW    x1, 0(x0)         → dmem[0] = 10
//   TC8  : LW    x7, 0(x0)         → x7 = 10
//   TC9  : BEQ   x1, x1, +8        → branch taken, word9 skipped
//   TC10 : BNE   x1, x2, +8        → branch taken (x1!=x2), word11 skipped
//   TC11 : ADDI  x11, x0, 5        → x11 = 5  (for BLT test)
//   TC12 : BLT   x11, x1, +8       → branch taken (5<10), word13 skipped
//   TC13 : BGE   x1,  x11, +8      → branch taken (10>=5), word14 skipped
//   TC14 : JAL   x8,  +8           → x8=PC+4, jump, word15 skipped
//   TC15 : LUI   x9,  0xABCDE      → x9 = 0xABCDE000
//   TC16 : AUIPC x10, 1            → x10 = PC + 0x1000
// =============================================================================

module risc_v_core_tb;

    // -------------------------------------------------------------------------
    // Signal declarations
    // -------------------------------------------------------------------------
    reg         clk_in;
    reg         rst_in;
    reg  [31:0] instruction_in;
    reg  [31:0] dm_data_in;

    wire [31:0] instr_addr_out;
    wire        dm_wren_out;
    wire [3:0]  dm_mask_out;
    wire [31:0] dm_addr_out;
    wire [31:0] dm_data_out;

    // -------------------------------------------------------------------------
    // External memories
    // -------------------------------------------------------------------------
    reg [31:0] imem [0:63];
    reg [31:0] dmem [0:255];

    // -------------------------------------------------------------------------
    // DUT instantiation
    // -------------------------------------------------------------------------
    risc_v_core DUT (
        .clk_in         (clk_in),
        .rst_in         (rst_in),
        .instruction_in (instruction_in),
        .instr_addr_out (instr_addr_out),
        .dm_data_in     (dm_data_in),
        .dm_wren_out    (dm_wren_out),
        .dm_mask_out    (dm_mask_out),
        .dm_addr_out    (dm_addr_out),
        .dm_data_out    (dm_data_out)
    );

    // -------------------------------------------------------------------------
    // Clock: 10 ns period
    // -------------------------------------------------------------------------
    initial clk_in = 0;
    always #5 clk_in = ~clk_in;

    // -------------------------------------------------------------------------
    // Instruction memory - combinational fetch
    // -------------------------------------------------------------------------
    always @(*) instruction_in = imem[instr_addr_out[7:2]];

    // -------------------------------------------------------------------------
    // Data memory - combinational read
    // -------------------------------------------------------------------------
    always @(*) dm_data_in = dmem[dm_addr_out[9:2]];

    // -------------------------------------------------------------------------
    // Data memory - clocked byte-masked write
    // -------------------------------------------------------------------------
    always @(posedge clk_in) begin
        if (dm_wren_out) begin
            if (dm_mask_out[0]) dmem[dm_addr_out[9:2]][7:0]   <= dm_data_out[7:0];
            if (dm_mask_out[1]) dmem[dm_addr_out[9:2]][15:8]  <= dm_data_out[15:8];
            if (dm_mask_out[2]) dmem[dm_addr_out[9:2]][23:16] <= dm_data_out[23:16];
            if (dm_mask_out[3]) dmem[dm_addr_out[9:2]][31:24] <= dm_data_out[31:24];
        end
    end

    // -------------------------------------------------------------------------
    // Task: initialize
    // -------------------------------------------------------------------------
    task initialize;
        integer i;
        begin
            rst_in = 1'b1;
            for (i = 0; i < 64;  i = i + 1) imem[i] = 32'h0000_0013; // NOP
            for (i = 0; i < 256; i = i + 1) dmem[i] = 32'b0;
        end
    endtask

    // -------------------------------------------------------------------------
    // Task: apply_reset - hold rst for 2 posedges, deassert at negedge
    // -------------------------------------------------------------------------
    task apply_reset;
        begin
            @(posedge clk_in); // posedge 1: rst=1 → pc_reg=0
            @(posedge clk_in); // posedge 2: rst=1 → pc_reg=0
            @(negedge clk_in);
            rst_in = 1'b0;     // deassert - PC=0x00 stable at this negedge
        end
    endtask

    // -------------------------------------------------------------------------
    // Task: run_cycle
    // Display at negedge+#1 (current instr stable), then posedge (execute)
    // -------------------------------------------------------------------------
    task run_cycle;
        begin
            #1;
            $display("  PC=%h  INSTR=%h  DM_WR=%b  DM_ADDR=%h  DM_WDATA=%h  DM_MASK=%b",
                      instr_addr_out, instruction_in,
                      dm_wren_out, dm_addr_out, dm_data_out, dm_mask_out);
            @(posedge clk_in);
            @(negedge clk_in);
        end
    endtask

    // -------------------------------------------------------------------------
    // VCD dump
    // -------------------------------------------------------------------------
    initial begin
        $dumpfile("risc_v_core_tb.vcd");
        $dumpvars(0, risc_v_core_tb);
    end

    // -------------------------------------------------------------------------
    // Instruction encoding functions
    // -------------------------------------------------------------------------
    function [31:0] r_type;
        input [6:0] funct7; input [4:0] rs2, rs1;
        input [2:0] funct3; input [4:0] rd; input [6:0] opcode;
        r_type = {funct7, rs2, rs1, funct3, rd, opcode};
    endfunction

    function [31:0] i_type;
        input [11:0] imm; input [4:0] rs1;
        input [2:0] funct3; input [4:0] rd; input [6:0] opcode;
        i_type = {imm, rs1, funct3, rd, opcode};
    endfunction

    function [31:0] s_type;
        input [11:0] imm; input [4:0] rs2, rs1;
        input [2:0] funct3; input [6:0] opcode;
        s_type = {imm[11:5], rs2, rs1, funct3, imm[4:0], opcode};
    endfunction

    function [31:0] b_type;
        input [12:0] imm; input [4:0] rs2, rs1;
        input [2:0] funct3; input [6:0] opcode;
        b_type = {imm[12], imm[10:5], rs2, rs1, funct3, imm[4:1], imm[11], opcode};
    endfunction

    function [31:0] u_type;
        input [19:0] imm; input [4:0] rd; input [6:0] opcode;
        u_type = {imm, rd, opcode};
    endfunction

    function [31:0] j_type;
        input [20:0] imm; input [4:0] rd; input [6:0] opcode;
        j_type = {imm[20], imm[10:1], imm[11], imm[19:12], rd, opcode};
    endfunction

    // -------------------------------------------------------------------------
    // Stimulus
    // -------------------------------------------------------------------------
    initial begin
        initialize;

        // =============================================================
        // Load instruction memory
        // word addr = PC[7:2]
        // =============================================================

        // word 0  PC=0x00: ADDI x1, x0, 10
        imem[0]  = i_type(12'd10, 5'd0, 3'b000, 5'd1, 7'b0010011);

        // word 1  PC=0x04: ADDI x2, x0, 20
        imem[1]  = i_type(12'd20, 5'd0, 3'b000, 5'd2, 7'b0010011);

        // word 2  PC=0x08: ADD x3, x1, x2
        imem[2]  = r_type(7'b0000000, 5'd2, 5'd1, 3'b000, 5'd3, 7'b0110011);

        // word 3  PC=0x0C: SUB x4, x2, x1
        imem[3]  = r_type(7'b0100000, 5'd1, 5'd2, 3'b000, 5'd4, 7'b0110011);

        // word 4  PC=0x10: AND x5, x1, x2
        imem[4]  = r_type(7'b0000000, 5'd2, 5'd1, 3'b111, 5'd5, 7'b0110011);

        // word 5  PC=0x14: OR x6, x1, x2
        imem[5]  = r_type(7'b0000000, 5'd2, 5'd1, 3'b110, 5'd6, 7'b0110011);

        // word 6  PC=0x18: SW x1, 0(x0)
        imem[6]  = s_type(12'd0, 5'd1, 5'd0, 3'b010, 7'b0100011);

        // word 7  PC=0x1C: LW x7, 0(x0)
        imem[7]  = i_type(12'd0, 5'd0, 3'b010, 5'd7, 7'b0000011);

        // word 8  PC=0x20: BEQ x1, x1, +8  → branch to 0x28 (skip word9)
        imem[8]  = b_type(13'd8, 5'd1, 5'd1, 3'b000, 7'b1100011);

        // word 9  PC=0x24: ADDI x10,x0,99  → SKIPPED by BEQ
        imem[9]  = i_type(12'd99, 5'd0, 3'b000, 5'd10, 7'b0010011);

        // word 10 PC=0x28: BNE x1, x2, +8  → branch to 0x30 (skip word11, x1!=x2)
        imem[10] = b_type(13'd8, 5'd2, 5'd1, 3'b001, 7'b1100011);

        // word 11 PC=0x2C: ADDI x10,x0,88  → SKIPPED by BNE
        imem[11] = i_type(12'd88, 5'd0, 3'b000, 5'd10, 7'b0010011);

        // word 12 PC=0x30: ADDI x11, x0, 5  → x11 = 5 (for BLT/BGE tests)
        imem[12] = i_type(12'd5, 5'd0, 3'b000, 5'd11, 7'b0010011);

        // word 13 PC=0x34: BLT x11, x1, +8  → branch to 0x3C (5<10), skip word14
        imem[13] = b_type(13'd8, 5'd1, 5'd11, 3'b100, 7'b1100011);

        // word 14 PC=0x38: ADDI x10,x0,77   → SKIPPED by BLT
        imem[14] = i_type(12'd77, 5'd0, 3'b000, 5'd10, 7'b0010011);

        // word 15 PC=0x3C: BGE x1, x11, +8  → branch to 0x44 (10>=5), skip word16
        imem[15] = b_type(13'd8, 5'd11, 5'd1, 3'b101, 7'b1100011);

        // word 16 PC=0x40: ADDI x10,x0,66   → SKIPPED by BGE
        imem[16] = i_type(12'd66, 5'd0, 3'b000, 5'd10, 7'b0010011);

        // word 17 PC=0x44: JAL x8, +8  → x8=0x48, jump to 0x4C, skip word18
        imem[17] = j_type(21'd8, 5'd8, 7'b1101111);

        // word 18 PC=0x48: ADDI x10,x0,55   → SKIPPED by JAL
        imem[18] = i_type(12'd55, 5'd0, 3'b000, 5'd10, 7'b0010011);

        // word 19 PC=0x4C: LUI x9, 0xABCDE  → x9 = 0xABCDE000
        imem[19] = u_type(20'hABCDE, 5'd9, 7'b0110111);

        // word 20 PC=0x50: AUIPC x10, 1  → x10 = PC + 0x1000 = 0x1050
        imem[20] = u_type(20'd1, 5'd10, 7'b0010111);

        apply_reset;

        // first negedge after reset - PC=0x00 stable, display TC1
        $display("=== TC1  : ADDI x1, x0, 10    →  x1=0x0000000a ===");
        run_cycle;

        $display("=== TC2  : ADDI x2, x0, 20    →  x2=0x00000014 ===");
        run_cycle;

        $display("=== TC3  : ADD x3, x1, x2     →  x3=0x0000001e ===");
        run_cycle;

        $display("=== TC4  : SUB x4, x2, x1     →  x4=0x0000000a ===");
        run_cycle;

        $display("=== TC5  : AND x5, x1, x2     →  x5=0x00000000 ===");
        run_cycle;

        $display("=== TC6  : OR x6, x1, x2      →  x6=0x0000001e ===");
        run_cycle;

        $display("=== TC7  : SW x1, 0(x0)       →  dmem[0]=0x0000000a ===");
        run_cycle;
        $display("           dmem[0]=%h  (expect 0000000a)", dmem[0]);

        $display("=== TC8  : LW x7, 0(x0)       →  x7=0x0000000a ===");
        run_cycle;

        $display("=== TC9  : BEQ x1,x1,+8       →  branch taken, PC=0x28 (word9 skipped) ===");
        run_cycle;

        $display("=== TC10 : BNE x1,x2,+8       →  branch taken, PC=0x30 (word11 skipped) ===");
        run_cycle;

        $display("=== TC11 : ADDI x11, x0, 5    →  x11=0x00000005 ===");
        run_cycle;

        $display("=== TC12 : BLT x11,x1,+8      →  branch taken (5<10), PC=0x3C (word14 skipped) ===");
        run_cycle;

        $display("=== TC13 : BGE x1,x11,+8      →  branch taken (10>=5), PC=0x44 (word16 skipped) ===");
        run_cycle;

        $display("=== TC14 : JAL x8,+8           →  x8=0x48, PC=0x4C (word18 skipped) ===");
        run_cycle;

        $display("=== TC15 : LUI x9, 0xABCDE    →  x9=0xabcde000 ===");
        run_cycle;

        $display("=== TC16 : AUIPC x10, 1       →  x10=0x00001050 ===");
        run_cycle;

        $display("=== Simulation complete ===");
        $finish;
    end

endmodule