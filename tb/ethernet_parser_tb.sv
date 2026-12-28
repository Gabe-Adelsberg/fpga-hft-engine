'timescale 1ns/1ps
module ethernet_parser_tb ();
    logic clk;
    logic rst_n;
    logic [7:0] data_in;
    logic data_valid;
    logic start_of_frame;
    logic end_of_frame;
    logic [47:0] dst_mac, src_mac;
    logic [15:0] ether_type;
    logic header_valid;

    ethernet_parser test(
        .clk(clk),
        .rst_n(rst_n),
        .data_in(data_in),
        .data_valid(data_valid),
        .start_of_frame(start_of_frame),
        .end_of_frame(end_of_frame),
        .dst_mac(dst_mac),
        .rst_mac(src_mac),
        .ether_type(ether_type),
        .header_valid(header_valid)
    );
initial begin
    rst_n = 0;
    clk = 0;
end
always begin
    #4
    clk = ~clk;
end
endmodule