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