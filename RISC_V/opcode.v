module op_code(
    input [6:0] opcode,
    output reg [2:0] type, 
    output reg is_jalr   // format classification
);

always @(*) begin

    is_jalr = (opcode == 7'b1100111);
    case(opcode)        
        7'b0110011: type = 3'b000; // R
        7'b0010011: type = 3'b001; // I
        7'b0000011: type = 3'b010; // load
        7'b0100011: type = 3'b011; // store
        7'b1100011: type = 3'b100; // branch
        7'b1101111: type = 3'b101; // jump
        7'b1100111: type = 3'b101; // JALR ALSO JUMP
        7'b0110111: type = 3'b110; // upper immediate
        default:    type = 3'b111;
    endcase
end

endmodule