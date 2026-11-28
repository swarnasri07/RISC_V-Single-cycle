module cpu_tb;
reg clk;
reg rst;

// outputs from CPU
wire [31:0] pc;
wire [31:0] instr;
wire [31:0] alu_src1;
wire [31:0] alu_src2;
wire [31:0] alu_rslt;
wire [4:0]  rd;
wire we;
wire mem_read;
wire mem_write;
wire [31:0]x10_val;

// instantiate CPU
cpu uut (
    .clk(clk),
    .rst(rst),
    .pc_out(pc),
    .instr_out(instr),

    .alu_src1_out(alu_src1),
    .alu_src2_out(alu_src2),
    .alu_rslt_out(alu_rslt),
    .rd_out(rd),
    .we_out(we),
    .val_in_r10(x10_val)
);

// clock generation
always #5 clk = ~clk;

// dump waveform
initial begin
    $dumpfile("cpu.vcd");
    $dumpvars(0, cpu_tb);
    $dumpvars(0, uut.rf);
end

// test sequence
initial begin
    clk = 0;
    rst = 1;   // exactly at posedge clk
    #20 rst = 0;

    #1050;
    $finish;
end

// MONITOR (MOST IMPORTANT PART)
always @(posedge clk) begin

    $display("Time=%0t | rst=%h | PC=%h | Instr=%h | rs1=%h | rs2=%h | rd=%0d | we=%b | ALU=%h | WRITE_DATA=%h | x10=%h"
                 ,
        $time,
        rst,
        pc,
        instr,
        alu_src1,
        alu_src2,
        rd,
        we,
        alu_rslt,
        (we ? uut.write_data : 32'b0),
        x10_val
    );
end
endmodule