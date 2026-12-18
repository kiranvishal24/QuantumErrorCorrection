`timescale 1ns / 1ps
`include "qec_uf_defs.vh"

// Pure Verilog AXI4-Stream (32-bit MM2S/S2MM) <-> uf_core Single-Shot Bridge (Phase 5)
// Accepts syndrome packet:
//   Word 0 (Header): [15:0] shot_id, [23:16] round_idx, [24] last_round, [31:25] payload_words
//   Words 1..payload_words: 32-bit packed defect bits (LSB = node 0)
// Emits 4-word Result Packet (S2MM):
//   Word 0: [15:0] shot_id, [31:16] window_id (0 in single-shot)
//   Word 1: [0] pred_obs, [31:1] 0
//   Word 2: [31:0] decode_cycles
//   Word 3: [31:0] reaction_time_cycles (equals decode_cycles in single-shot), TLAST=1
module uf_axis_bridge #(
    parameter integer NODE_W = 12
) (
    input  wire              clk,
    input  wire              rst_n,

    // AXI4-Stream Slave (from AXI DMA MM2S)
    input  wire [31:0]       s_axis_tdata,
    input  wire              s_axis_tvalid,
    output wire              s_axis_tready,
    input  wire              s_axis_tlast,

    // AXI4-Stream Master (to AXI DMA S2MM)
    output reg  [31:0]       m_axis_tdata,
    output reg               m_axis_tvalid,
    input  wire              m_axis_tready,
    output reg               m_axis_tlast,

    // Core Defect Write & Control
    input  wire [NODE_W-1:0] cfg_num_nodes,
    output reg               defect_wr_en,
    output reg  [NODE_W-1:0] defect_wr_addr,
    output reg               defect_wr_data,
    output reg               core_start,
    input  wire              core_busy,
    input  wire              core_done,
    input  wire              core_pred_obs,
    input  wire [31:0]       core_decode_cycles
);

    localparam [2:0]
        BR_IDLE      = 3'd0,
        BR_RX_WORD   = 3'd1,
        BR_UNPACK    = 3'd2,
        BR_WAIT_CORE = 3'd3,
        BR_TX_RES    = 3'd4;

    reg [2:0]        state;
    reg [15:0]       shot_id;
    reg [6:0]        payload_words_rem;
    reg [31:0]       cur_word;
    reg [4:0]        bit_idx;
    reg [NODE_W-1:0] node_idx;
    reg [1:0]        tx_idx;
    reg              lat_obs;
    reg [31:0]       lat_cycles;

    assign s_axis_tready = (state == BR_IDLE) || (state == BR_RX_WORD);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state             <= BR_IDLE;
            shot_id           <= 16'd0;
            payload_words_rem <= 7'd0;
            cur_word          <= 32'd0;
            bit_idx           <= 5'd0;
            node_idx          <= 0;
            tx_idx            <= 2'd0;
            lat_obs           <= 1'b0;
            lat_cycles        <= 32'd0;
            defect_wr_en      <= 1'b0;
            defect_wr_addr    <= 0;
            defect_wr_data    <= 1'b0;
            core_start        <= 1'b0;
            m_axis_tdata      <= 32'd0;
            m_axis_tvalid     <= 1'b0;
            m_axis_tlast      <= 1'b0;
        end else begin
            defect_wr_en <= 1'b0;
            core_start   <= 1'b0;

            case (state)
                BR_IDLE: begin
                    m_axis_tvalid <= 1'b0;
                    m_axis_tlast  <= 1'b0;
                    if (s_axis_tvalid && s_axis_tready && !core_busy) begin
                        shot_id           <= s_axis_tdata[15:0];
                        payload_words_rem <= s_axis_tdata[31:25];
                        node_idx          <= 0;
                        if (s_axis_tlast || (s_axis_tdata[31:25] == 7'd0)) begin
                            core_start <= 1'b1;
                            state      <= BR_WAIT_CORE;
                        end else begin
                            state      <= BR_RX_WORD;
                        end
                    end
                end

                BR_RX_WORD: begin
                    if (s_axis_tvalid && s_axis_tready) begin
                        cur_word          <= s_axis_tdata;
                        bit_idx           <= 5'd0;
                        payload_words_rem <= payload_words_rem - 7'd1;
                        state             <= BR_UNPACK;
                    end
                end

                BR_UNPACK: begin
                    if (node_idx < cfg_num_nodes) begin
                        defect_wr_en   <= 1'b1;
                        defect_wr_addr <= node_idx;
                        defect_wr_data <= cur_word[bit_idx];
                        node_idx       <= node_idx + 1'b1;
                    end
                    if (bit_idx == 5'd31 || (node_idx + 1 >= cfg_num_nodes)) begin
                        if (payload_words_rem == 7'd0 || (node_idx + 1 >= cfg_num_nodes)) begin
                            core_start <= 1'b1;
                            state      <= BR_WAIT_CORE;
                        end else begin
                            state      <= BR_RX_WORD;
                        end
                    end else begin
                        bit_idx <= bit_idx + 5'd1;
                    end
                end

                BR_WAIT_CORE: begin
                    if (core_done) begin
                        lat_obs       <= core_pred_obs;
                        lat_cycles    <= core_decode_cycles;
                        tx_idx        <= 2'd0;
                        m_axis_tvalid <= 1'b1;
                        m_axis_tdata  <= {16'd0, shot_id};
                        m_axis_tlast  <= 1'b0;
                        state         <= BR_TX_RES;
                    end
                end

                BR_TX_RES: begin
                    if (m_axis_tvalid && m_axis_tready) begin
                        if (tx_idx == 2'd3) begin
                            m_axis_tvalid <= 1'b0;
                            m_axis_tlast  <= 1'b0;
                            state         <= BR_IDLE;
                        end else begin
                            tx_idx <= tx_idx + 2'd1;
                            case (tx_idx)
                                2'd0: begin
                                    m_axis_tdata <= {31'd0, lat_obs};
                                    m_axis_tlast <= 1'b0;
                                end
                                2'd1: begin
                                    m_axis_tdata <= lat_cycles;
                                    m_axis_tlast <= 1'b0;
                                end
                                2'd2: begin
                                    m_axis_tdata <= lat_cycles;
                                    m_axis_tlast <= 1'b1;
                                end
                                default: ;
                            endcase
                        end
                    end
                end

                default: state <= BR_IDLE;
            endcase
        end
    end

endmodule
