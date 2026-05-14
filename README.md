# 32-bit Single Cycle RISC-V Processor

This project is a 32-bit single-cycle RISC-V processor built using Verilog HDL. The processor is capable of executing arithmetic, logical, memory, branch, jump, and immediate instructions following the RISC-V RV32I instruction set architecture.

The design includes core components such as the ALU, register file, instruction memory, data memory, control logic (cpu), and program counter. Our processor is capable of implementing 37 instructions. The processor was simulated using VS Code and GTKWave to verify instruction execution and register updates, including Fibonacci sequence generation through register x10.

The project was also implemented and demonstrated on FPGA hardware for real-time verification using VIVADO.

## Features
- 32-bit single-cycle RISC-V CPU
- Support for R-type, I-type, load/store, branch, jump, and U-type instructions
- Register file and ALU implementation
- Memory access 
- GTKWave simulation and debugging
- FPGA implementation and testing

## Tools Used
- Verilog HDL
- Vivado
- GTKWave
- FPGA Basys3 board

## Run Simulation

```bash
iverilog -o cpu.out *.v
vvp cpu.out
gtkwave cpu.vcd
```

## Future Improvements
- Pipeline implementation
- Hazard handling

## Author
Bhamidipati Swarna sri