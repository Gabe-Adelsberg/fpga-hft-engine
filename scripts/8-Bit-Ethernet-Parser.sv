/*performance targets
    1. Data Bus Width -- 8 Bits, 1 byte per clk cycle
    2. 125 MHz clk
    3. Peak throughput of 1 Gbps
    4. 112 ns header reception time, 14 clk cycles
*/
//this file cares to decode the outermost layer of the network data, the ethernet frame
//assuming Ethernet MAC removes preamble, SFD, and FCS. 
module ethernet_parser
(
    input logic clk,
    input logic rst_n,
    input logic [7:0] data_in,
    input logic data_valid,
    input logic start_of_frame,
    input logic end_of_frame,
    output logic [47:0] dst_mac,
    output logic [47:0] src_mac,
    output logic [15:0] ether_type,
    output logic header_valid
);

logic [3:0] byte_counter;

endmodule