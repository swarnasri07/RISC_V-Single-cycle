module memory(
    output reg [31:0] val,
    input clk,
    input mem_read,
    input mem_write,
    input [31:0] addr,        // FULL address (changed)
    input [31:0] write_data,
    input [2:0] funct3        // decides byte/half/word
);

reg [31:0] main_mem [0:1023];
integer i;
initial begin
    for(i = 0; i < 1024; i = i + 1)
        main_mem[i] = 32'b0;
end
// split address
wire [9:0] word_addr = addr[11:2];   // which word
wire [1:0] byte_off  = addr[1:0];    // which byte inside word

// ================= WRITE =================
always @(posedge clk) begin
    if(mem_write) begin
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