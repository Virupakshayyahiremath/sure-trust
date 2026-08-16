module store_unit_tb;
    reg         dm_wren_in;
    reg  [1:0]  func3_in;
    reg  [31:0] added_data_in;
    reg  [31:0] src_data2_in;

    wire [31:0] dm_addr_out;
    wire [31:0] dm_wrdata_out;
    wire [3:0]  dm_wrmask_out;
    wire        dm_wren_out;

    store_unit DUT (
        .dm_wren_in    (dm_wren_in),
        .func3_in      (func3_in),
        .added_data_in (added_data_in),
        .src_data2_in  (src_data2_in),
        .dm_addr_out   (dm_addr_out),
        .dm_wrdata_out (dm_wrdata_out),
        .dm_wrmask_out (dm_wrmask_out),
        .dm_wren_out   (dm_wren_out)
    );


    task apply_inputs (
        input         wren,
        input  [1:0]  func3,
        input  [31:0] addr,
        input  [31:0] data
    );
        begin
            dm_wren_in    = wren;
            func3_in      = func3;
            added_data_in = addr;
            src_data2_in  = data;
            #10;
        end
    endtask

    initial begin
        $dumpfile("store_unit_tb.vcd");
        $dumpvars(0, store_unit_tb);
    end

    initial begin

        dm_wren_in    = 0;
        func3_in      = 2'b0;
        added_data_in = 32'b0;
        src_data2_in  = 32'b0;
        #10;

        //==================================================
        // SW — Store Word (func3=10)
        // mask=1111, data passed through as-is
        //==================================================
        $display("=== SW (Store Word) ===");

        apply_inputs(1'b1, 2'b10, 32'h0000_0100, 32'hDEAD_BEEF);
        $display("SW   : addr=%h wrdata=%h mask=%b wren=%b (expect deadbeef 1111 1)",
                  dm_addr_out, dm_wrdata_out, dm_wrmask_out, dm_wren_out);

        apply_inputs(1'b1, 2'b10, 32'h0000_0200, 32'h1234_5678);
        $display("SW   : addr=%h wrdata=%h mask=%b wren=%b (expect 12345678 1111 1)",
                  dm_addr_out, dm_wrdata_out, dm_wrmask_out, dm_wren_out);

        //==================================================
        // SH — Store Halfword (func3=01)
        // addr[1]=0 → lower half, mask=0011, data in [15:0]
        // addr[1]=1 → upper half, mask=1100, data in [31:16]
        //==================================================
        $display("=== SH (Store Halfword) ===");

        // addr[1]=0 → lower halfword lane
        apply_inputs(1'b1, 2'b01, 32'h0000_0100, 32'h0000_ABCD);
        $display("SH lo: addr=%h wrdata=%h mask=%b wren=%b (expect 0000abcd 0011 1)",
                  dm_addr_out, dm_wrdata_out, dm_wrmask_out, dm_wren_out);

        // addr[1]=1 → upper halfword lane
        apply_inputs(1'b1, 2'b01, 32'h0000_0102, 32'h0000_ABCD);
        $display("SH hi: addr=%h wrdata=%h mask=%b wren=%b (expect abcd0000 1100 1)",
                  dm_addr_out, dm_wrdata_out, dm_wrmask_out, dm_wren_out);

        //==================================================
        // SB — Store Byte (func3=00)
        // addr[1:0] selects byte lane 0-3
        // mask shifts accordingly
        //==================================================
        $display("=== SB (Store Byte) ===");

        // addr[1:0]=00 → byte lane 0, mask=0001
        apply_inputs(1'b1, 2'b00, 32'h0000_0100, 32'h0000_00AB);
        $display("SB b0: addr=%h wrdata=%h mask=%b wren=%b (expect 000000ab 0001 1)",
                  dm_addr_out, dm_wrdata_out, dm_wrmask_out, dm_wren_out);

        // addr[1:0]=01 → byte lane 1, mask=0010
        apply_inputs(1'b1, 2'b00, 32'h0000_0101, 32'h0000_00AB);
        $display("SB b1: addr=%h wrdata=%h mask=%b wren=%b (expect 0000ab00 0010 1)",
                  dm_addr_out, dm_wrdata_out, dm_wrmask_out, dm_wren_out);

        // addr[1:0]=10 → byte lane 2, mask=0100
        apply_inputs(1'b1, 2'b00, 32'h0000_0102, 32'h0000_00AB);
        $display("SB b2: addr=%h wrdata=%h mask=%b wren=%b (expect 00ab0000 0100 1)",
                  dm_addr_out, dm_wrdata_out, dm_wrmask_out, dm_wren_out);

        // addr[1:0]=11 → byte lane 3, mask=1000
        apply_inputs(1'b1, 2'b00, 32'h0000_0103, 32'h0000_00AB);
        $display("SB b3: addr=%h wrdata=%h mask=%b wren=%b (expect ab000000 1000 1)",
                  dm_addr_out, dm_wrdata_out, dm_wrmask_out, dm_wren_out);

        //==================================================
        // DM_WrEn passthrough check
        // wren=0 → dm_wren_out=0
        //==================================================
        $display("=== WrEn passthrough ===");

        apply_inputs(1'b0, 2'b10, 32'h0000_0100, 32'hDEAD_BEEF);
        $display("WrEn=0: addr=%h wren=%b (expect 0)",
                  dm_addr_out, dm_wren_out);

        apply_inputs(1'b1, 2'b10, 32'h0000_0100, 32'hDEAD_BEEF);
        $display("WrEn=1: addr=%h wren=%b (expect 1)",
                  dm_addr_out, dm_wren_out);

        //==================================================
        // Address passthrough check
        //==================================================
        $display("=== Address passthrough ===");

        apply_inputs(1'b1, 2'b10, 32'hCAFE_0000, 32'h1234_5678);
        $display("Addr : dm_addr_out=%h (expect cafe0000)", dm_addr_out);

        $display("=== Simulation complete ===");
        $finish;
    end

endmodule