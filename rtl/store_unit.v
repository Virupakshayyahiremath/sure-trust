module store_unit (
    input         dm_wren_in,
    input  [1:0]  func3_in,           // 00=SB, 01=SH, 10=SW
    input  [31:0] added_data_in,      // memory address from imm adder
    input  [31:0] src_data2_in,       // rs2 data to store

    output [31:0] dm_addr_out,
    output reg [31:0] dm_wrdata_out,
    output reg [3:0]  dm_wrmask_out, //which byte lanes to write (1=write, 0=ignore)
    output        dm_wren_out
);

    // address and write enable pass straight through
    assign dm_addr_out = added_data_in;
    assign dm_wren_out = dm_wren_in;

    always @(*) begin
        case (func3_in)

            //--------------------------------------------------
            // SB — Store Byte
            // select byte lane from addr[1:0] using explicit case
            // avoids width-expand warning from variable shift
            //--------------------------------------------------
            2'b00: begin
                dm_wrmask_out = 4'b0001 << added_data_in[1:0];
                case (added_data_in[1:0])
                    2'b00: dm_wrdata_out = {24'b0,              src_data2_in[7:0]};
                    2'b01: dm_wrdata_out = {16'b0, src_data2_in[7:0],  8'b0};
                    2'b10: dm_wrdata_out = { 8'b0, src_data2_in[7:0], 16'b0};
                    2'b11: dm_wrdata_out = {       src_data2_in[7:0], 24'b0};
                endcase
            end

            //--------------------------------------------------
            // SH — Store Halfword
            // addr[1]=0 → lower half [15:0], mask=0011
            // addr[1]=1 → upper half [31:16], mask=1100
            //--------------------------------------------------
            2'b01: begin
                if (added_data_in[1]) begin
                    dm_wrdata_out = {src_data2_in[15:0], 16'b0};
                    dm_wrmask_out = 4'b1100;
                end else begin
                    dm_wrdata_out = {16'b0, src_data2_in[15:0]};
                    dm_wrmask_out = 4'b0011;
                end
            end

            //--------------------------------------------------
            // SW — Store Word
            // full 32-bit write, all byte lanes enabled
            //--------------------------------------------------
            2'b10: begin
                dm_wrdata_out = src_data2_in;
                dm_wrmask_out = 4'b1111;
            end

            //--------------------------------------------------
            // Default
            //--------------------------------------------------
            default: begin
                dm_wrdata_out = 32'b0;
                dm_wrmask_out = 4'b0000;
            end

        endcase
    end

endmodule