`timescale 1ns / 1ps

// Pure Verilog Round Injector (Phase 6)
// Accepts 32-bit AXI4-Stream round packets and releases one complete round
// every cfg_round_period PL clock cycles (or back-to-back if cfg_round_period == 0).
module round_injector #(
    parameter integer MAX_ROUND_BITS = 128,
    parameter integer MAX_WORDS      = 4
) (
    input  wire                      clk,
    input  wire                      rst_n,
    input  wire [31:0]               cfg_round_period,

    // AXI4-Stream Slave (from AXI DMA MM2S)
    input  wire [31:0]               s_axis_tdata,
    input  wire                      s_axis_tvalid,
    output wire                      s_axis_tready,
    input  wire                      s_axis_tlast,

    // Paced Round Output (to Window Controller)
    output reg                       rnd_valid,
    input  wire                      rnd_ready,
    output reg  [15:0]               rnd_shot_id,
    output reg  [7:0]                rnd_idx,
    output reg                       rnd_last,
    output reg  [MAX_ROUND_BITS-1:0] rnd_defects
);

    localparam [1:0]
        INJ_HDR  = 2'd0,
        INJ_PAY  = 2'd1,
        INJ_PACE = 2'd2;

    reg [1:0]  state;
    reg [6:0]  words_rem;
    reg [2:0]  word_idx;
    reg [31:0] pace_cnt;

    assign s_axis_tready = (state == INJ_HDR) || (state == INJ_PAY);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= INJ_HDR;
            words_rem   <= 7'd0;
            word_idx    <= 3'd0;
            pace_cnt    <= 32'd0;
            rnd_valid   <= 1'b0;
            rnd_shot_id <= 16'd0;
            rnd_idx     <= 8'd0;
            rnd_last    <= 1'b0;
            rnd_defects <= {MAX_ROUND_BITS{1'b0}};
        end else begin
            if (pace_cnt != 32'd0) begin
                pace_cnt <= pace_cnt - 32'd1;
            end

            case (state)
                INJ_HDR: begin
                    rnd_valid <= 1'b0;
                    if (s_axis_tvalid && s_axis_tready) begin
                        rnd_shot_id <= s_axis_tdata[15:0];
                        rnd_idx     <= s_axis_tdata[23:16];
                        rnd_last    <= s_axis_tdata[24];
                        words_rem   <= s_axis_tdata[31:25];
                        word_idx    <= 3'd0;
                        rnd_defects <= {MAX_ROUND_BITS{1'b0}};
                        if (s_axis_tlast || (s_axis_tdata[31:25] == 7'd0)) begin
                            state <= INJ_PACE;
                        end else begin
                            state <= INJ_PAY;
                        end
                    end
                end

                INJ_PAY: begin
                    if (s_axis_tvalid && s_axis_tready) begin
                        if (word_idx < MAX_WORDS) begin
                            rnd_defects[word_idx*32 +: 32] <= s_axis_tdata;
                        end
                        word_idx  <= word_idx + 3'd1;
                        words_rem <= words_rem - 7'd1;
                        if (s_axis_tlast || (words_rem <= 7'd1)) begin
                            state <= INJ_PACE;
                        end
                    end
                end

                INJ_PACE: begin
                    if (!rnd_valid && (pace_cnt == 32'd0)) begin
                        rnd_valid <= 1'b1;
                        pace_cnt  <= (cfg_round_period > 32'd1) ? (cfg_round_period - 32'd1) : 32'd0;
                    end else if (rnd_valid && rnd_ready) begin
                        rnd_valid <= 1'b0;
                        state     <= INJ_HDR;
                    end
                end

                default: state <= INJ_HDR;
            endcase
        end
    end

endmodule
