module branch_unit (
    input  [31:0] src_data1_in,     // RD1 (rs1) from register file
    input  [31:0] src_data2_in,     // RD2 (rs2) from register file
    input  [7:0]  branch_cond_in,   // one-hot branch condition from control unit
                                    // bit0: BEQ
                                    // bit1: BNE
                                    // bit2: BLT
                                    // bit3: BGE
                                    // bit4: BLTU
                                    // bit5: BGEU
                                    // bit6: JAL  (unconditional)
                                    // bit7: JALR (unconditional)
    output        branch_taken_out  // 1 = take the jump/branch
);

    // -----------------------------------------------------------------
    // Comparison results — computed combinationally from rs1 and rs2
    // -----------------------------------------------------------------
    wire        beq  =  (src_data1_in == src_data2_in);           // rs1 == rs2
    wire        bne  = ~beq;                                       // rs1 != rs2
    wire        blt  =  ($signed(src_data1_in) < $signed(src_data2_in));   // signed rs1 < rs2
    wire        bge  = ~blt;                                       // signed rs1 >= rs2
    wire        bltu =  (src_data1_in < src_data2_in);            // unsigned rs1 < rs2
    wire        bgeu = ~bltu;                                      // unsigned rs1 >= rs2

    // -----------------------------------------------------------------
    // Branch taken — OR of all active conditions
    // -----------------------------------------------------------------
    assign branch_taken_out =
        branch_cond_in[6]                    |   // JAL  — always taken
        branch_cond_in[7]                    |   // JALR — always taken
        (branch_cond_in[0] & beq)            |   // BEQ
        (branch_cond_in[1] & bne)            |   // BNE
        (branch_cond_in[2] & blt)            |   // BLT
        (branch_cond_in[3] & bge)            |   // BGE
        (branch_cond_in[4] & bltu)           |   // BLTU
        (branch_cond_in[5] & bgeu);              // BGEU

endmodule