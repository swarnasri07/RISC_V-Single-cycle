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