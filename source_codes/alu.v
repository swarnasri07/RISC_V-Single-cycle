module ALU (input [4:0] op_type,input [31:0] alusrc1,input [31:0] alusrc2,output reg [31:0] alu_rslt);

    parameter ADD=0, SUB=1, SLL=2, SLT=3, SLTU=4,XOR=5, SRL=6, SRA=7, OR=8, AND=9, NOP=15;

    always @(*) begin
        case(op_type)
            ADD:  alu_rslt = alusrc1 + alusrc2;
            SUB:  alu_rslt = alusrc1 - alusrc2;
            SLL:  alu_rslt = alusrc1 << alusrc2[4:0];
            SLT:  alu_rslt = ($signed(alusrc1) < $signed(alusrc2)) ? 32'd1 : 32'd0;
            SLTU: alu_rslt = (alusrc1 < alusrc2) ? 32'd1 : 32'd0;
            XOR:  alu_rslt = alusrc1 ^ alusrc2;
            SRL:  alu_rslt = alusrc1 >> alusrc2[4:0];
            SRA:  alu_rslt = $signed(alusrc1) >>> alusrc2[4:0];
            OR:   alu_rslt = alusrc1 | alusrc2;
            AND:  alu_rslt = alusrc1 & alusrc2;
            default: alu_rslt = 32'b0;
        endcase
    end

endmodule