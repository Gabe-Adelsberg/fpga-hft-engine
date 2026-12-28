module ipv4_parser
(
    input logic clk,
    input logic rst_n,
    input logic data_valid,
    input logic [7:0] data_in,
    input logic [15:0] ether_type,
    input logic start_of_packet,
    input logic end_of_packet,

    output logic [3:0] version,
    output logic [3:0] ihl,
    output logic [15:0] total_length,
    output logic [15:0] identification,
    output logic [2:0] flags,
    output logic [12:0] fragment_offset,
    output logic [7:0] ttl,
    output logic [7:0] protocol,
    output logic [15:0] header_checksum,
    output logic [31:0] src_ip,
    output logic [31:0] dst_ip,
    output logic header_valid,
    output logic packet_error,

    output logic [7:0] payload_data,
    output logic payload_valid,
    output logic payload_sof,
    output logic payload_eof
);

logic is_IPV4;
logic invalid;
logic [10:0] byte_counter;
logic [5:0] header_length;
logic last_header_byte;
logic last_packet_byte;

typedef enum logic [1:0]
{
    IDLE,
    HEADER,
    DISCARD,
    PAYLOAD
} state_t;

state_t curr_state, next_state;

// Internal combinational signals
assign is_IPV4 = (ether_type == 16'h0800) &&
                 (data_in[7:4] == 4'd4);

assign header_length = {ihl, 2'b00};

assign last_header_byte =
    (byte_counter == ({5'd0, header_length} - 11'd1));

assign last_packet_byte =
    ({5'd0, byte_counter} == (total_length - 16'd1));

// Header validation
assign invalid =
    ((byte_counter >= 11'd4) &&
    ((total_length < {10'd0, header_length}) ||
     (total_length > 16'd1500))) ||

    ((byte_counter >= 11'd8) &&
    ((flags[2] == 1'b1) ||
     (flags[0] == 1'b1) ||
     (fragment_offset != 13'd0)));

// State register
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

    if(data_valid) begin
        case(curr_state)

            IDLE:
            begin
                if(start_of_packet) begin
                    if(end_of_packet) begin
                        next_state = IDLE;
                    end
                    else if(is_IPV4 && data_in[3:0] >= 4'd5) begin
                        next_state = HEADER;
                    end
                    else begin
                        next_state = DISCARD;
                    end
                end
            end

            HEADER:
            begin
                if(end_of_packet) begin
                    next_state = IDLE;
                end
                else if(invalid) begin
                    next_state = DISCARD;
                end
                else if(last_header_byte) begin
                    if(total_length > {10'd0, header_length}) begin
                        next_state = PAYLOAD;
                    end
                    else begin
                        next_state = DISCARD;
                    end
                end
            end

            PAYLOAD:
            begin
                if(end_of_packet) begin
                    next_state = IDLE;
                end
                else if(last_packet_byte) begin
                    next_state = DISCARD;
                end
            end

            DISCARD:
            begin
                if(end_of_packet) begin
                    next_state = IDLE;
                end
            end

            default: next_state = IDLE;

        endcase
    end
end

endmodule