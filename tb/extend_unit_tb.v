module extend_unit_tb;
    reg  [31:7] instr_in;
    reg  [2:0]  imm_type_in;
    wire [31:0] imm_out;

    extend_unit DUT (
        .instr_in    (instr_in),
        .imm_type_in (imm_type_in),
        .imm_out     (imm_out)
    );

    task apply_imm (
        input [31:7] instr,
        input [2:0]  imm_type
    );
        begin
            instr_in    = instr;
            imm_type_in = imm_type;
            #10;
        end
    endtask

    initial begin
        $dumpfile("extend_unit_tb.vcd");
        $dumpvars(0, extend_unit_tb);
    end

    initial begin

        instr_in    = 25'b0;
        imm_type_in = 3'b0;
        #10;

        //==================================================
        // I-Type  imm_type = 000
        // imm[11:0] = inst[31:20]
        // sign extended by inst[31]
        //==================================================
        $display("=== I-Type ===");

        // Positive immediate: inst[31:20] = 12'h014 (+20)
        // inst[31]=0 → zero sign extension
        // inst[31:7] = {0, 00000010100, 00000, ...}
        apply_imm(25'b0_00000010100_00000_000_00000, 3'b000);
        $display("I+ : instr[31:20]=%b  imm_out=%h (expect 00000014)",
                  instr_in[31:20], imm_out);

        // Negative immediate: inst[31:20] = 12'hFFF (-1)
        // inst[31]=1 → ones sign extension → imm_out = FFFFFFFF
        apply_imm(25'b1_11111111111_00000_000_00000, 3'b000);
        $display("I- : instr[31:20]=%b  imm_out=%h (expect ffffffff)",
                  instr_in[31:20], imm_out);

        // Zero immediate
        apply_imm(25'b0_00000000000_00000_000_00000, 3'b000);
        $display("I0 : instr[31:20]=%b  imm_out=%h (expect 00000000)",
                  instr_in[31:20], imm_out);

        //==================================================
        // S-Type  imm_type = 001
        // imm[11:5] = inst[31:25]
        // imm[4:0]  = inst[11:7]
        // sign extended by inst[31]
        //==================================================
        $display("=== S-Type ===");

        // Positive: imm = 12'h01C (+28)
        // inst[31:25]=0000000, inst[11:7]=11100
        apply_imm(25'b0000000_00000_00000_000_11100, 3'b001);
        $display("S+ : inst[31:25]=%b inst[11:7]=%b  imm_out=%h (expect 0000001c)",
                  instr_in[31:25], instr_in[11:7], imm_out);

        // Negative: imm = 12'hFE0 (-32)
        // inst[31:25]=1111111, inst[11:7]=00000
        apply_imm(25'b1_111111_00000_00000_000_00000, 3'b001);
        $display("S- : inst[31:25]=%b inst[11:7]=%b  imm_out=%h (expect ffffffe0)",
                  instr_in[31:25], instr_in[11:7], imm_out);

        //==================================================
        // B-Type  imm_type = 010
        // imm[12]   = inst[31]
        // imm[11]   = inst[7]
        // imm[10:5] = inst[30:25]
        // imm[4:1]  = inst[11:8]
        // imm[0]    = 0 (always)
        // sign extended by inst[31]
        //==================================================
        $display("=== B-Type ===");

        // Positive: imm = 13'h00C (+12)
        // inst[31]=0, inst[7]=0, inst[30:25]=000000, inst[11:8]=0110
        apply_imm(25'b0_000000_00000_00000_000_0110_0, 3'b010);
        $display("B+ : imm_out=%h (expect 0000000c)",  imm_out);

        // Negative: imm = 13'h1FF8 (-8)
        // inst[31]=1, inst[7]=1, inst[30:25]=111111, inst[11:8]=1100
        apply_imm(25'b1_111111_00000_00000_000_1100_1, 3'b010);
        $display("B- : imm_out=%h (expect fffffff8)", imm_out);

        //==================================================
        // J-Type  imm_type = 011
        // imm[20]    = inst[31]
        // imm[19:12] = inst[19:12]
        // imm[11]    = inst[20]
        // imm[10:1]  = inst[30:21]
        // imm[0]     = 0 (always)
        // sign extended by inst[31]
        //==================================================
        $display("=== J-Type ===");

        // Positive: imm = 21'h0000C (+12)
        // inst[31]=0, inst[19:12]=00000000, inst[20]=0, inst[30:21]=0000000110
        apply_imm(25'b0_0000000110_0_00000000_00000, 3'b011);
        $display("J+ : imm_out=%h (expect 0000000c)", imm_out);

        // Negative: imm = 21'h1FFFF4 (-12)
        // inst[31]=1, inst[19:12]=11111111, inst[20]=1, inst[30:21]=1111111010
        apply_imm(25'b1_1111111010_1_11111111_00000, 3'b011);
        $display("J- : imm_out=%h (expect fffffff4)", imm_out);

        //==================================================
        // U-Type  imm_type = 100
        // imm[31:12] = inst[31:12]
        // imm[11:0]  = 0 (always)
        //==================================================
        $display("=== U-Type ===");

        // inst[31:12] = 20'hDEADB → imm_out = DEADB000
        apply_imm(25'b1101_1110_1010_1101_1011_00000, 3'b100);
        $display("U1 : inst[31:12]=%h  imm_out=%h (expect deadb000)",
                  instr_in[31:12], imm_out);

        // inst[31:12] = 20'h00001 → imm_out = 00001000
        apply_imm(25'b0000_0000_0000_0000_0001_00000, 3'b100);
        $display("U2 : inst[31:12]=%h  imm_out=%h (expect 00001000)",
                  instr_in[31:12], imm_out);

        //==================================================
        // Default — invalid imm_type → imm_out = 0
        //==================================================
        $display("=== Default (invalid imm_type) ===");

        apply_imm(25'b1_11111111111_11111_111_11111, 3'b111);
        $display("DEF: imm_type=111  imm_out=%h (expect 00000000)", imm_out);

        $display("=== Simulation complete ===");
        $finish;
    end

endmodule