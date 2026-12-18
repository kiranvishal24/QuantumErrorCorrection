`timescale 1ns / 1ps

// Pure Verilog Performance & Backlog Counters (Phase 6)
module perf_counters (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        win_res_valid,
    input  wire [31:0] win_res_decode_cycles,
    input  wire [31:0] win_res_react_time,
    input  wire [11:0] win_res_qdepth,
    input  wire        win_res_deadline_miss,

    output reg  [31:0] cnt_total_cycles,
    output reg  [31:0] cnt_win_count,
    output reg  [31:0] cnt_max_qdepth,
    output reg  [31:0] cnt_max_react_time,
    output reg  [31:0] cnt_miss_count
);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt_total_cycles   <= 32'd0;
            cnt_win_count      <= 32'd0;
            cnt_max_qdepth     <= 32'd0;
            cnt_max_react_time <= 32'd0;
            cnt_miss_count     <= 32'd0;
        end else begin
            cnt_total_cycles <= cnt_total_cycles + 32'd1;
            if (win_res_valid) begin
                cnt_win_count <= cnt_win_count + 32'd1;
                if ({20'd0, win_res_qdepth} > cnt_max_qdepth) begin
                    cnt_max_qdepth <= {20'd0, win_res_qdepth};
                end
                if (win_res_react_time > cnt_max_react_time) begin
                    cnt_max_react_time <= win_res_react_time;
                end
                if (win_res_deadline_miss) begin
                    cnt_miss_count <= cnt_miss_count + 32'd1;
                end
            end
        end
    end

endmodule
