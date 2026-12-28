## 8-Bit Ethernet Packet Parser

A SystemVerilog implementation of an Ethernet II header parser designed as the first stage of a low-latency FPGA-based trading engine. The parser processes an 8-bit streaming interface, extracting the destination MAC address, source MAC address, and EtherType without waiting for the entire Ethernet frame to arrive.

### Architecture

- Five-state FSM: IDLE, DST, SRC, TYPE, and PAYLOAD.
- 4-bit byte counter for header tracking.
- Shift-register-based header extraction.
- Single-cycle `header_valid` output.
- Support for gaps in valid data and premature end-of-frame handling.
- Cut-through header processing.

### Performance Targets

| Metric | Value |
|---|---|
| Data bus width | 8 bits |
| Clock frequency | 125 MHz |
| Peak interface throughput | 1 Gbps |
| Header reception | 14 clock cycles |
| Header reception time | 112 ns |

### Verification

- RTL linting using Verilator.
- Functional simulation using Icarus Verilog.
- SystemVerilog testbench with a reusable byte transmission task.
- Successful extraction of destination MAC, source MAC, and EtherType from a 60-byte test frame.
- Signal and timing inspection using GTKWave.

### Future Development

- Automated verification using cocotb.
- Comprehensive edge-case and randomized testing.
- IPv4 and UDP packet parsing.
- Transition to a 64-bit streaming architecture targeting 10 Gbps.
- FPGA synthesis, resource utilization, and static timing analysis.
- NASDAQ ITCH message decoding and hardware order book implementation.

The current implementation assumes untagged Ethernet II frames with preamble, SFD, and FCS removed by the Ethernet MAC. Performance targets have not yet been validated on physical FPGA hardware.

AI Usage Disclosure: This project was independently designed and developed by me. AI assistance was limited primarily to technical guidance, conceptual explanations, code review, and debugging support, with minor syntax and compatibility corrections. The core architecture, hardware design decisions, and implementation logic are my own.