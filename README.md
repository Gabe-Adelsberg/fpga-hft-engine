# FPGA / HFT Trading Engine

## 8-Bit Ethernet Packet Parser

A SystemVerilog implementation of an Ethernet II header parser designed as the first stage of a low-latency FPGA-based trading engine. The parser processes an 8-bit streaming interface, extracting the destination MAC address, source MAC address, and EtherType without waiting for the entire Ethernet frame to arrive.

> **AI Usage Disclosure:** This is a hands-on FPGA engineering learning project. I designed and implemented the core RTL architecture and parser logic. AI was used primarily for technical guidance, conceptual explanations, code review, and debugging, and provided some compatibility corrections and additional verification-task code at my request.

### Architecture

- Five-state FSM: `IDLE`, `DST`, `SRC`, `TYPE`, and `PAYLOAD`.
- 4-bit byte counter for header tracking.
- Shift-register-based extraction of two 48-bit MAC addresses and a 16-bit EtherType.
- Single-cycle `header_valid` output.
- Support for gaps in valid data and premature end-of-frame handling.
- Cut-through header extraction without waiting for the entire frame.

### Performance Targets

| Metric | Value |
|---|---|
| Data bus width | 8 bits |
| Simulated clock frequency | 125 MHz |
| Clock period | 8 ns |
| Peak interface throughput | 1 Gbps |
| Contiguous header reception | 14 byte cycles (112 ns) |
| Header-valid pulse | 1 clock cycle (8 ns) |

These are simulation-level and architectural figures; physical FPGA timing, maximum clock frequency, and resource utilization have not yet been validated.

### Verification

The initial parser has passed a six-scenario SystemVerilog regression suite in local simulation. The testbench uses reusable stimulus tasks, independent header-valid cycle counting, self-checking assertions, and VCD waveform generation.

| Test scenario | Result |
|---|---|
| Normal Ethernet II frame | PASS |
| Invalid-data gaps in destination MAC, source MAC, and EtherType | PASS |
| Truncated frame rejection and recovery without reset | PASS |
| Back-to-back complete frames | PASS |
| Mid-frame reset and recovery | PASS |
| Exact header-valid timing and single-cycle pulse | PASS |

**Tools:** Verilator (RTL linting), Icarus Verilog (functional simulation), and GTKWave (waveform inspection).

The regression results above reflect the latest local development and simulation; the expanded testbench should be committed alongside the RTL.

### Build and Simulation

From the repository root:

```bash
mkdir -p sim
verilator --lint-only -Wall rtl/ethernet_parser.sv
iverilog -g2012 -s ethernet_parser_tb -o sim/ethernet_sim rtl/ethernet_parser.sv tb/ethernet_parser_tb.sv
vvp sim/ethernet_sim
gtkwave sim/ethernet_parser.vcd
```

### Current Scope and Limitations

- Untagged Ethernet II frames with preamble, SFD, and FCS removed by the Ethernet MAC.
- Header extraction only; payload forwarding and IPv4 decoding are not yet implemented.
- No VLAN support or full-frame integrity verification.
- The regression suite covers selected directed scenarios; exhaustive and randomized verification remain future work.

### Development Roadmap

- [x] Development environment and Git setup
- [x] 8-bit Ethernet II header parser
- [x] Directed SystemVerilog regression verification (local simulation)
- [ ] Payload forwarding and IPv4 packet parser
- [ ] UDP packet parser
- [ ] Integrated network packet processing
- [ ] Automated and randomized cocotb verification
- [ ] 64-bit streaming architecture targeting 10 Gbps
- [ ] FPGA synthesis, resource utilization, and static timing analysis
- [ ] NASDAQ ITCH decoding
- [ ] Hardware order book
