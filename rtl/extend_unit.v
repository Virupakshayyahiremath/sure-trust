module extend_unit(
    input  [31:7] instr_in,      // Instruction[31:7]
    input  [2:0]  imm_type_in,   // Immediate type selector
    output reg [31:0] imm_out      // Extended immediate output
);

    always @(*)
        begin
            case (imm_type_in)
            // I-Type
            3'b000:
                imm_out ={{20{instr_in[31]}},instr_in[31:20]};

            // S-Type
            3'b001:
                imm_out ={{20{instr_in[31]}},instr_in[31:25],instr_in[11:7]};

            // B-Type
            3'b010:
                imm_out ={{19{instr_in[31]}},instr_in[31],instr_in[7],instr_in[30:25],instr_in[11:8],1'b0};

            // J-Type
            3'b011:
                imm_out ={{11{instr_in[31]}},instr_in[31],instr_in[19:12],instr_in[20],instr_in[30:21],1'b0};

            // U-Type
            3'b100:
                imm_out ={instr_in[31:12],12'b0};

            default:
                imm_out = 32'b0;
            endcase
        end
endmodule