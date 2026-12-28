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
    integer header_valid_count;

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
    header_valid_count = 0;
    #24
    rst_n = 1'b1;
    test_normal();
    test_truncated();
    test_gap();
    test_back_to_back();
    test_midframe_reset();
    test_header_timing();

    $display("PASS: All Ethernet parser regression tests completed.");
    $finish;
end
always begin
    #4
    clk = ~clk;
end
always @(negedge clk) begin 
    if(rst_n && header_valid) begin
        header_valid_count++;
    end
end

task automatic send_byte
    (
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
task automatic send_idle
    (
        input integer num_invalid_cycles
    );
        repeat (num_invalid_cycles)begin
            @(negedge clk) begin 
                data_valid = 1'b0;
                start_of_frame = 1'b0;
                end_of_frame = 1'b0;
                data_in = 8'h99; //dummy value
            end
        end
endtask

task automatic test_normal
    ();
    integer count = header_valid_count;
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
    send_idle(1);

    data_valid = 1'b0;
    start_of_frame = 1'b0;
    end_of_frame = 1'b0;

    $display("The destination MAC is: %h", dst_mac);
    $display("The source MAC is: %h", src_mac);
    $display("The ethernet type is: %h", ether_type);


    assert (dst_mac === 48'hAABBCCDDEEFF) 
    else   $fatal(1, "The Destination MAC is incorrect");
    assert (src_mac === 48'h112233445566) 
    else   $fatal(1, "The Source MAC is incorrect");
    assert (ether_type === 16'h0800) 
    else   $fatal(1, "The Ether Type is incorrect");
    assert (header_valid === 1'b0) 
    else   $fatal(1, "Header_valid high. It should be low.");
     assert (header_valid_count === (count + 1)) 
    else   $fatal(1, "The valid header count is not 1. It is %d", header_valid_count);
    $display("PASS: Normal Ethernet frame");
endtask
task automatic test_truncated
    ();
    integer HV_count;
    HV_count = header_valid_count;
    //send truncated 10 bytes
    send_byte(8'hAA, 1'b1, 1'b0);
    repeat (8) begin
        send_byte(8'hCC, 1'b0, 1'b0);
    end
    send_byte(8'hEE, 1'b0, 1'b1);
    send_idle(1);
    assert(header_valid_count === HV_count)
    else $fatal(1, "The header valid count has increased at truncated frame.");

    send_byte(8'hAA, 1'b1, 1'b0);
    repeat (58) begin
        send_byte(8'hCC, 1'b0, 1'b0);
    end
    send_byte(8'hEE, 1'b0, 1'b1);
    send_idle(1);

    assert (dst_mac === 48'hAACCCCCCCCCC) 
    else   $fatal(1, "The Destination MAC is incorrect");
    assert (src_mac === 48'hCCCCCCCCCCCC) 
    else   $fatal(1, "The Source MAC is incorrect");
    assert (ether_type === 16'hCCCC) 
    else   $fatal(1, "The Ether Type is incorrect");
    assert (header_valid === 1'b0) 
    else   $fatal(1, "Header_valid high. It should be low.");
    assert (header_valid_count === (HV_count + 1)) 
    else   $fatal(1, "The valid header count is not 1 different from the count in truncated function. It is %d", header_valid_count);
    $display("PASS: Truncated frame rejection and recovery");
endtask

task automatic test_gap
    ();
    integer count;
    count = header_valid_count;

    // Destination MAC with invalid data gap
    send_byte(8'hAA, 1'b1, 1'b0);
    send_byte(8'hBB, 1'b0, 1'b0);
    send_idle(2);
    send_byte(8'hCC, 1'b0, 1'b0);
    send_byte(8'hDD, 1'b0, 1'b0);
    send_byte(8'hEE, 1'b0, 1'b0);
    send_byte(8'hFF, 1'b0, 1'b0);

    // Source MAC with invalid data gap
    send_byte(8'h11, 1'b0, 1'b0);
    send_byte(8'h22, 1'b0, 1'b0);
    send_idle(3);
    send_byte(8'h33, 1'b0, 1'b0);
    send_byte(8'h44, 1'b0, 1'b0);
    send_byte(8'h55, 1'b0, 1'b0);
    send_byte(8'h66, 1'b0, 1'b0);

    // EtherType with invalid data gap
    send_byte(8'h08, 1'b0, 1'b0);
    send_idle(1);
    send_byte(8'h00, 1'b0, 1'b0);

    // Payload
    repeat (45) begin
        send_byte(8'h00, 1'b0, 1'b0);
    end
    send_byte(8'h00, 1'b0, 1'b1);
    send_idle(1);
    #1;

    assert (dst_mac === 48'hAABBCCDDEEFF)
    else $fatal(1, "Destination MAC incorrect during gap test");

    assert (src_mac === 48'h112233445566)
    else $fatal(1, "Source MAC incorrect during gap test");

    assert (ether_type === 16'h0800)
    else $fatal(1, "EtherType incorrect during gap test");

    assert (header_valid === 1'b0)
    else $fatal(1, "Header valid should be low");

    assert (header_valid_count === (count + 1))
    else $fatal(1, "Incorrect header valid count during gap test");

    assert (test.byte_counter === 4'd0)
    else $fatal(1, "Byte counter did not reset after EOF");

    $display("PASS: Invalid-data gap test");
endtask

task automatic test_back_to_back
    ();
    integer count;
    count = header_valid_count;

    // Send first frame
    send_byte(8'hAA, 1'b1, 1'b0);
    repeat (58) begin
        send_byte(8'hBB, 1'b0, 1'b0);
    end
    send_byte(8'hCC, 1'b0, 1'b1);

    // Wait for final byte to be captured
    @(posedge clk);
    #1;

    assert (dst_mac === 48'hAABBBBBBBBBB)
    else $fatal(1, "First destination MAC incorrect");

    assert (src_mac === 48'hBBBBBBBBBBBB)
    else $fatal(1, "First source MAC incorrect");

    assert (ether_type === 16'hBBBB)
    else $fatal(1, "First EtherType incorrect");

    assert (header_valid_count === (count + 1))
    else $fatal(1, "First frame header count incorrect");

    // Immediately send second frame
    send_byte(8'h11, 1'b1, 1'b0);
    repeat (58) begin
        send_byte(8'h22, 1'b0, 1'b0);
    end
    send_byte(8'h33, 1'b0, 1'b1);
    send_idle(1);
    #1;

    assert (dst_mac === 48'h112222222222)
    else $fatal(1, "Second destination MAC incorrect");

    assert (src_mac === 48'h222222222222)
    else $fatal(1, "Second source MAC incorrect");

    assert (ether_type === 16'h2222)
    else $fatal(1, "Second EtherType incorrect");

    assert (header_valid_count === (count + 2))
    else $fatal(1, "Back-to-back frame count incorrect");

    assert (header_valid === 1'b0)
    else $fatal(1, "Header valid should be low");

    $display("PASS: Back-to-back frame test");
endtask

task automatic test_midframe_reset
    ();
    integer count;
    count = header_valid_count;

    // Send incomplete header
    send_byte(8'hAA, 1'b1, 1'b0);
    repeat (4) begin
        send_byte(8'hBB, 1'b0, 1'b0);
    end

    // Allow the fifth byte to be captured
    @(posedge clk);
    #1;

    // Assert asynchronous reset during reception
    rst_n = 1'b0;
    #1;

    assert (dst_mac === 48'd0)
    else $fatal(1, "Destination MAC did not reset");

    assert (src_mac === 48'd0)
    else $fatal(1, "Source MAC did not reset");

    assert (ether_type === 16'd0)
    else $fatal(1, "EtherType did not reset");

    assert (header_valid === 1'b0)
    else $fatal(1, "Header valid did not reset");

    assert (test.byte_counter === 4'd0)
    else $fatal(1, "Byte counter did not reset");

    assert (header_valid_count === count)
    else $fatal(1, "Incomplete header incorrectly accepted");

    send_idle(2);
    #1;
    rst_n = 1'b1;

    // Send complete recovery frame
    send_byte(8'hAA, 1'b1, 1'b0);
    repeat (58) begin
        send_byte(8'hBB, 1'b0, 1'b0);
    end
    send_byte(8'hCC, 1'b0, 1'b1);
    send_idle(1);
    #1;

    assert (dst_mac === 48'hAABBBBBBBBBB)
    else $fatal(1, "Destination MAC incorrect after reset");

    assert (src_mac === 48'hBBBBBBBBBBBB)
    else $fatal(1, "Source MAC incorrect after reset");

    assert (ether_type === 16'hBBBB)
    else $fatal(1, "EtherType incorrect after reset");

    assert (header_valid_count === (count + 1))
    else $fatal(1, "Header count incorrect after reset");

    assert (header_valid === 1'b0)
    else $fatal(1, "Header valid should be low after frame");

    $display("PASS: Mid-frame reset and recovery test");
endtask

task automatic test_header_timing
    ();
    integer count;
    count = header_valid_count;

    // Send all 14 header bytes
    for (integer i = 0; i < 14; i++) begin

        if (i == 0)
            send_byte(8'hAA, 1'b1, 1'b0);
        else
            send_byte(8'hBB, 1'b0, 1'b0);

        // Wait for byte capture and register updates
        @(posedge clk);
        #1;

        if (i < 13) begin
            assert (header_valid === 1'b0)
            else $fatal(1, "Header valid asserted early at index %d", i);
        end
        else begin
            assert (header_valid === 1'b1)
            else $fatal(1, "Header valid did not assert on byte 14");
        end
    end

    // Insert an invalid cycle immediately after header
    send_idle(1);
    @(posedge clk);
    #1;

    assert (header_valid === 1'b0)
    else $fatal(1, "Header valid lasted more than one cycle");

    // Send remaining payload
    repeat (45) begin
        send_byte(8'h00, 1'b0, 1'b0);
    end
    send_byte(8'h00, 1'b0, 1'b1);
    send_idle(1);
    #1;

    assert (header_valid_count === (count + 1))
    else $fatal(1, "Incorrect number of header-valid cycles");

    assert (header_valid === 1'b0)
    else $fatal(1, "Header valid incorrectly asserted");

    $display("PASS: Exact header-valid timing test");
endtask
initial begin
    $dumpfile("sim/ethernet_parser.vcd");
    $dumpvars(0, ethernet_parser_tb);
end
endmodule