# APB3 Timer Register Interface — Verilog RTL

## Project Overview

This project implements an APB3-style peripheral register interface using Verilog HDL. The design demonstrates memory-mapped register access, address decoding, read/write control logic, and error response generation.

The peripheral exposes a set of control, load, count, and status registers through an APB slave interface. The RTL is verified using Verilator simulation, and transaction-level signal behavior is analyzed using GTKWave.

The project focuses on understanding peripheral IP design, bus protocol handling, RTL implementation, and functional verification.

**Current Status:** APB register interface implemented and simulated. Countdown timer functionality is not yet implemented.
## 2. APB Protocol Fundamentals

### What is APB?

The Advanced Peripheral Bus (APB) is a low-complexity, memory-mapped peripheral communication protocol in the AMBA family.

It is commonly used to interface control-oriented peripherals such as:
- Timers and counters
- GPIO controllers
- UART
- SPI and I2C controllers
- Interrupt controllers
- Peripheral control and status registers

APB is optimized for simplicity and low interface overhead rather than high throughput.

### Why APB instead of AXI?

| Feature | APB | AXI |
|---|---|---|
| Protocol complexity | Low | High |
| Transfer style | Simple, non-pipelined | Pipelined |
| Independent read/write channels | No | Yes |
| Burst transactions | No | Yes |
| Typical application | Peripheral registers | High-performance interconnect |
| Hardware overhead | Relatively low | Higher |

APB is appropriate for control-oriented peripheral accesses. AXI is better suited for high-throughput data movement and complex system interconnects.

## 3. APB Signal Reference

| Signal | Direction at Slave | Description |
|---|---|---|
| PCLK | Input | APB clock |
| PRESETn | Input | Active-low reset |
| PSEL | Input | Selects the peripheral |
| PENABLE | Input | Indicates ACCESS phase |
| PWRITE | Input | 1 = Write, 0 = Read |
| PADDR | Input | Address of register |
| PWDATA | Input | Write data |
| PRDATA | Output | Read data |
| PREADY | Output | Indicates transfer completion |
| PSLVERR | Output | Indicates transfer error |

### Important Signals

**PSEL:** Selects the APB slave for the current transaction.

**PENABLE:** Distinguishes the SETUP phase from the ACCESS phase.

**PREADY:** Indicates whether the slave can complete the current transfer. A low PREADY extends ACCESS by inserting wait states.

**PSLVERR:** Indicates an unsuccessful transfer. The master samples the error response at transfer completion.

**PRESETn:** Active-low reset signal used to initialize the peripheral.

## 4. APB Transfer Phases

An APB transfer follows:

`IDLE → SETUP → ACCESS → IDLE`

### IDLE Phase

- PSEL = 0
- PENABLE = 0

No transfer is active.

### SETUP Phase

- PSEL = 1
- PENABLE = 0

The master presents the address, transfer direction, and write data if applicable.

### ACCESS Phase

- PSEL = 1
- PENABLE = 1

The transfer completes when PREADY is high at the active clock edge.

If PREADY remains low, the ACCESS phase continues until the slave is ready.

### Write Transfer Timing

| Phase | PSEL | PENABLE | PWRITE | PADDR | PWDATA |
|---|---:|---:|---:|---|---|
| IDLE | 0 | 0 | X | X | X |
| SETUP | 1 | 0 | 1 | Valid | Valid |
| ACCESS | 1 | 1 | 1 | Valid | Valid |
| IDLE | 0 | 0 | X | X | X |

For a read transfer, PWRITE = 0 and PRDATA is sampled during the completed ACCESS phase.

**Protocol rule:** Address, direction, and write data must remain stable through SETUP and ACCESS until the transfer completes.

## 5. Register Map

The peripheral uses a 32-bit register interface.

| Offset | Register | Access | Function |
|---|---|---|---|
| 0x00 | CTRL | Read/Write | Control register storage |
| 0x04 | LOAD | Read/Write | Load-value register storage |
| 0x08 | COUNT | Read-only | Counter placeholder |
| 0x0C | STATUS | Read-only | Status placeholder |

### CTRL — Control Register

Address: `0x00`

Stores a 32-bit control value.

Current implementation supports write and readback. Timer enable functionality is not implemented yet.

### LOAD — Load Register

Address: `0x04`

Stores a 32-bit load value.

Current implementation supports write and readback. The value is not yet loaded into a countdown counter.

### COUNT — Counter Register

Address: `0x08`

Read-only register.

The current implementation returns the internal register value, which remains zero because timer logic has not been implemented.

Writes to COUNT generate an error response.

### STATUS — Status Register

Address: `0x0C`

Read-only status register.

Current implementation returns zero because timer completion logic is not implemented.

Writes to STATUS generate an error response.

## 6. RTL Architecture

The RTL is organized around an APB slave interface.

### Functional Blocks

1. APB interface signal handling
2. Transfer completion detection
3. Address decoder
4. Register write logic
5. Register read mux
6. Error decoder
7. Reset logic

### Transfer Completion

The RTL defines:

assign apb_access = PSEL && PENABLE;
assign apb_access = PSEL && PENABLE;

This identifies the ACCESS phase.

The register write condition is:

apb_access && PWRITE && PREADY && !PSLVERR

A register update occurs on the rising edge of PCLK when the transfer is active, directed as a write, ready, and error-free.

Write Logic

The write decoder permits writes to:

CTRL at address 0x00

LOAD at address 0x04

COUNT and STATUS are read-only.

Invalid addresses are not mapped to writable registers.

Read Logic

The combinational read mux selects the register corresponding to PADDR.

The current RTL returns zero for an unmapped read address.

Error Logic

The combinational error decoder asserts PSLVERR during ACCESS for writes to:

COUNT

STATUS

Invalid addresses

The current RTL does not assert PSLVERR for invalid reads. This is a known limitation.

Reset Logic

The register block uses:

always @(posedge PCLK or negedge PRESETn)

This means:

Normal register updates occur on the rising edge of PCLK.

Reset assertion is asynchronous.

Reset clears CTRL, LOAD, COUNT, and STATUS.

7. Repository Structure

**APB_Timer/
├── README.md
├── .gitignore
├── rtl/
│   └── apb_timer.v
├── tb/
│   └── apb_timer_tb.v
├── sim/
│   ├── run_sim.sh
│   └── waveform.vcd
└── docs/
    └── block_diagram.png**
    
**File Descriptions**

rtl/apb_timer.v — APB slave RTL and register interface

tb/apb_timer_tb.v — Verilog testbench

sim/run_sim.sh — Simulation script

sim/waveform.vcd — Simulation waveform output

docs/block_diagram.png — Block-level architecture diagram

README.md — Technical documentation 

**8. Tools Used**

Tool

Purpose

Verilog HDL

RTL design

Verilator 5.038

Linting and simulation

GTKWave

Waveform analysis

Linux / WSL Ubuntu

Development environment

Git

Version control

**Engineering Takeaway**
This project demonstrates the basic structure of a memory-mapped peripheral interface and the relationship between a bus protocol, register bank, RTL implementation, and verification environment.

The most important engineering lesson is that successful compilation and basic readback do not establish full protocol correctness. A robust IP block requires a defined interface contract, accurate register semantics, negative testing, protocol assertions, and verification of corner cases.

**Project Status**: APB-style register interface implemented and simulated. Countdown timer functionality remains a future extension.
