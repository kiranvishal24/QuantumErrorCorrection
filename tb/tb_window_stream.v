`timescale 1ns / 1ps
`include "../rtl/qec_uf_defs.vh"

// Self-checking Vivado xsim testbench for Phase 6:
// - Round Injector pacing (T_round)
// - Sliding-Window Controller (commit=3, buffer=3, d=3 8 det/round)
// - Bounded queue below capacity vs queue growth & deadline misses above capacity
// - Independent cycle-counter check
// Pure Verilog-2001.
module tb_window_stream;

    localparam integer MAX_NODES = 512;
    localparam integer MAX_EDGES = 2048;
    localparam integer MAX_ADJ   = 4096;
    localparam integer NODE_W    = 12;
    localparam integer EDGE_W    = 14;
    localparam integer ADJ_W     = 15;

    reg clk;
    initial clk = 1'b0;
    always #5 clk = ~clk;

    reg         rst_n;
    reg  [31:0] cfg_round_period;
    reg  [7:0]  cfg_win_commit;
    reg  [7:0]  cfg_win_buffer;
    reg  [7:0]  cfg_det_per_round;

    reg  [31:0] s_axis_tdata;
    reg         s_axis_tvalid;
    wire        s_axis_tready;
    reg         s_axis_tlast;

    wire        rnd_valid;
    wire        rnd_ready;
    wire [15:0] rnd_shot_id;
    wire [7:0]  rnd_idx;
    wire        rnd_last;
    wire [63:0] rnd_defects;

    reg         tbl_we;
    reg  [1:0]  tbl_sel;
    reg  [ADJ_W-1:0] tbl_addr;
    reg  [63:0] tbl_wdata;

    wire              core_defect_we;
    wire [NODE_W-1:0] core_defect_addr;
    wire              core_defect_data;
    wire              core_start;
    wire              core_busy;
    wire              core_done;
    wire              core_pred_obs;
    wire [31:0]       core_decode_cycles;
    wire [15:0]       core_grow_iters;

    wire        win_res_valid;
    wire [15:0] win_res_shot_id;
    wire [15:0] win_res_win_id;
    wire        win_res_pred_obs;
    wire [31:0] win_res_decode_cycles;
    wire [31:0] win_res_react_time;
    wire [11:0] win_res_qdepth;
    wire        win_res_deadline_miss;
    wire        win_res_overflow;
    wire        win_res_is_last;

    wire [31:0] cnt_total_cycles;
    wire [31:0] cnt_win_count;
    wire [31:0] cnt_max_qdepth;
    wire [31:0] cnt_max_react_time;
    wire [31:0] cnt_miss_count;

    round_injector #(
        .MAX_ROUND_BITS(64),
        .MAX_WORDS     (2)
    ) u_inj (
        .clk             (clk),
        .rst_n           (rst_n),
        .cfg_round_period(cfg_round_period),
        .s_axis_tdata    (s_axis_tdata),
        .s_axis_tvalid   (s_axis_tvalid),
        .s_axis_tready   (s_axis_tready),
        .s_axis_tlast    (s_axis_tlast),
        .rnd_valid       (rnd_valid),
        .rnd_ready       (rnd_ready),
        .rnd_shot_id     (rnd_shot_id),
        .rnd_idx         (rnd_idx),
        .rnd_last        (rnd_last),
        .rnd_defects     (rnd_defects)
    );

    window_controller #(
        .RING_DEPTH    (16),
        .MAX_ROUND_BITS(64),
        .NODE_W        (NODE_W)
    ) u_win (
        .clk                  (clk),
        .rst_n                (rst_n),
        .cfg_win_commit       (cfg_win_commit),
        .cfg_win_buffer       (cfg_win_buffer),
        .cfg_det_per_round    (cfg_det_per_round),
        .cfg_round_period     (cfg_round_period),
        .rnd_valid            (rnd_valid),
        .rnd_ready            (rnd_ready),
        .rnd_shot_id          (rnd_shot_id),
        .rnd_idx              (rnd_idx),
        .rnd_last             (rnd_last),
        .rnd_defects          (rnd_defects),
        .core_defect_we       (core_defect_we),
        .core_defect_addr     (core_defect_addr),
        .core_defect_data     (core_defect_data),
        .core_start           (core_start),
        .core_busy            (core_busy),
        .core_done            (core_done),
        .core_pred_obs        (core_pred_obs),
        .core_decode_cycles   (core_decode_cycles),
        .win_res_valid        (win_res_valid),
        .win_res_shot_id      (win_res_shot_id),
        .win_res_win_id       (win_res_win_id),
        .win_res_pred_obs     (win_res_pred_obs),
        .win_res_decode_cycles(win_res_decode_cycles),
        .win_res_react_time   (win_res_react_time),
        .win_res_qdepth       (win_res_qdepth),
        .win_res_deadline_miss(win_res_deadline_miss),
        .win_res_overflow     (win_res_overflow),
        .win_res_is_last      (win_res_is_last)
    );

    uf_core #(
        .MAX_NODES(MAX_NODES),
        .MAX_EDGES(MAX_EDGES),
        .MAX_ADJ  (MAX_ADJ),
        .NODE_W   (NODE_W),
        .EDGE_W   (EDGE_W),
        .ADJ_W    (ADJ_W),
        .WEIGHT_W (6)
    ) u_core (
        .clk           (clk),
        .rst_n         (rst_n),
        .cfg_num_nodes (12'd48),
        .cfg_num_edges (14'd174),
        .cfg_mode      (`QEC_MODE_WEIGHTED),
        .tbl_we        (tbl_we),
        .tbl_sel       (tbl_sel),
        .tbl_addr      (tbl_addr),
        .tbl_wdata     (tbl_wdata),
        .defect_wr_en  (core_defect_we),
        .defect_wr_addr(core_defect_addr),
        .defect_wr_data(core_defect_data),
        .start         (core_start),
        .busy          (core_busy),
        .done          (core_done),
        .pred_obs      (core_pred_obs),
        .decode_cycles (core_decode_cycles),
        .grow_iters    (core_grow_iters),
        .corr_rd_addr  (14'd0),
        .corr_rd_data  ()
    );

    perf_counters u_cnt (
        .clk                  (clk),
        .rst_n                (rst_n),
        .win_res_valid        (win_res_valid),
        .win_res_decode_cycles(win_res_decode_cycles),
        .win_res_react_time   (win_res_react_time),
        .win_res_qdepth       (win_res_qdepth),
        .win_res_deadline_miss(win_res_deadline_miss),
        .cnt_total_cycles     (cnt_total_cycles),
        .cnt_win_count        (cnt_win_count),
        .cnt_max_qdepth       (cnt_max_qdepth),
        .cnt_max_react_time   (cnt_max_react_time),
        .cnt_miss_count       (cnt_miss_count)
    );

    // Independent TB timer for decode_cycles verification
    reg [31:0] tb_core_timer;
    reg [31:0] tb_last_decode_cycles;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tb_core_timer         <= 32'd0;
            tb_last_decode_cycles <= 32'd0;
        end else begin
            if (core_start) begin
                tb_core_timer <= 32'd1;
            end else if (core_busy) begin
                tb_core_timer <= tb_core_timer + 32'd1;
            end
            if (core_done) begin
                tb_last_decode_cycles <= tb_core_timer;
            end
        end
    end

    reg [31:0] d3_nodes [0:47];
    reg [31:0] d3_edges [0:173];
    reg [15:0] d3_adj   [0:299];

    task send_round;
        input [15:0] shot_id;
        input [7:0]  r_idx;
        input        is_last;
        input [31:0] def_word;
        begin
            @(posedge clk);
            s_axis_tdata  <= {7'd1, is_last, r_idx, shot_id};
            s_axis_tvalid <= 1'b1;
            s_axis_tlast  <= 1'b0;
            wait (s_axis_tready);
            @(posedge clk);
            s_axis_tdata  <= def_word;
            s_axis_tvalid <= 1'b1;
            s_axis_tlast  <= 1'b1;
            wait (s_axis_tready);
            @(posedge clk);
            s_axis_tvalid <= 1'b0;
            s_axis_tlast  <= 1'b0;
        end
    endtask

    integer i, r, fails;

    initial begin
        $readmemh("/home/magiclab/kiran/qec/QuantumErrorCorrection/tb/vectors/d3_r6_nodes.hex", d3_nodes);
        $readmemh("/home/magiclab/kiran/qec/QuantumErrorCorrection/tb/vectors/d3_r6_edges.hex", d3_edges);
        $readmemh("/home/magiclab/kiran/qec/QuantumErrorCorrection/tb/vectors/d3_r6_adj.hex",   d3_adj);

        fails             = 0;
        rst_n             = 1'b0;
        cfg_win_commit    = 8'd3;
        cfg_win_buffer    = 8'd3;
        cfg_det_per_round = 8'd8;
        cfg_round_period  = 32'd1000;
        s_axis_tdata      = 0;
        s_axis_tvalid     = 0;
        s_axis_tlast      = 0;
        tbl_we            = 0;
        tbl_sel           = 0;
        tbl_addr          = 0;
        tbl_wdata         = 0;

        repeat (5) @(posedge clk);
        rst_n = 1'b1;

        // Load d=3 DEM
        for (i = 0; i < 48; i = i + 1) begin
            @(posedge clk); tbl_we <= 1; tbl_sel <= 0; tbl_addr <= i[ADJ_W-1:0]; tbl_wdata <= {32'd0, d3_nodes[i]};
        end
        for (i = 0; i < 174; i = i + 1) begin
            @(posedge clk); tbl_we <= 1; tbl_sel <= 1; tbl_addr <= i[ADJ_W-1:0]; tbl_wdata <= {32'd0, d3_edges[i]};
        end
        for (i = 0; i < 300; i = i + 1) begin
            @(posedge clk); tbl_we <= 1; tbl_sel <= 2; tbl_addr <= i[ADJ_W-1:0]; tbl_wdata <= {48'd0, d3_adj[i]};
        end
        @(posedge clk); tbl_we <= 0;

        // -------------------------------------------------------------------
        // Test 1: Below-capacity rate (T_round = 3000, 6 rounds -> 2 windows)
        // -------------------------------------------------------------------
        $display("=== Phase 6 Test 1: Below-Capacity Streaming (T_round=3000) ===");
        cfg_round_period = 32'd3000;
        for (r = 0; r < 6; r = r + 1) begin
            send_round(16'd1, r[7:0], (r == 5), (r == 2) ? 32'h0000_0003 : 32'h0);
        end
        wait (cnt_win_count == 32'd2);
        repeat (10) @(posedge clk);
        if (cnt_miss_count != 0 || cnt_max_qdepth > 2) begin
            $display("FAIL Test 1: miss=%0d max_qdepth=%0d", cnt_miss_count, cnt_max_qdepth);
            fails = fails + 1;
        end
        if (win_res_decode_cycles !== tb_last_decode_cycles) begin
            $display("FAIL Test 1: counter mismatch hw=%0d tb=%0d", win_res_decode_cycles, tb_last_decode_cycles);
            fails = fails + 1;
        end

        // -------------------------------------------------------------------
        // Test 2: Above-capacity overload (T_round = 50, 12 rounds)
        // -------------------------------------------------------------------
        $display("=== Phase 6 Test 2: Overload Streaming (T_round=50) ===");
        cfg_round_period = 32'd50;
        for (r = 0; r < 12; r = r + 1) begin
            send_round(16'd2, r[7:0], (r == 11), 32'h0000_0001);
        end
        wait (cnt_win_count >= 32'd6);
        repeat (10) @(posedge clk);
        if (cnt_miss_count == 0 || cnt_max_qdepth < 2) begin
            $display("FAIL Test 2 (expected misses & queue growth): miss=%0d max_qdepth=%0d",
                     cnt_miss_count, cnt_max_qdepth);
            fails = fails + 1;
        end

        $display("==================================================");
        $display("Phase 6 Streaming Summary: wins=%0d max_q=%0d misses=%0d failures=%0d",
                 cnt_win_count, cnt_max_qdepth, cnt_miss_count, fails);
        $display("==================================================");
        if (fails != 0) begin
            $display("FATAL: Phase 6 testbench failed!");
            $stop;
        end
        $finish;
    end

endmodule
