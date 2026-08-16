module load_unit_tb;
    reg  [31:0] read_data_in;
    reg  [1:0]  load_size_in;
    reg         load_unsigned_in;

    wire [31:0] loaded_data_out;

    load_unit DUT (
        .read_data_in      (read_data_in),
        .load_size_in      (load_size_in),
        .load_unsigned_in  (load_unsigned_in),
        .loaded_data_out   (loaded_data_out)
    );

    task apply_inputs (
        input [31:0] rdata,
        input [1:0]  size,
        input        unsigned_load
    );
        begin
            read_data_in     = rdata;
            load_size_in     = size;
            load_unsigned_in = unsigned_load;
            #10;
        end
    endtask

    initial begin
        $dumpfile("load_unit_tb.vcd");
        $dumpvars(0, load_unit_tb);
    end

    initial begin

        read_data_in     = 32'b0;
        load_size_in     = 2'b0;
        load_unsigned_in = 1'b0;
        #10;

        //==================================================
        // LW — Load Word (size=10)
        // full 32-bit word, no extension needed
        //==================================================
        $display("=== LW (Load Word) ===");

        apply_inputs(32'hDEAD_BEEF, 2'b10, 1'b0);
        $display("LW   : rdata=%h loaded=%h (expect deadbeef)",
                  read_data_in, loaded_data_out);

        apply_inputs(32'h8000_0000, 2'b10, 1'b0);
        $display("LW   : rdata=%h loaded=%h (expect 80000000)",
                  read_data_in, loaded_data_out);

        //==================================================
        // LH — Load Halfword signed (size=01, unsigned=0)
        // sign extend bits[15:0]
        //==================================================
        $display("=== LH (Load Halfword Signed) ===");

        // positive halfword: bit[15]=0 → zero sign extension
        apply_inputs(32'hABCD_1234, 2'b01, 1'b0);
        $display("LH+  : rdata=%h loaded=%h (expect 00001234)",
                  read_data_in, loaded_data_out);

        // negative halfword: bit[15]=1 → ones sign extension
        apply_inputs(32'h0000_8ABC, 2'b01, 1'b0);
        $display("LH-  : rdata=%h loaded=%h (expect ffff8abc)",
                  read_data_in, loaded_data_out);

        //==================================================
        // LHU — Load Halfword Unsigned (size=01, unsigned=1)
        // zero extend bits[15:0]
        //==================================================
        $display("=== LHU (Load Halfword Unsigned) ===");

        // bit[15]=1 but unsigned → zero extended
        apply_inputs(32'hABCD_8ABC, 2'b01, 1'b1);
        $display("LHU  : rdata=%h loaded=%h (expect 00008abc)",
                  read_data_in, loaded_data_out);

        apply_inputs(32'hABCD_1234, 2'b01, 1'b1);
        $display("LHU  : rdata=%h loaded=%h (expect 00001234)",
                  read_data_in, loaded_data_out);

        //==================================================
        // LB — Load Byte signed (size=00, unsigned=0)
        // sign extend bits[7:0]
        //==================================================
        $display("=== LB (Load Byte Signed) ===");

        // positive byte: bit[7]=0 → zero sign extension
        apply_inputs(32'hABCD_EF12, 2'b00, 1'b0);
        $display("LB+  : rdata=%h loaded=%h (expect 00000012)",
                  read_data_in, loaded_data_out);

        // negative byte: bit[7]=1 → ones sign extension
        apply_inputs(32'hABCD_EF80, 2'b00, 1'b0);
        $display("LB-  : rdata=%h loaded=%h (expect ffffff80)",
                  read_data_in, loaded_data_out);

        apply_inputs(32'hABCD_EFFF, 2'b00, 1'b0);
        $display("LB-  : rdata=%h loaded=%h (expect ffffffff)",
                  read_data_in, loaded_data_out);

        //==================================================
        // LBU — Load Byte Unsigned (size=00, unsigned=1)
        // zero extend bits[7:0]
        //==================================================
        $display("=== LBU (Load Byte Unsigned) ===");

        // bit[7]=1 but unsigned → zero extended
        apply_inputs(32'hABCD_EF80, 2'b00, 1'b1);
        $display("LBU  : rdata=%h loaded=%h (expect 00000080)",
                  read_data_in, loaded_data_out);

        apply_inputs(32'hABCD_EFFF, 2'b00, 1'b1);
        $display("LBU  : rdata=%h loaded=%h (expect 000000ff)",
                  read_data_in, loaded_data_out);

        apply_inputs(32'hABCD_EF12, 2'b00, 1'b1);
        $display("LBU  : rdata=%h loaded=%h (expect 00000012)",
                  read_data_in, loaded_data_out);

        $display("=== Simulation complete ===");
        $finish;
    end

endmodule