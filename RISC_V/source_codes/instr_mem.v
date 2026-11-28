module instr_mem(output [31:0]instr,input [31:0] pc);
reg [31:0] mem[4095:0];
initial
    $readmemh("program.mem", mem);
assign instr=mem[pc>>2];        //doing pc/4 everytime so that when we do pc+4, it always gives all integer values
endmodule

//clock divide for fpga implementation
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