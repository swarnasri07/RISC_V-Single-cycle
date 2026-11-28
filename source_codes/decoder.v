module R_decoder(input [6:0] func7, input [2:0] func3, output reg [4:0] op_type);
    parameter ADD=0,SUB=1,SLL=2,SLT=3,SLTU=4,XOR=5,SRL=6,SRA=7,OR=8,AND=9,NOP=15;
    always @(*) begin
    case({func7,func3})
        10'b0000000_000:op_type=ADD;    //Addition
        10'b0100000_000:op_type=SUB;    //sub
        10'b0000000_001:op_type=SLL;    //shifting left
        10'b0000000_010:op_type=SLT;    //set less than, return 1 if rs1<rs2(unsigned)
        10'b0000000_011:op_type=SLTU;   //Set less then but for unsigned
        10'b0000000_100:op_type=XOR;    //bitwise xor
        10'b0000000_101:op_type=SRL;    //shifting right logical
        10'b0100000_101:op_type=SRA;    //shiftion right arithmetic, that is remembers sign
        10'b0000000_110:op_type=OR;     //bitwise or
        10'b0000000_111:op_type=AND;    //bitwise and
        default:op_type=NOP;            //does nothing
    endcase
    end
endmodule

module I_decoder(input [6:0] func7,input [2:0] func3,output reg [4:0] op_type);
    parameter ADD=0,SUB=1,SLL=2,SLT=3,SLTU=4,XOR=5,SRL=6,SRA=7,OR=8,AND=9,NOP=15;

    always @(*) begin
        case(func3)
            3'b000: op_type = ADD;   // ADDI
            3'b010: op_type = SLT;   // SLTI
            3'b011: op_type = SLTU;  // SLTIU
            3'b100: op_type = XOR;   // XORI
            3'b110: op_type = OR;    // ORI
            3'b111: op_type = AND;   // ANDI
            3'b001: op_type = SLL;   // SLLI
            3'b101: begin
                if(func7 == 7'b0000000)
                    op_type = SRL;   // SRLI
                else if(func7 == 7'b0100000)
                    op_type = SRA;   // SRAI
                else
                    op_type = NOP;
            end

            default: op_type = NOP;

        endcase
    end
endmodule

module B_decoder(output reg branch_taken,input [2:0]func3,input [31:0]rs1_data,input [31:0] rs2_data);
always @(*) begin
    case(func3)
        3'b000: branch_taken = (rs1_data == rs2_data); // BEQ
        3'b001: branch_taken = (rs1_data != rs2_data); // BNE
        3'b100: branch_taken = ($signed(rs1_data) <  $signed(rs2_data)); // BLT
        3'b101: branch_taken = ($signed(rs1_data) >= $signed(rs2_data)); // BGE
        3'b110: branch_taken = (rs1_data < rs2_data);  // BLTU
        3'b111: branch_taken = (rs1_data >= rs2_data); // BGEU
        default: branch_taken = 0;
    endcase
end
endmodule

module J_decoder(output reg jump_taken,input [6:0] opcode);

always @(*) begin
    case(opcode)
        7'b1101111: jump_taken = 1; // JAL
        7'b1100111: jump_taken = 1; // JALR
        default:    jump_taken = 0;
    endcase
end

endmodule