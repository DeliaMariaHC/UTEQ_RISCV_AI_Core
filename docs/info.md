
## How it works

The UTEQ RISC-V AI Core is an experimental digital integrated circuit developed at the Universidad Tecnologica de Queretaro (UTEQ), Mexico.

The project aims to integrate a compact RISC-V RV32E processor architecture with dedicated hardware acceleration for Edge AI and embedded neural network inference.

### Processor architecture

The processor architecture is organized around the following functional modules:

- 32-bit arithmetic logic unit (ALU).
- RV32E register file with 16 architectural registers.
- Instruction decoder.
- Immediate generator.
- Program counter.
- Multicycle control unit.
- Memory interface and control logic.

### AI hardware accelerator

The project incorporates dedicated arithmetic modules intended to accelerate neural network computations:

- INT8 Multiply-Accumulate (MAC).
- Rectified Linear Unit (ReLU).
- Hardware control logic for accelerator operations.

These modules provide a foundation for implementing computationally efficient embedded AI architectures.

### Design methodology

The digital architecture is described in Verilog HDL using a modular design methodology.

Individual functional modules are verified using automated self-checking testbenches and GitHub Actions.

The physical implementation flow includes:

- RTL functional verification.
- Logic synthesis.
- Physical design.
- GDSII generation.
- Tiny Tapeout precheck.
- Gate-level simulation.
- Layout visualization.

### Authors

Delia Hurtado and Ruben Velazquez

Universidad Tecnologica de Queretaro (UTEQ)

Mexico, 2026.

## How to test

The project uses automated verification workflows to evaluate the functional behavior of its digital modules.

### RTL functional verification

Run the corresponding GitHub Actions verification workflows for:

- Arithmetic Logic Unit.
- Register File.
- Instruction Decoder.
- Immediate Generator.
- Program Counter.
- Multicycle Control Unit.
- INT8 MAC and ReLU accelerator.

The self-checking testbenches compare the simulated outputs against expected results.

### Gate-level verification

Run the Tiny Tapeout GDS workflow to generate the physical implementation and execute the gate-level simulation.

Review the following workflow results:

- GDS generation.
- Precheck.
- Gate-level test.
- Layout viewer.

### Physical hardware testing

After fabrication, the design can be evaluated using a compatible Tiny Tapeout development board.

Hardware testing requires a clock source, reset control, digital input signals and output monitoring according to the implemented top-level interface.

The complete processor execution tests and detailed external pin protocol must be validated against the final integrated RTL implementation.

## External hardware

Recommended equipment for future silicon characterization:

- Compatible Tiny Tapeout development board.
- USB connection and host computer.
- Digital clock and reset control.
- Logic analyzer.
- Digital oscilloscope.
- Optional microcontroller or FPGA for automated stimulus generation.

External hardware requirements depend on the final integrated processor interface.
