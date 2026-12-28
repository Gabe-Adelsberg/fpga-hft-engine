# FPGA / HFT Trading Engine

## 8-Bit Ethernet Packet Parser with Payload Streaming

A SystemVerilog implementation of an Ethernet II packet parser designed as the first stage of a low-latency FPGA-based trading engine. The parser processes an 8-bit streaming interface, extracting the destination MAC address, source MAC address, and EtherType before forwarding payload bytes directly to downstream protocol parsers without waiting for the entire Ethernet frame to arrive.

> **AI Usage Disclosure:** This is a hands-on FPGA engineering learning project. I designed and implemented the core RTL architecture and parser logic. AI was used primarily for technical guidance, conceptual explanations, code review, and debugging, and provided compatibility corrections and additional verification-task and reference-model code at my request.

### Architecture

- Five-state FSM: `IDLE`, `DST`, `SRC`, `TYPE`, and `PAYLOAD`.
- 4-bit byte counter for header tracking, held during payload processing.
- Shift-register-based extraction of two 48-bit MAC addresses and a 16-bit EtherType.
- Single-cycle `header_valid` output.
- Support for gaps in valid data and premature end-of-frame handling.
- Registered 8-bit cut-through payload output without full-frame buffering.
- Internal first-payload-byte flag retains state across invalid-data gaps.
- Independent payload SOF and EOF generation, including simultaneous assertion for a synthetic single-byte payload.

### Payload Streaming Interface

| Output | Width | Description |
|---|---|---|
| `payload_data` | 8 bits | Current Ethernet payload byte |
| `payload_valid` | 1 bit | Indicates a valid payload byte |
| `payload_sof` | 1 bit | Asserted with the first valid payload byte |
| `payload_eof` | 1 bit | Asserted with the final valid payload byte |

The first 14 valid bytes are consumed by the Ethernet header parser. Subsequent valid bytes are forwarded through the registered payload interface, preserving byte order and valid-data gaps. This provides a direct streaming interface for the planned IPv4 parser. No backpressure interface is implemented; the downstream stage must accept every valid byte.

### Performance Targets

| Metric | Value |
|---|---|
| Data bus width | 8 bits |
| Simulated clock frequency | 125 MHz |
| Clock period | 8 ns |
| Peak interface throughput | 1 Gbps |
| Contiguous header reception | 14 byte cycles (112 ns) |
| Header-valid pulse | 1 clock cycle (8 ns) |
| Payload forwarding latency | 1 registered stage (1 cycle at 125 MHz) |
| Payload output storage | 8-bit data register (plus control registers) |
| Peak payload forwarding rate | 1 byte per clock cycle |

These are simulation-level and architectural figures; physical FPGA timing, maximum clock frequency, and resource utilization have not yet been validated.

### Verification

The Ethernet parser and payload streaming interface have passed an 11-scenario directed SystemVerilog regression suite in local simulation. The testbench uses reusable stimulus tasks, independent header-valid cycle counting, self-checking assertions, and VCD waveform generation. An independent cycle-by-cycle reference model checks payload data, validity, SOF, and EOF against the incoming byte stream.

| Test scenario | Result |
|---|---|
| Normal Ethernet II frame | PASS |
| Invalid-data gaps in destination MAC, source MAC, and EtherType | PASS |
| Truncated frame rejection and recovery without reset | PASS |
| Back-to-back complete frames | PASS |
| Mid-frame reset and recovery | PASS |
| Exact header-valid timing and single-cycle pulse | PASS |
| Normal payload streaming and byte ordering | PASS |
| Invalid-data gaps before and within the payload | PASS |
| Single-byte payload with simultaneous SOF and EOF (synthetic edge case) | PASS |
| 1,500-byte payload and back-to-back streaming | PASS |
| Reset during payload reception and recovery | PASS |

**Tools:** Verilator (RTL linting), Icarus Verilog (functional simulation), and GTKWave (waveform inspection).

The regression results above reflect the latest local simulation reported by the project author. The expanded testbench and payload-capable RTL are included in this repository.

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
- Header extraction and raw Ethernet payload forwarding are implemented; IPv4 and UDP decoding are not yet implemented.
- Ethernet padding, if present, is forwarded as part of the raw payload; higher-layer length interpretation is future work.
- No VLAN support or full-frame integrity verification.
- The regression suite covers selected directed scenarios; exhaustive and randomized verification remain future work.

### Development Roadmap

- [x] Development environment and Git setup
- [x] 8-bit Ethernet II header parser
- [x] Directed SystemVerilog regression verification (local simulation)
- [x] 8-bit cut-through Ethernet payload forwarding
- [x] Directed payload-streaming regression verification (local simulation)
- [ ] IPv4 packet parser (next milestone)
- [ ] UDP packet parser
- [ ] Integrated network packet processing
- [ ] Automated and randomized cocotb verification
- [ ] 64-bit streaming architecture targeting 10 Gbps
- [ ] FPGA synthesis, resource utilization, and static timing analysis
- [ ] NASDAQ ITCH decoding
- [ ] Hardware order book
