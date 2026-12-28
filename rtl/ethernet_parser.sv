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
    //first 14 bytes
    input logic clk,
    input logic rst_n,
    input logic [7:0] data_in,
    input logic data_valid,
    input logic start_of_frame,
    input logic end_of_frame,
    output logic [47:0] dst_mac,
    output logic [47:0] src_mac,
    output logic [15:0] ether_type,
    output logic header_valid,

    //payload
    output logic [7:0] payload_data,
    output logic payload_valid,
    output logic payload_sof,
    output logic payload_eof
);

logic [3:0] byte_counter;
logic first_payload_byte;

typedef enum logic [2:0] { 
    IDLE,
    DST,
    SRC,
    TYPE,
    PAYLOAD
} state_t;
state_t curr_state, next_state;

//byte_counter
always_ff @(posedge clk or negedge rst_n)begin
    if(!rst_n) begin
        byte_counter <= 4'd0;
    end else if (data_valid) begin
        if(!end_of_frame) begin
            case (curr_state)
                IDLE: byte_counter <= start_of_frame ? 4'd1 : byte_counter;
                DST, SRC, TYPE: byte_counter <= byte_counter + 4'd1;
                PAYLOAD :;
                default: byte_counter <= 4'd0;
            endcase
        end
        else begin
            byte_counter <= 4'd0;
        end
    end
end

//output register
always_ff @(posedge clk, negedge rst_n)begin
    payload_valid <= 1'b0;
    payload_sof <= 1'b0;
    payload_eof <= 1'b0;

    if(!rst_n)begin
        dst_mac <= 48'd0;
        src_mac <= 48'd0;
        ether_type <= 16'd0;
        header_valid <= 1'd0;
        first_payload_byte <= 1'b0;
        payload_data <= 8'd0;
    end
    else begin
        if(curr_state == TYPE && byte_counter == 4'd13 && data_valid && !end_of_frame) begin
            header_valid <= 1'd1;
        end else begin
            header_valid <= 1'd0;
        end
        if (data_valid)begin
            case(curr_state)
             IDLE: begin if(!end_of_frame) begin
                if (start_of_frame) begin
                dst_mac <= {40'd0, data_in};
                src_mac <= 48'd0;
                ether_type <= 16'd0;
                end
                end
            end
            DST: begin if(!end_of_frame) begin dst_mac <= {dst_mac[39:0], data_in}; end end
            SRC: begin if(!end_of_frame) begin src_mac <= {src_mac[39:0], data_in}; end end
            TYPE: begin if(!end_of_frame) begin
                ether_type <= {ether_type[7:0], data_in};
                if(next_state == PAYLOAD) begin
                    first_payload_byte <= 1'b1;
                end
            end
            end
            PAYLOAD: load_payload();
            default:;
            endcase
        end
    end
end


//state register
always_ff @(posedge clk or negedge rst_n)begin
    if(!rst_n) begin
        curr_state <= IDLE;
    end else begin
        curr_state <= next_state;
    end
end

// State control path
always_comb begin
    next_state = curr_state;

    if (data_valid) begin
        case (curr_state)

            IDLE: begin
                if (start_of_frame && !end_of_frame)
                    next_state = DST;
            end

            DST: begin
                if (end_of_frame)
                    next_state = IDLE;
                else if (byte_counter == 4'd5)
                    next_state = SRC;
            end

            SRC: begin
                if (end_of_frame)
                    next_state = IDLE;
                else if (byte_counter == 4'd11)
                    next_state = TYPE;
            end

            TYPE: begin
                if (end_of_frame)
                    next_state = IDLE;
                else if (byte_counter == 4'd13)
                    next_state = PAYLOAD;
            end

            PAYLOAD: begin
                if (end_of_frame)
                    next_state = IDLE;
            end

            default: next_state = IDLE;

        endcase
    end
end


task automatic load_payload();
    payload_sof <= first_payload_byte;
    payload_eof <= end_of_frame;
    payload_data <= data_in;
    payload_valid <= 1'b1;
    first_payload_byte <= 1'b0;

endtask
endmodule


