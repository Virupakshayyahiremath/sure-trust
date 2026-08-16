module imm_adder_tb;
    reg         ladder_src_in;
    reg  [31:0] pc_in;
    reg  [31:0] src_data1_in;
    reg  [31:0] imm_data_in;
    wire [31:0] added_data_out;

    imm_adder DUT (
        .ladder_src_in  (ladder_src_in),
        .pc_in          (pc_in),
        .src_data1_in   (src_data1_in),
        .imm_data_in    (imm_data_in),
        .added_data_out (added_data_out)
    );

    task apply_inputs (
        input         ladder_src,
        input  [31:0] pc,
        input  [31:0] src_data1,
        input  [31:0] imm_data
    );
        begin
            ladder_src_in = ladder_src;
            pc_in         = pc;
            src_data1_in  = src_data1;
            imm_data_in   = imm_data;
            #10;
        end
    endtask

    initial begin
        $dumpfile("imm_adder_tb.vcd");
        $dumpvars(0, imm_adder_tb);
    end


    initial begin
        ladder_src_in = 0;
        pc_in         = 32'b0;
        src_data1_in  = 32'b0;
        imm_data_in   = 32'b0;
        #10;

        //==================================================
        // ladder_src_in = 0 → operand A = Src_Data1_In (RD1)
        // Used by: R-type, I-type ALU, LOAD, STORE, JALR
        //==================================================
        $display("=== ladder_src=0 : operand A = Src_Data1_In ===");

        // Basic addition: RD1 + imm
        apply_inputs(1'b0, 32'h0000_0010, 32'h0000_0004, 32'h0000_0008);
        $display("RD1+imm  : src_data1=%h imm=%h added=%h (expect 0000000c)",
                  src_data1_in, imm_data_in, added_data_out);

        // JALR: rs1 + imm → jump target
        apply_inputs(1'b0, 32'h0000_0020, 32'h0000_0100, 32'h0000_0004);
        $display("JALR     : src_data1=%h imm=%h added=%h (expect 00000104)",
                  src_data1_in, imm_data_in, added_data_out);

        // LOAD: rs1 + imm → memory address
        apply_inputs(1'b0, 32'h0000_0030, 32'h0000_1000, 32'h0000_0010);
        $display("LOAD     : src_data1=%h imm=%h added=%h (expect 00001010)",
                  src_data1_in, imm_data_in, added_data_out);

        // STORE: rs1 + imm → memory address
        apply_inputs(1'b0, 32'h0000_0040, 32'h0000_2000, 32'h0000_0020);
        $display("STORE    : src_data1=%h imm=%h added=%h (expect 00002020)",
                  src_data1_in, imm_data_in, added_data_out);

        // Negative immediate (signed offset): rs1 + (-4)
        apply_inputs(1'b0, 32'h0000_0050, 32'h0000_0010, 32'hFFFF_FFFC);
        $display("RD1+neg  : src_data1=%h imm=%h added=%h (expect 0000000c)",
                  src_data1_in, imm_data_in, added_data_out);

        // Zero immediate
        apply_inputs(1'b0, 32'h0000_0060, 32'h0000_ABCD, 32'h0000_0000);
        $display("RD1+0    : src_data1=%h imm=%h added=%h (expect 0000abcd)",
                  src_data1_in, imm_data_in, added_data_out);

        //==================================================
        // ladder_src_in = 1 → operand A = PC_In
        // Used by: JAL, AUIPC, BRANCH (PC + imm → target)
        //==================================================
        $display("=== ladder_src=1 : operand A = PC_In ===");

        // JAL: PC + J-imm → jump target
        apply_inputs(1'b1, 32'h0000_0100, 32'h0000_DEAD, 32'h0000_0020);
        $display("JAL      : pc=%h imm=%h added=%h (expect 00000120)",
                  pc_in, imm_data_in, added_data_out);

        // AUIPC: PC + U-imm
        apply_inputs(1'b1, 32'h0000_0200, 32'h0000_DEAD, 32'h0001_0000);
        $display("AUIPC    : pc=%h imm=%h added=%h (expect 00010200)",
                  pc_in, imm_data_in, added_data_out);

        // BRANCH: PC + B-imm → branch target
        apply_inputs(1'b1, 32'h0000_0300, 32'h0000_DEAD, 32'h0000_000C);
        $display("BRANCH   : pc=%h imm=%h added=%h (expect 0000030c)",
                  pc_in, imm_data_in, added_data_out);

        // Negative branch offset: PC + (-8) → PC - 8
        apply_inputs(1'b1, 32'h0000_0300, 32'h0000_DEAD, 32'hFFFF_FFF8);
        $display("BR back  : pc=%h imm=%h added=%h (expect 000002f8)",
                  pc_in, imm_data_in, added_data_out);

        // Zero immediate: PC + 0 = PC
        apply_inputs(1'b1, 32'h0000_0400, 32'h0000_DEAD, 32'h0000_0000);
        $display("PC+0     : pc=%h imm=%h added=%h (expect 00000400)",
                  pc_in, imm_data_in, added_data_out);

        //==================================================
        // Mux select check — verify ladder_src_in switches correctly
        // Same pc and src_data1, toggle ladder_src_in
        //==================================================
        $display("=== Mux select check ===");

        apply_inputs(1'b0, 32'h0000_AAAA, 32'h0000_1111, 32'h0000_0004);
        $display("src=0    : added=%h (expect 00001115 -- uses src_data1)",
                  added_data_out);

        apply_inputs(1'b1, 32'h0000_AAAA, 32'h0000_1111, 32'h0000_0004);
        $display("src=1    : added=%h (expect 0000aaae -- uses pc)",
                  added_data_out);

        $display("=== Simulation complete ===");
        $finish;
    end

endmodule