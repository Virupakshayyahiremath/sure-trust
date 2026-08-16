module control_unit (
    input  [6:0] opcode,       // Instruction opcode
    input  [2:0] funct3,       // Instruction funct3
    input  [6:0] funct7,       // Instruction funct7

    output reg        reg_wen_out,        // Register write enable

    output reg [2:0]  imm_type_out,       // Immediate type
                                          // 000 : I-Type
                                          // 001 : S-Type
                                          // 010 : B-Type
                                          // 011 : J-Type  (JAL)
                                          // 100 : U-Type  (LUI, AUIPC)

    output reg        imm_src_out,         // Imm adder operand A mux
                                          // 0 : RD1 (rs1)
                                          // 1 : PC

    output reg        alu_imm_src_out,    // ALU operand A mux
                                          // 0 : RD1 (rs1)
                                          // 1 : PC  (JAL, AUIPC only - NOT BRANCH)

    output reg        alu_src_out,        // ALU operand B mux
                                          // 0 : RD2 (rs2)
                                          // 1 : Immediate

    output reg [3:0]  alu_control_out,    // ALU operation select

    output reg        dm_wen_out,         // Data memory write enable

    output reg [7:0]  branch_cond_out,    // bit0 : BEQ
                                          // bit1 : BNE
                                          // bit2 : BLT
                                                                                    // bit3 : BGE
                                          // bit4 : BLTU
                                          // bit5 : BGEU
                                          // bit6 : JAL
                                          // bit7 : JALR

    output reg        load_unsigned_out,  // 0 : Signed load
                                          // 1 : Unsigned load (LBU, LHU)

    output reg [1:0]  mem_size_out,       // 00 : Byte
                                          // 01 : Halfword
                                          // 10 : Word

    output reg [2:0]  result_src_out      // Writeback source
                                          // 000 : ALU result
                                          // 001 : Load data
                                          // 010 : PC+4  (JAL, JALR)
                                          // 011 : J-imm  (LUI  - upper imm direct)
                                          // 100 : PC+Imm (AUIPC)
);

    //======== ALU Control Encoding ========
    localparam ADD  = 4'b0000;
    localparam SUB  = 4'b0001;
    localparam AND  = 4'b0010;
    localparam OR   = 4'b0011;
    localparam XOR  = 4'b0100;
    localparam SLL  = 4'b0101;
    localparam SRL  = 4'b0110;
        localparam SRA  = 4'b0111;
    localparam SLT  = 4'b1000;
    localparam SLTU = 4'b1001;

    always @(*) begin

        // -----------------------------------------------------------------
        // Defaults
        // -----------------------------------------------------------------
        reg_wen_out       = 1'b0;
        imm_type_out      = 3'b000;
        imm_src_out       = 1'b0;       // imm adder operand A = RD1
        alu_imm_src_out   = 1'b0;       // ALU operand A = RD1
        alu_src_out       = 1'b0;       // operand B = RD2
        alu_control_out   = ADD;
        dm_wen_out        = 1'b0;
        branch_cond_out   = 8'b0000_0000;
        load_unsigned_out = 1'b0;
        mem_size_out      = 2'b00;
        result_src_out    = 3'b000;

        case (opcode)

            //==================================================
            // R-TYPE  (ADD SUB AND OR XOR SLL SRL SRA SLT SLTU)
            // opcode = 0110011
            // alu_src=0 (RD2), imm_src=0 (RD1), wb=ALU
            //==================================================
            7'b0110011: begin
                reg_wen_out = 1'b1;
                                case (funct3)
                    3'b000: alu_control_out = (funct7 == 7'b0100000) ? SUB : ADD;
                    3'b001: alu_control_out = SLL;
                    3'b010: alu_control_out = SLT;
                    3'b011: alu_control_out = SLTU;
                    3'b100: alu_control_out = XOR;
                    3'b101: alu_control_out = (funct7 == 7'b0100000) ? SRA : SRL;
                    3'b110: alu_control_out = OR;
                    3'b111: alu_control_out = AND;
                endcase
            end

            //==================================================
            // I-TYPE ALU  (ADDI SLTI SLTIU XORI ORI ANDI SLLI SRLI SRAI)
            // opcode = 0010011
            // alu_src=1 (Imm), imm_src=0 (RD1), wb=ALU
            //==================================================
            7'b0010011: begin
                reg_wen_out     = 1'b1;
                alu_src_out     = 1'b1;
                imm_type_out    = 3'b000;   // I-type immediate
                case (funct3)
                    3'b000: alu_control_out = ADD;   // ADDI
                    3'b010: alu_control_out = SLT;   // SLTI
                    3'b011: alu_control_out = SLTU;  // SLTIU
                    3'b100: alu_control_out = XOR;   // XORI
                    3'b110: alu_control_out = OR;    // ORI
                    3'b111: alu_control_out = AND;   // ANDI
                                        3'b001: alu_control_out = SLL;   // SLLI
                    3'b101: alu_control_out = (funct7 == 7'b0100000) ? SRA : SRL; // SRAI/SRLI
                endcase
            end

            //==================================================
            // LOAD  (LB LH LW LBU LHU)
            // opcode = 0000011
            // alu_src=1 (Imm), imm_src=0 (RD1), wb=Mem
            // ALU computes: rs1 + imm → memory address
            //==================================================
            7'b0000011: begin
                reg_wen_out     = 1'b1;
                alu_src_out     = 1'b1;
                imm_type_out    = 3'b000;   // I-type immediate
                alu_control_out = ADD;
                result_src_out  = 3'b001;
                case (funct3)
                    3'b000: begin mem_size_out = 2'b00; load_unsigned_out = 1'b0; end  // LB
                    3'b001: begin mem_size_out = 2'b01; load_unsigned_out = 1'b0; end  // LH
                    3'b010: begin mem_size_out = 2'b10; load_unsigned_out = 1'b0; end  // LW
                    3'b100: begin mem_size_out = 2'b00; load_unsigned_out = 1'b1; end  // LBU
                    3'b101: begin mem_size_out = 2'b01; load_unsigned_out = 1'b1; end  // LHU
                    default:begin mem_size_out = 2'b00; load_unsigned_out = 1'b0; end  // LB
                endcase
            end

            //==================================================
            // STORE  (SB SH SW)
            // opcode = 0100011
                        // alu_src=1 (Imm), imm_src=0 (RD1), no wb
            // ALU computes: rs1 + imm → memory address
            //==================================================
            7'b0100011: begin
                alu_src_out     = 1'b1;
                imm_type_out    = 3'b001;   // S-type immediate
                alu_control_out = ADD;
                dm_wen_out      = 1'b1;
                case (funct3)
                    3'b000: mem_size_out = 2'b00;   // SB
                    3'b001: mem_size_out = 2'b01;   // SH
                    3'b010: mem_size_out = 2'b10;   // SW
                    default:mem_size_out = 2'b00;
                endcase
            end

            //==================================================
            // BRANCH  (BEQ BNE BLT BGE BLTU BGEU)
            // opcode = 1100011
            // alu_src=0 (RD2), imm_src=0 (RD1), no wb
            // ALU compares rs1 vs rs2; branch target = PC + B-imm
            //==================================================
            7'b1100011: begin
                imm_type_out    = 3'b010;   // B-type immediate
                imm_src_out     = 1'b1;     // imm adder uses PC → PC + B-imm = target
                // ALU not used for branch comparison — branch_unit handles it directly
                case (funct3)
                    3'b000: branch_cond_out = 8'b0000_0001;  // BEQ
                    3'b001: branch_cond_out = 8'b0000_0010;  // BNE
                    3'b100: branch_cond_out = 8'b0000_0100;  // BLT
                    3'b101: branch_cond_out = 8'b0000_1000;  // BGE
                    3'b110: branch_cond_out = 8'b0001_0000;  // BLTU
                    3'b111: branch_cond_out = 8'b0010_0000;  // BGEU
                    default:branch_cond_out = 8'b0000_0001;  // BEQ
                endcase
            end

            //==================================================
            // JAL
            // opcode = 1101111
            // imm_src=1 (PC), alu_src=1 (Imm)
            // ALU computes: PC + J-imm → jump target
            // wb = PC+4 (link address)
            //==================================================
            7'b1101111: begin
                reg_wen_out     = 1'b1;
                imm_src_out     = 1'b1;     // imm adder uses PC
                alu_imm_src_out = 1'b1;     // ALU uses PC
                alu_src_out     = 1'b1;     // operand B = Imm
                imm_type_out    = 3'b011;   // J-type immediate
                alu_control_out = ADD;
                result_src_out  = 3'b010;   // wb = PC+4
                branch_cond_out = 8'b0100_0000;
            end

            //==================================================
            // JALR
            // opcode = 1100111
            // imm_src=0 (RD1), alu_src=1 (Imm)
            // ALU computes: rs1 + I-imm → jump target
            // wb = PC+4 (link address)
            //==================================================
                        7'b1100111: begin
                reg_wen_out     = 1'b1;
                imm_src_out     = 1'b0;     // operand A = RD1
                alu_src_out     = 1'b1;     // operand B = Imm
                imm_type_out    = 3'b000;   // I-type immediate
                alu_control_out = ADD;
                result_src_out  = 3'b010;   // wb = PC+4
                branch_cond_out = 8'b1000_0000;
            end

            //==================================================
            // LUI
            // opcode = 0110111
            // Result written directly from WB MUX (upper imm)
            // ALU not used for result - result_src=011 bypasses ALU
            //==================================================
            7'b0110111: begin
                reg_wen_out     = 1'b1;
                imm_type_out    = 3'b100;   // U-type immediate
                result_src_out  = 3'b011;   // wb = upper immediate direct
            end

            //==================================================
            // AUIPC
            // opcode = 0010111
            // imm_src=1 (PC), alu_src=1 (Imm)
            // ALU computes: PC + U-imm
            // wb = AUIPC result (result_src=100)
            //==================================================
                        7'b0010111: begin
                reg_wen_out     = 1'b1;
                imm_src_out     = 1'b1;     // imm adder uses PC
                alu_imm_src_out = 1'b1;     // ALU uses PC
                alu_src_out     = 1'b1;     // operand B = Imm
                imm_type_out    = 3'b100;   // U-type immediate
                alu_control_out = ADD;
                result_src_out  = 3'b100;   // wb = PC + Imm
            end
        default: begin
                // Invalid/Unsupported opcode
                reg_wen_out       = 1'b0;
                imm_type_out      = 3'b000;
                imm_src_out       = 1'b0;
                alu_imm_src_out   = 1'b0;
                alu_src_out       = 1'b0;
                alu_control_out   = ADD;
                dm_wen_out        = 1'b0;
                branch_cond_out   = 8'b0000_0000;
                load_unsigned_out = 1'b0;
                mem_size_out      = 2'b00;
                result_src_out    = 3'b000;
        end

        endcase
    end

endmodule