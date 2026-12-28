`timescale 1ns/1ps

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
        .src_mac(src_mac),
        .ether_type(ether_type),
        .header_valid(header_valid)
    );
initial begin
    rst_n = 0;
    clk = 0;
    data_in = 8'b0;
    data_valid = 1'd0;
    start_of_frame = 1'b0;
    end_of_frame = 1'b0;
    #24
    rst_n = 1'b1;
    send_byte(8'hAA, 1'b1, 1'b0);
    send_byte(8'hBB, 1'b0, 1'b0);
    send_byte(8'hCC, 1'b0, 1'b0);
    send_byte(8'hDD, 1'b0, 1'b0);
    send_byte(8'hEE, 1'b0, 1'b0);
    send_byte(8'hFF, 1'b0, 1'b0);
    send_byte(8'h11, 1'b0, 1'b0);
    send_byte(8'h22, 1'b0, 1'b0);
    send_byte(8'h33, 1'b0, 1'b0);
    send_byte(8'h44, 1'b0, 1'b0);
    send_byte(8'h55, 1'b0, 1'b0);
    send_byte(8'h66, 1'b0, 1'b0);
    send_byte(8'h08, 1'b0, 1'b0);
    send_byte(8'h00, 1'b0, 1'b0);
    repeat (45) begin
        send_byte(8'h00, 1'b0, 1'b0);
    end
    send_byte(8'h00, 1'b0, 1'b1);
    @(negedge clk) begin
        data_valid = 1'b0;
        start_of_frame = 1'b0;
        end_of_frame = 1'b0;
    $display("The destination MAC is: %h", dst_mac);
    $display("The source MAC is: %h", src_mac);
    $display("The ethernet type is: %h", ether_type);
    $finish;
    end
end
always begin
    #4
    clk = ~clk;
end

task automatic send_byte(
    input logic [7:0] byte_data,
    input logic sof,
    input logic eof
);
@(negedge clk);
    data_in = byte_data;
    data_valid = 1'b1;
    start_of_frame = sof;
    end_of_frame = eof;
endtask


initial begin
    $dumpfile("sim/ethernet_parser.vcd");
    $dumpvars(0, ethernet_parser_tb);
end
endmodule