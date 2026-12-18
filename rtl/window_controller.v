`timescale 1ns / 1ps

// Pure Verilog Sliding-Window Controller + Ring Buffer (Phase 6)
// Stores incoming rounds in a ring buffer, forms commit+buffer windows,
// drives uf_core, accumulates logical observable across windows, and tracks backlog.
module window_controller #(
    parameter integer RING_DEPTH     = 16,
    parameter integer MAX_ROUND_BITS = 64,
    parameter integer NODE_W         = 12
) (
    input  wire                      clk,
    input  wire                      rst_n,

    // Configuration
    input  wire [7:0]                cfg_win_commit,
    input  wire [7:0]                cfg_win_buffer,
    input  wire [7:0]                cfg_det_per_round,
    input  wire [31:0]               cfg_round_period,

    // Paced Round Input (from Round Injector)
    input  wire                      rnd_valid,
    output wire                      rnd_ready,
    input  wire [15:0]               rnd_shot_id,
    input  wire [7:0]                rnd_idx,
    input  wire                      rnd_last,
    input  wire [MAX_ROUND_BITS-1:0] rnd_defects,

    // UF Core Interface
    output reg                       core_defect_we,
    output reg  [NODE_W-1:0]         core_defect_addr,
    output reg                       core_defect_data,
    output reg                       core_start,
    input  wire                      core_busy,
    input  wire                      core_done,
    input  wire                      core_pred_obs,
    input  wire [31:0]               core_decode_cycles,

    // Result Output (per window)
    output reg                       win_res_valid,
    output reg  [15:0]               win_res_shot_id,
    output reg  [15:0]               win_res_win_id,
    output reg                       win_res_pred_obs,
    output reg  [31:0]               win_res_decode_cycles,
    output reg  [31:0]               win_res_react_time,
    output reg  [11:0]               win_res_qdepth,
    output reg                       win_res_deadline_miss,
    output reg                       win_res_overflow,
    output reg                       win_res_is_last
);

    localparam integer PTR_W = $clog2(RING_DEPTH);

    reg [MAX_ROUND_BITS-1:0] ring_defects [0:RING_DEPTH-1];
    reg [31:0]               ring_arr_cyc [0:RING_DEPTH-1];
    reg [15:0]               ring_shot_id [0:RING_DEPTH-1];
    reg                      ring_last    [0:RING_DEPTH-1];

    reg [PTR_W-1:0] wr_ptr;
    reg [PTR_W-1:0] rd_ptr;
    reg [7:0]       count;
    reg [31:0]      free_cycle;
    reg             overflow_seen;

    // Backpressure when ring is full, and flag overflow if valid arrives while full
    assign rnd_ready = (count < RING_DEPTH);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            free_cycle    <= 32'd0;
            overflow_seen <= 1'b0;
        end else begin
            free_cycle <= free_cycle + 32'd1;
            if (rnd_valid && !rnd_ready) begin
                overflow_seen <= 1'b1;
            end
        end
    end

    localparam [2:0]
        WC_IDLE      = 3'd0,
        WC_LOAD_CORE = 3'd1,
        WC_START     = 3'd2,
        WC_WAIT_CORE = 3'd3,
        WC_ADVANCE   = 3'd4;

    reg [2:0]        state;
    reg [7:0]        load_r_idx;
    reg [7:0]        load_b_idx;
    reg [7:0]        win_rounds;
    reg [NODE_W-1:0] node_wr_idx;
    reg [15:0]       cur_win_id;
    reg [15:0]       cur_shot_id;
    reg              cur_is_last;
    reg [31:0]       cur_last_arr_cyc;
    reg              shot_obs_accum;
    reg [11:0]       issue_qdepth;

    wire [7:0] win_total = cfg_win_commit + cfg_win_buffer;
    wire       last_in_ring = (count > 0) && ring_last[(rd_ptr + count - 1) % RING_DEPTH];
    wire       can_issue = (count >= win_total) || (last_in_ring && (count > 0));

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr               <= 0;
            rd_ptr               <= 0;
            count                <= 8'd0;
            state                <= WC_IDLE;
            core_defect_we       <= 1'b0;
            core_defect_addr     <= 0;
            core_defect_data     <= 1'b0;
            core_start           <= 1'b0;
            win_res_valid        <= 1'b0;
            win_res_shot_id      <= 16'd0;
            win_res_win_id       <= 16'd0;
            win_res_pred_obs     <= 1'b0;
            win_res_decode_cycles<= 32'd0;
            win_res_react_time   <= 32'd0;
            win_res_qdepth       <= 12'd0;
            win_res_deadline_miss<= 1'b0;
            win_res_overflow     <= 1'b0;
            win_res_is_last      <= 1'b0;
            load_r_idx           <= 8'd0;
            load_b_idx           <= 8'd0;
            win_rounds           <= 8'd0;
            node_wr_idx          <= 0;
            cur_win_id           <= 16'd0;
            cur_shot_id          <= 16'd0;
            cur_is_last          <= 1'b0;
            cur_last_arr_cyc     <= 32'd0;
            shot_obs_accum       <= 1'b0;
            issue_qdepth         <= 12'd0;
        end else begin
            core_defect_we <= 1'b0;
            core_start     <= 1'b0;
            win_res_valid  <= 1'b0;

            // Ring write
            if (rnd_valid && rnd_ready) begin
                ring_defects[wr_ptr] <= rnd_defects;
                ring_arr_cyc[wr_ptr] <= free_cycle;
                ring_shot_id[wr_ptr] <= rnd_shot_id;
                ring_last[wr_ptr]    <= rnd_last;
                wr_ptr               <= (wr_ptr + 1'b1) % RING_DEPTH;
            end

            // Ring count update (simultaneous push & pop handled in WC_ADVANCE)
            case (state)
                WC_IDLE: begin
                    if (rnd_valid && rnd_ready) begin
                        count <= count + 8'd1;
                    end
                    if (can_issue && !core_busy) begin
                        win_rounds       <= (count >= win_total) ? win_total : count;
                        cur_shot_id      <= ring_shot_id[rd_ptr];
                        cur_is_last      <= (count <= cfg_win_commit) && last_in_ring;
                        cur_last_arr_cyc <= ring_arr_cyc[(rd_ptr + ((count >= win_total) ? win_total : count) - 1) % RING_DEPTH];
                        issue_qdepth     <= (cfg_win_commit != 0) ? (count / cfg_win_commit) : 12'd0;
                        load_r_idx       <= 8'd0;
                        load_b_idx       <= 8'd0;
                        node_wr_idx      <= 0;
                        state            <= WC_LOAD_CORE;
                    end
                end

                WC_LOAD_CORE: begin
                    if (rnd_valid && rnd_ready) begin
                        count <= count + 8'd1;
                    end
                    core_defect_we   <= 1'b1;
                    core_defect_addr <= node_wr_idx;
                    core_defect_data <= ring_defects[(rd_ptr + load_r_idx) % RING_DEPTH][load_b_idx];
                    node_wr_idx      <= node_wr_idx + 1'b1;
                    if (load_b_idx + 1 >= cfg_det_per_round) begin
                        load_b_idx <= 8'd0;
                        if (load_r_idx + 1 >= win_rounds) begin
                            state <= WC_START;
                        end else begin
                            load_r_idx <= load_r_idx + 8'd1;
                        end
                    end else begin
                        load_b_idx <= load_b_idx + 8'd1;
                    end
                end

                WC_START: begin
                    if (rnd_valid && rnd_ready) begin
                        count <= count + 8'd1;
                    end
                    core_start <= 1'b1;
                    state      <= WC_WAIT_CORE;
                end

                WC_WAIT_CORE: begin
                    if (rnd_valid && rnd_ready) begin
                        count <= count + 8'd1;
                    end
                    if (core_done) begin
                        shot_obs_accum        <= cur_is_last ? 1'b0 : (shot_obs_accum ^ core_pred_obs);
                        win_res_valid         <= 1'b1;
                        win_res_shot_id       <= cur_shot_id;
                        win_res_win_id        <= cur_win_id;
                        win_res_pred_obs      <= shot_obs_accum ^ core_pred_obs;
                        win_res_decode_cycles <= core_decode_cycles;
                        win_res_react_time    <= free_cycle - cur_last_arr_cyc;
                        win_res_qdepth        <= issue_qdepth;
                        win_res_deadline_miss <= (cfg_round_period != 32'd0) &&
                                                 (core_decode_cycles > (cfg_win_commit * cfg_round_period));
                        win_res_overflow      <= overflow_seen;
                        win_res_is_last       <= cur_is_last;
                        cur_win_id            <= cur_is_last ? 16'd0 : (cur_win_id + 16'd1);
                        state                 <= WC_ADVANCE;
                    end
                end

                WC_ADVANCE: begin : adv_blk
                    reg [7:0] pop_n;
                    pop_n  = (count >= cfg_win_commit) ? cfg_win_commit : count;
                    rd_ptr <= (rd_ptr + pop_n) % RING_DEPTH;
                    count  <= count - pop_n + ((rnd_valid && rnd_ready) ? 8'd1 : 8'd0);
                    state  <= WC_IDLE;
                end

                default: state <= WC_IDLE;
            endcase
        end
    end

endmodule
