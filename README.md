# 32-bit MIPS Processor Design and FPGA Implementation

## Project Overview
This repository contains the Verilog implementation of a 32-bit Mini MIPS Processor, designed, simulated, and deployed on an AMD/Xilinx PYNQ-Z2 (Zynq-7000 SoC) development board. 

The project was developed as part of the **CS220: Computer Organization** course under the instruction of **Professor Mainak Chaudhuri** during the **2025-26-I Semester**.

## Architecture Specifications
* **Instruction Support:** R-type arithmetic/logical operations, I-type immediate operations (`lui`, `lw`, `sw`), control flow branches (`beq`), and unconditional jumps (`j`).
* **Datapath Elements:** A 32x32-bit Register File, a centralized Control Unit, sign-extension units, and an Arithmetic Logic Unit (ALU).
* **Memory-Mapped I/O:** Interfaced hardware modules to process external signals and drive a matrix LED controller.
* **Hardware Acceleration:** Matrix-vector multiplication, vector addition-reduction, and shortest-path calculation hardware units designed to offload iterative computational tasks to the FPGA fabric.

## Repository Structure
* `/src/core/`: Core CPU modules (`Processor.v`, `ALU.v`, `RegisterFile.v`, `Memory.v`, `Computer.v`) and the final AXI bus interface integration layer.
* `/src/building_blocks/`: Hardware sub-modules including multi-bit adders, comparators, dividers, multipliers, iterative square-root calculators, and pipelined Fibonacci generators.
* `/src/peripherals/`: I/O driver logic for the onboard `LEDcontroller.v`.
* `/testbench/`: Test suites utilized for behavioral and architectural verification via Xilinx Vivado Simulator.
* `/fpga/`: Target physical constraints file (`PYNQ-Z2_v1.0.xdc`) and individual hardware accelerator engines.

## Tools and Environment
* **Hardware Description Language:** Verilog HDL
* **Synthesis & Simulation Suite:** Xilinx Vivado Design Suite
* **Target Hardware:** PYNQ-Z2 Development Board (XC7Z020CLG400-1)
