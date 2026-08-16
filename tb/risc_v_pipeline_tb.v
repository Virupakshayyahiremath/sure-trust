// =============================================================================
// RV32I 5-Stage Pipeline — Task-Based Testbench
//
// Key difference from single-cycle TB:
//   Each instruction takes 5 cycles to complete (IF→ID→EX→MEM→WB)
//   Hazard stalls add extra cycles automatically (handled by hazard unit)
//   Results are checked AFTER enough drain cycles, not instruction by instruction
//
// Test program covers:
//   Group 1 — Basic ALU (no hazards, spaced with NOPs)
//   Group 2 — RAW hazard (back-to-back, forwarding required)
//   Group 3 — Load-use hazard (stall required)
//   Group 4 — Store + Load
//   Group 5 — Branch (BEQ, BNE, BLT, BGE)
//   Group 6 — JAL
//   Group 7 — LUI, AUIPC
// =============================================================================

module risc_v_pipeline_tb;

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
    reg [31:0] imem [0:127];
    reg [31:0] dmem [0:255];

    // -------------------------------------------------------------------------
    // DUT instantiation
    // -------------------------------------------------------------------------
    risc_v_pipeline DUT (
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
    // Instruction memory — combinational fetch
    // -------------------------------------------------------------------------
    always @(*) instruction_in = imem[instr_addr_out[8:2]];

    // -------------------------------------------------------------------------
    // Data memory — combinational read
    // -------------------------------------------------------------------------
    always @(*) dm_data_in = dmem[dm_addr_out[9:2]];

    // -------------------------------------------------------------------------
    // Data memory — clocked byte-masked write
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
            for (i = 0; i < 128; i = i + 1) imem[i] = 32'h0000_0013; // NOP
            for (i = 0; i < 256; i = i + 1) dmem[i] = 32'b0;
        end
    endtask

    // -------------------------------------------------------------------------
    // Task: apply_reset
    // Hold rst for 2 posedges, deassert at negedge — same as single-cycle
    // -------------------------------------------------------------------------
    task apply_reset;
        begin
            @(posedge clk_in);
            @(posedge clk_in);
            @(negedge clk_in);
            rst_in = 1'b0;
        end
    endtask

    // -------------------------------------------------------------------------
    // Task: run_cycle
    // Advance one clock cycle and display pipeline state
    // Shows what is currently in the IF stage (PC and instruction being fetched)
    // -------------------------------------------------------------------------
    task run_cycle;
        begin
            #1;
            $display("  CLK  PC_F=%h  INSTR_F=%h  | DM_WR=%b DM_ADDR=%h DM_WDATA=%h",
                      instr_addr_out, instruction_in,
                      dm_wren_out, dm_addr_out, dm_data_out);
            @(posedge clk_in);
            @(negedge clk_in);
        end
    endtask

    // -------------------------------------------------------------------------
    // Task: drain_pipeline
    // Run N extra cycles after last instruction to let pipeline drain to WB
    // 4 extra cycles minimum to push last instruction through all stages
    // -------------------------------------------------------------------------
    task drain_pipeline;
        input integer n;
        integer i;
        begin
            for (i = 0; i < n; i = i + 1) begin
                @(posedge clk_in);
                @(negedge clk_in);
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // Task: check_dmem
    // Check data memory word at byte address, display pass/fail
    // -------------------------------------------------------------------------
    task check_dmem(input [9:0] byte_addr, input [31:0] expected, input [63:0] label = "dmem_chk");
        begin
            if (dmem[byte_addr[9:2]] === expected)
                $display("  PASS dmem[%0h]=%h  (expect %h) %0s",
                      byte_addr, dmem[byte_addr[9:2]], expected, label);
            else
                $display("  FAIL dmem[%0h]=%h  (expect %h) <<< %0s",
                          byte_addr, dmem[byte_addr[9:2]], expected, label);
        end
    endtask

    // -------------------------------------------------------------------------
    // VCD dump
    // -------------------------------------------------------------------------
    initial begin
        $dumpfile("risc_v_pipeline_tb.vcd");
        $dumpvars(0, risc_v_pipeline_tb);
    end

    // -------------------------------------------------------------------------
    // Instruction encoding functions — identical to single-cycle TB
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

    // =========================================================================
    // Stimulus
    // =========================================================================
    initial begin
        initialize;

        // =====================================================================
        // INSTRUCTION MEMORY LAYOUT
        // =====================================================================
        // ---- Group 1: Basic ALU — NOPs between to avoid hazards ----
        // These test the basic pipeline flow without hazard complexity
        // word 0  PC=0x00
        imem[0]  = i_type(12'd10,  5'd0, 3'b000, 5'd1,  7'b0010011); // ADDI x1,x0,10
        imem[1]  = 32'h0000_0013;                                      // NOP
        imem[2]  = 32'h0000_0013;                                      // NOP
        imem[3]  = 32'h0000_0013;                                      // NOP
        imem[4]  = i_type(12'd20,  5'd0, 3'b000, 5'd2,  7'b0010011); // ADDI x2,x0,20
        imem[5]  = 32'h0000_0013;                                      // NOP
        imem[6]  = 32'h0000_0013;                                      // NOP
        imem[7]  = 32'h0000_0013;                                      // NOP

        // ---- Group 2: RAW hazard — forwarding test ----
        // Back-to-back: ADDI writes x3, then ADD reads x3 immediately
        // Hazard unit must forward alu_result_m → ALU operand
        imem[8]  = i_type(12'd5,   5'd0, 3'b000, 5'd3,  7'b0010011); // ADDI x3,x0,5
        imem[9]  = r_type(7'b0000000, 5'd3, 5'd1, 3'b000, 5'd4, 7'b0110011); // ADD x4,x1,x3 (RAW x3)
        imem[10] = r_type(7'b0100000, 5'd1, 5'd4, 3'b000, 5'd5, 7'b0110011); // SUB x5,x4,x1 (RAW x4)
        imem[11] = 32'h0000_0013;                                      // NOP

        // ---- Group 3: Load-use hazard — stall test ----
        // SW x1 to dmem[0], then LW immediately followed by ADD (load-use)
        imem[12] = s_type(12'd0, 5'd1, 5'd0, 3'b010, 7'b0100011);    // SW x1,0(x0) → dmem[0]=10
        imem[13] = 32'h0000_0013;                                      // NOP (let SW reach MEM)
        imem[14] = 32'h0000_0013;                                      // NOP
        imem[15] = i_type(12'd0,  5'd0, 3'b010, 5'd6,  7'b0000011);  // LW x6,0(x0) → x6=10
        imem[16] = r_type(7'b0000000, 5'd2, 5'd6, 3'b000, 5'd7, 7'b0110011); // ADD x7,x6,x2 (load-use x6→stall)
        imem[17] = 32'h0000_0013;                                      // NOP

        // ---- Group 4: AND, OR ----
        imem[18] = r_type(7'b0000000, 5'd2, 5'd1, 3'b111, 5'd8,  7'b0110011); // AND x8,x1,x2
        imem[19] = r_type(7'b0000000, 5'd2, 5'd1, 3'b110, 5'd9,  7'b0110011); // OR  x9,x1,x2
        imem[20] = 32'h0000_0013;
        imem[21] = 32'h0000_0013;
        imem[22] = 32'h0000_0013;

        // ---- Group 5: Branch tests ----
        // BEQ x1,x1,+8 → taken, skip imem[24]
        imem[23] = b_type(13'd8,  5'd1,  5'd1,  3'b000, 7'b1100011); // BEQ x1,x1,+8 (taken)
        imem[24] = i_type(12'd99, 5'd0,  3'b000, 5'd10, 7'b0010011); // ADDI x10,x0,99 (SKIPPED)
        // lands at imem[25]
        imem[25] = b_type(13'd8,  5'd2,  5'd1,  3'b001, 7'b1100011); // BNE x1,x2,+8 (taken, x1≠x2)
        imem[26] = i_type(12'd88, 5'd0,  3'b000, 5'd10, 7'b0010011); // ADDI x10,x0,88 (SKIPPED)
        // lands at imem[27]
        imem[27] = i_type(12'd5,  5'd0,  3'b000, 5'd11, 7'b0010011); // ADDI x11,x0,5
        imem[28] = 32'h0000_0013;
        imem[29] = 32'h0000_0013;
        imem[30] = 32'h0000_0013;
        imem[31] = b_type(13'd8,  5'd1,  5'd11, 3'b100, 7'b1100011); // BLT x11,x1,+8 (5<10, taken)
        imem[32] = i_type(12'd77, 5'd0,  3'b000, 5'd10, 7'b0010011); // ADDI x10,x0,77 (SKIPPED)
        // lands at imem[33]
        imem[33] = b_type(13'd8,  5'd11, 5'd1,  3'b101, 7'b1100011); // BGE x1,x11,+8 (10≥5, taken)
        imem[34] = i_type(12'd66, 5'd0,  3'b000, 5'd10, 7'b0010011); // ADDI x10,x0,66 (SKIPPED)
        // lands at imem[35]

        // ---- Group 6: JAL ----
        imem[35] = j_type(21'd8, 5'd12, 7'b1101111);                  // JAL x12,+8 → x12=PC+4, jump to imem[37]
        imem[36] = i_type(12'd55, 5'd0, 3'b000, 5'd10, 7'b0010011);  // ADDI x10,x0,55 (SKIPPED)
        // lands at imem[37]

        // ---- Group 7: LUI, AUIPC ----
        imem[37] = u_type(20'hABCDE, 5'd13, 7'b0110111);              // LUI x13,0xABCDE → x13=0xABCDE000
        imem[38] = u_type(20'd1,     5'd14, 7'b0010111);              // AUIPC x14,1 → x14=PC+0x1000

        // ---- Trailing NOPs to drain pipeline ----
        imem[39] = 32'h0000_0013;
        imem[40] = 32'h0000_0013;
        imem[41] = 32'h0000_0013;
        imem[42] = 32'h0000_0013;
        imem[43] = 32'h0000_0013;

        apply_reset;

        // =====================================================================
        // Run the pipeline — cycle by cycle display
        // Pipeline fills over first 4 cycles before first result appears
        // =====================================================================

        $display("");
        $display("======================================================");
        $display("  Group 1: Basic ALU — ADDI x1=10, ADDI x2=20");
        $display("  (NOPs between to avoid hazards)");
        $display("======================================================");
        repeat(8) run_cycle;    // imem[0..7]: ADDI x1, NOPs, ADDI x2, NOPs

        $display("");
        $display("======================================================");
        $display("  Group 2: RAW Hazard — Forwarding");
        $display("  ADDI x3=5, ADD x4=x1+x3 (fwd x3), SUB x5=x4-x1 (fwd x4)");
        $display("======================================================");
        repeat(4) run_cycle;    // imem[8..11]

        $display("");
        $display("======================================================");
        $display("  Group 3: Load-Use Hazard — Stall");
        $display("  SW dmem[0]=x1, LW x6=dmem[0], ADD x7=x6+x2 (stall 1 cycle)");
        $display("======================================================");
        repeat(7) run_cycle;    // imem[12..17] + 1 stall cycle

        $display("");
        $display("======================================================");
        $display("  Group 4: AND, OR");
        $display("======================================================");
        repeat(5) run_cycle;    // imem[18..22]

        $display("");
        $display("======================================================");
        $display("  Group 5: Branch Tests");
        $display("  BEQ taken, BNE taken, BLT taken, BGE taken");
        $display("======================================================");
        // Each branch flushes 2 cycles (branch penalty)
        // BEQ at imem[23]: 1 instr + 2 flush = 3 cycles to clear
        // BNE at imem[25]: same
        // ADDI x11 at imem[27] + NOPs
        // BLT at imem[31]: same
        // BGE at imem[33]: same
        repeat(20) run_cycle;

        $display("");
        $display("======================================================");
        $display("  Group 6: JAL");
        $display("======================================================");
        repeat(4) run_cycle;

        $display("");
        $display("======================================================");
        $display("  Group 7: LUI, AUIPC");
        $display("======================================================");
        repeat(4) run_cycle;

        // =====================================================================
        // Drain remaining instructions through pipeline
        // =====================================================================
        $display("");
        $display("--- Draining pipeline (4 cycles) ---");
        drain_pipeline(4);

        // =====================================================================
        // RESULT CHECKS
        // Check dmem for SW result
        // Register file results visible via waveform (pipeline has no direct
        // register read port in TB — check via DM_ADDR which reflects ALU result)
        // =====================================================================
        $display("");
        $display("======================================================");
        $display("  RESULT CHECKS");
        $display("======================================================");

        // SW x1,0(x0) → dmem[0] should = 10
        check_dmem(10'd0, 32'h0000_000a);

        $display("");
        $display("  Expected register values (verify in waveform):");
        $display("  x1  = 0x0000000a  (ADDI x1,x0,10)");
        $display("  x2  = 0x00000014  (ADDI x2,x0,20)");
        $display("  x3  = 0x00000005  (ADDI x3,x0,5)");
        $display("  x4  = 0x0000000f  (ADD x4,x1,x3 = 10+5 via forward)");
        $display("  x5  = 0x00000005  (SUB x5,x4,x1 = 15-10 via forward)");
        $display("  x6  = 0x0000000a  (LW x6,0(x0) = dmem[0] = 10)");
        $display("  x7  = 0x0000001e  (ADD x7,x6,x2 = 10+20 via load-use stall)");
        $display("  x8  = 0x00000000  (AND x8,x1,x2 = 10&20 = 0)");
        $display("  x9  = 0x0000001e  (OR  x9,x1,x2 = 10|20 = 30)");
        $display("  x11 = 0x00000005  (ADDI x11,x0,5)");
        $display("  x12 = JAL link address (PC+4 of JAL instruction)");
        $display("  x13 = 0xabcde000  (LUI x13,0xABCDE)");
        $display("  x14 = PC_of_AUIPC + 0x1000");
        $display("  x10 = 0x00000000  (unchanged — all trap instrs skipped)");

        $display("");
        $display("=== Simulation complete ===");
        $finish;
    end

endmodule