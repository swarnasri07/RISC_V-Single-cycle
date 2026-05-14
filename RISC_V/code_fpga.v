module instr_mem(output [31:0]instr,input [31:0] pc);
reg [31:0] mem[4095:0];
initial
    $readmemh("program.mem", mem);
assign instr=mem[pc>>2];        //doing pc/4 everytime so that when we do pc+4, it always gives all integer values
endmodule

//clock divide rfor fpga implementation
module divider(
    input clk,
    output reg slow_en
);

reg [26:0] count;

always @(posedge clk) begin
    count <= count + 1;

    if(count == 50_000_000) begin   // ~1 sec for 100MHz
        slow_en <= 1;
        count <= 0;
    end
    else
        slow_en <= 0;
end

endmodule
//module for updation of pc
module pc_reg(output reg [31:0] pc,input clk,input rst,input [31:0] target_pc ,input pc_src,input slow_en); 

    always @(posedge clk or posedge rst) begin
        if (rst)
            pc <= 0;
        else if (slow_en) begin
            if (pc_src)
                pc <= target_pc;
            else
                pc <= pc + 4;
        end
    end

endmodule

module memory(
    output reg [31:0] val,
    input clk,
    input mem_read,
    input mem_write,
    input [31:0] addr,        // FULL address (changed)
    input [31:0] write_data,
    input [2:0] funct3,       // decides byte/half/word
    input slow_en     
);

reg [31:0] main_mem [0:1023];

// split address
wire [9:0] word_addr = addr[11:2];   // which word
wire [1:0] byte_off  = addr[1:0];    // which byte inside word

// ================= WRITE =================
always @(posedge clk) begin
    if(mem_write&&slow_en) begin
        case(funct3)

            // SB
            3'b000: begin
                case(byte_off)
                    2'b00: main_mem[word_addr][7:0]   <= write_data[7:0];
                    2'b01: main_mem[word_addr][15:8]  <= write_data[7:0];
                    2'b10: main_mem[word_addr][23:16] <= write_data[7:0];
                    2'b11: main_mem[word_addr][31:24] <= write_data[7:0];
                endcase
            end

            // SH
            3'b001: begin
                case(byte_off[1])
                    1'b0: main_mem[word_addr][15:0]  <= write_data[15:0];
                    1'b1: main_mem[word_addr][31:16] <= write_data[15:0];
                endcase
            end

            // SW
            default: begin
                main_mem[word_addr] <= write_data;
            end

        endcase
    end
end

// ================= READ =================
always @(*) begin
    if(mem_read) begin
        case(funct3)

            // LB
            3'b000: begin
                case(byte_off)
                    2'b00: val = {{24{main_mem[word_addr][7]}},   main_mem[word_addr][7:0]};
                    2'b01: val = {{24{main_mem[word_addr][15]}},  main_mem[word_addr][15:8]};
                    2'b10: val = {{24{main_mem[word_addr][23]}},  main_mem[word_addr][23:16]};
                    2'b11: val = {{24{main_mem[word_addr][31]}},  main_mem[word_addr][31:24]};
                endcase
            end

            // LH
            3'b001: begin
                case(byte_off[1])
                    1'b0: val = {{16{main_mem[word_addr][15]}}, main_mem[word_addr][15:0]};
                    1'b1: val = {{16{main_mem[word_addr][31]}}, main_mem[word_addr][31:16]};
                endcase
            end

            // LW
            3'b010: begin
                val = main_mem[word_addr];
            end

            // LBU
            3'b100: begin
                case(byte_off)
                    2'b00: val = {24'b0, main_mem[word_addr][7:0]};
                    2'b01: val = {24'b0, main_mem[word_addr][15:8]};
                    2'b10: val = {24'b0, main_mem[word_addr][23:16]};
                    2'b11: val = {24'b0, main_mem[word_addr][31:24]};
                endcase
            end

            // LHU
            3'b101: begin
                case(byte_off[1])
                    1'b0: val = {16'b0, main_mem[word_addr][15:0]};
                    1'b1: val = {16'b0, main_mem[word_addr][31:16]};
                endcase
            end

            default: val = 32'b0;

        endcase
    end
    else val = 32'b0;
end

endmodule

module reg_file(
    input clk,
    input we,                       //write enable
    input [4:0] rsl1, rsl2, rdl,    //register addresses/register numbers
    input [31:0] rd,
    input slow_en,                  //the output vslue that comes from the alu and write that in register rdl
    output [31:0] rs1, rs2,
    output [31:0]x10_out           //outputs or the values in given registers
);
reg [31:0] gpr [31:0];

assign x10_out = gpr[10];           //since gpr[10] is a reg value,but that drives the cpu reg_file declared in cpu
integer i;
initial begin
    for(i=0;i<32;i=i+1)
        gpr[i]=0;
end
assign rs1 = (rsl1 == 0) ? 32'b0 : gpr[rsl1];
assign rs2 = (rsl2 == 0) ? 32'b0 : gpr[rsl2];

always @(posedge clk) begin
    if (slow_en && we && rdl!=0)
        gpr[rdl] <= rd;
end

endmodule


module cpu(input clk, 
            input rst,
            input slow_en,
            output [31:0] pc_out,           //to see as output display after writing testbench
            output [31:0] instr_out,
            output [31:0] alu_src1_out,
            output [31:0] alu_src2_out,
            output [31:0] alu_rslt_out,
            output [4:0]  rd_out,
            output we_out,
            output [31:0]written_value,
            output [31:0]val_in_r10);
wire [31:0] pc;
wire [31:0] instr;
wire [6:0] opcode;
wire [2:0] type;        //to find the format of instruction like R,I etc.
wire [6:0] func7;
wire [2:0] func3;
reg[4:0] op_type;       //to find which type of operation should alu should do ie add,sub etc..
wire [4:0] r_op_type;
wire [4:0] I_op_type;
wire[31:0]alu_rslt;     //after computing in alu
wire [31:0]val_in_main_mem;     //to load
reg mem_read;
reg mem_write;
wire [31:0]write_data;
reg pc_src;
reg [31:0] target_pc;    //for jump or branch cases

//when mem _read is 1 cpu has to read, that is vakue in memory we get
//when mem read is 0, alu_rslt should be written in memory
assign write_data =                             //here write data is into regosters not memory
    (type==3'b010) ? val_in_main_mem :
    (type==3'b101) ? (pc + 4) :
    alu_rslt;                                   //for load and all other instructions 

// Instruction Memory
instr_mem im(instr, pc);

// Extract opcode
assign opcode = instr[6:0];

//Extract func7
assign func7 = instr[31:25];

//Extract func3
assign func3 = instr[14:12];

// Decode
wire is_jalr;
op_code op(opcode, type, is_jalr);       //decoding opcode and type tells the format

//Extracting registers addresses
wire [4:0] rs1_addr, rs2_addr, rd_addr;
reg we;                         //write enable

assign rs1_addr = instr[19:15];
assign rs2_addr = instr[24:20];
assign rd_addr  = instr[11:7];

//getting values in registers from reg_file
wire [31:0] rs1_data, rs2_data;

reg_file rf(
    .clk(clk),
    .we(we),            // later
    .rsl1(rs1_addr),
    .rsl2(rs2_addr),
    .rdl(rd_addr),
    .rd(write_data),
    .slow_en(slow_en),    // from ALU later
    .rs1(rs1_data),
    .rs2(rs2_data),
    .x10_out(val_in_r10)      //rs1_data and rs2_data values we extracted from the register addresses
); 

//immediate genrator for I type
wire [31:0]imm_i;  
assign imm_i={{20{instr[31]}},instr[31:20]};   //to ensure that imm is 32 bit so thaat alu_src2 size remiains same

wire [31:0] imm_str;                           //can be used for store and load also
assign imm_str={{20{instr[31]}},instr[31:25],instr[11:7]};   //for store type immediate generation

wire [31:0] imm_j;
assign imm_j = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0};


//for u type immediate
wire [31:0] imm_u;
assign imm_u = {instr[31:12], 12'b0};

//1st input to ALU is always taken as rs1
reg [31:0] alu_src1;
reg [31:0] alu_src2;

//for updating pc
pc_reg pc_inst(pc,clk,rst,target_pc,pc_src,slow_en);

//getting operation type for r type
R_decoder rdec(func7, func3, r_op_type);

//getting operation type for I type
I_decoder Idec(func7, func3, I_op_type);

//for load and store type
memory mm(val_in_main_mem, clk, mem_read, mem_write, alu_rslt, rs2_data, func3,slow_en);

//for branch
wire branch_taken;
wire [31:0]imm_brnch;
B_decoder brnch(branch_taken,func3,rs1_data, rs2_data);
assign imm_brnch = {{19{instr[31]}},instr[31],instr[7],instr[30:25],instr[11:8],1'b0};

//ALU is always active
ALU alu(op_type,alu_src1,alu_src2,alu_rslt);

//to see as output display after writing testbench
assign pc_out = pc;
assign instr_out = instr;
assign alu_src1_out = alu_src1;
assign alu_src2_out = alu_src2;
assign alu_rslt_out = alu_rslt;
assign rd_out = rd_addr;
assign we_out = we;
assign written_value=write_data;

    always @(*) begin

    // default
    alu_src1 = rs1_data;
    alu_src2 = 0;
    op_type = 5'd0;
    mem_read = 0;
    mem_write = 0;
    we = 0;
    pc_src = 0;
    target_pc = pc + 4;

    case(type)

        // R-TYPE
        3'b000: begin
            alu_src1 = rs1_data;
            alu_src2 = rs2_data;
            op_type = r_op_type;
            we = 1;
        end

        // I-TYPE
        3'b001: begin
            alu_src1 = rs1_data;
            alu_src2 = imm_i;
            op_type = I_op_type;
            we = 1;
        end 

        // LOAD
        3'b010: begin
            alu_src1 = rs1_data;
            alu_src2 = imm_i;
            op_type = 5'd0;
            mem_read = 1;
            we = 1;
        end 

        // STORE
        3'b011: begin
            alu_src1 = rs1_data;
            alu_src2 = imm_str;
            op_type = 5'd0;
            mem_write = 1;
        end  

        // BRANCH
        3'b100: begin
            pc_src = branch_taken;
            target_pc = pc + imm_brnch;
        end

        // JUMP
        3'b101: begin
            we = 1;
            pc_src = 1;

            if (is_jalr)
                target_pc = (rs1_data + imm_i) & ~1;
            else
                target_pc = pc + imm_j;
        end

        // U-TYPE (FIXED)
        3'b110: begin
            we = 1;

            if(opcode == 7'b0110111) begin
                // LUI
                alu_src1 = 0;
                alu_src2 = imm_u;
                op_type = 5'd0;
            end
            else if(opcode == 7'b0010111) begin
                // AUIPC
                alu_src1 = pc;
                alu_src2 = imm_u;
                op_type = 5'd0;
            end
        end

    endcase
end


    endmodule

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