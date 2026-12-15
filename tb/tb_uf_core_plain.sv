`timescale 1ns / 1ps
`include "../rtl/qec_uf_defs.vh"

// Self-checking Vivado xsim testbench for Phase 3: uf_core (plain mode, d=3 and d=5)
module tb_uf_core_plain;

    localparam integer MAX_NODES = 512;
    localparam integer MAX_EDGES = 2048;
    localparam integer MAX_ADJ   = 4096;
    localparam integer NODE_W    = 12;
    localparam integer EDGE_W    = 14;
    localparam integer ADJ_W     = 15;
    localparam integer WEIGHT_W  = 6;
    localparam [NODE_W-1:0] BOUNDARY_ID = {NODE_W{1'b1}};

    reg                 clk = 1'b0;
    always #5 clk = ~clk; // 100 MHz simulation clock

    reg                 rst_n;
    reg  [NODE_W-1:0]   cfg_num_nodes;
    reg  [EDGE_W-1:0]   cfg_num_edges;
    reg  [1:0]          cfg_mode;

    reg                 tbl_we;
    reg  [1:0]          tbl_sel;
    reg  [ADJ_W-1:0]    tbl_addr;
    reg  [63:0]         tbl_wdata;

    reg                 defect_wr_en;
    reg  [NODE_W-1:0]   defect_wr_addr;
    reg                 defect_wr_data;

    reg                 start;
    wire                busy;
    wire                done;
    wire                pred_obs;
    wire [31:0]         decode_cycles;
    wire [15:0]         grow_iters;

    reg  [EDGE_W-1:0]   corr_rd_addr;
    wire                corr_rd_data;

    uf_core #(
        .MAX_NODES(MAX_NODES),
        .MAX_EDGES(MAX_EDGES),
        .MAX_ADJ  (MAX_ADJ),
        .NODE_W   (NODE_W),
        .EDGE_W   (EDGE_W),
        .ADJ_W    (ADJ_W),
        .WEIGHT_W (WEIGHT_W)
    ) dut (
        .clk           (clk),
        .rst_n         (rst_n),
        .cfg_num_nodes (cfg_num_nodes),
        .cfg_num_edges (cfg_num_edges),
        .cfg_mode      (cfg_mode),
        .tbl_we        (tbl_we),
        .tbl_sel       (tbl_sel),
        .tbl_addr      (tbl_addr),
        .tbl_wdata     (tbl_wdata),
        .defect_wr_en  (defect_wr_en),
        .defect_wr_addr(defect_wr_addr),
        .defect_wr_data(defect_wr_data),
        .start         (start),
        .busy          (busy),
        .done          (done),
        .pred_obs      (pred_obs),
        .decode_cycles (decode_cycles),
        .grow_iters    (grow_iters),
        .corr_rd_addr  (corr_rd_addr),
        .corr_rd_data  (corr_rd_data)
    );

    // Shadow copy of graph in TB for invariant verification
    reg [NODE_W-1:0] tb_edge_a [0:MAX_EDGES-1];
    reg [NODE_W-1:0] tb_edge_b [0:MAX_EDGES-1];
    reg              tb_edge_obs[0:MAX_EDGES-1];
    reg [MAX_NODES-1:0] tb_in_defects;
    integer          tb_adj_cnt[0:MAX_NODES-1];
    integer          tb_adj_list[0:MAX_NODES-1][0:31];
    integer          total_tests = 0;
    integer          total_fails = 0;

    task automatic clear_graph_shadow(input integer n_nodes);
        integer i;
        begin
            for (i = 0; i < n_nodes; i = i + 1) begin
                tb_adj_cnt[i] = 0;
            end
        end
    endtask

    task automatic write_edge(
        input integer eid,
        input integer na,
        input integer nb,
        input integer w,
        input integer obs
    );
        begin
            tb_edge_a[eid]   = na[NODE_W-1:0];
            tb_edge_b[eid]   = nb[NODE_W-1:0];
            tb_edge_obs[eid] = obs[0];
            tb_adj_list[na][tb_adj_cnt[na]] = eid;
            tb_adj_cnt[na] = tb_adj_cnt[na] + 1;
            if (nb != BOUNDARY_ID) begin
                tb_adj_list[nb][tb_adj_cnt[nb]] = eid;
                tb_adj_cnt[nb] = tb_adj_cnt[nb] + 1;
            end

            @(posedge clk);
            tbl_we    <= 1'b1;
            tbl_sel   <= 2'd1;
            tbl_addr  <= eid[ADJ_W-1:0];
            tbl_wdata <= {32'd0, 1'b1, obs[0], w[5:0], nb[11:0], na[11:0]};
            @(posedge clk);
            tbl_we    <= 1'b0;
        end
    endtask

    task automatic finalize_nodes_and_adj(input integer n_nodes);
        integer i, k, off;
        begin
            off = 0;
            for (i = 0; i < n_nodes; i = i + 1) begin
                @(posedge clk);
                tbl_we    <= 1'b1;
                tbl_sel   <= 2'd0;
                tbl_addr  <= i[ADJ_W-1:0];
                tbl_wdata <= {43'd0, 1'b1, tb_adj_cnt[i][4:0], off[14:0]};
                for (k = 0; k < tb_adj_cnt[i]; k = k + 1) begin
                    @(posedge clk);
                    tbl_we    <= 1'b1;
                    tbl_sel   <= 2'd2;
                    tbl_addr  <= (off + k);
                    tbl_wdata <= {50'd0, tb_adj_list[i][k][13:0]};
                end
                off = off + tb_adj_cnt[i];
            end
            @(posedge clk);
            tbl_we <= 1'b0;
        end
    endtask

    // Build a 1-round code-capacity planar grid graph of size (R x C) checks
    // Every check connects to right (if c+1 < C else boundary) and down (if r+1 < R else boundary)
    // Logical Z observable = left boundary / column-0 edges
    task automatic build_grid_graph(input integer rows, input integer cols);
        integer r, c, n, eid, n_nodes;
        begin
            n_nodes = rows * cols;
            clear_graph_shadow(n_nodes);
            eid = 0;
            for (r = 0; r < rows; r = r + 1) begin
                for (c = 0; c < cols; c = c + 1) begin
                    n = r * cols + c;
                    // Horizontal right edge
                    if (c + 1 < cols) begin
                        write_edge(eid, n, n + 1, 2, 0);
                        eid = eid + 1;
                    end else begin
                        write_edge(eid, n, BOUNDARY_ID, 2, 0);
                        eid = eid + 1;
                    end
                    // Left boundary on column 0 (carries logical observable)
                    if (c == 0) begin
                        write_edge(eid, n, BOUNDARY_ID, 2, 1);
                        eid = eid + 1;
                    end
                    // Vertical down edge
                    if (r + 1 < rows) begin
                        write_edge(eid, n, n + cols, 2, 0);
                        eid = eid + 1;
                    end else begin
                        write_edge(eid, n, BOUNDARY_ID, 2, 0);
                        eid = eid + 1;
                    end
                    // Top boundary on row 0
                    if (r == 0) begin
                        write_edge(eid, n, BOUNDARY_ID, 2, 0);
                        eid = eid + 1;
                    end
                end
            end
            cfg_num_nodes <= n_nodes[NODE_W-1:0];
            cfg_num_edges <= eid[EDGE_W-1:0];
            finalize_nodes_and_adj(n_nodes);
        end
    endtask

    task automatic run_and_check(input [MAX_NODES-1:0] defects, input string test_name);
        integer i, eid, timeout;
        reg [MAX_NODES-1:0] syn_check;
        reg                 obs_check;
        begin
            total_tests = total_tests + 1;
            tb_in_defects = defects;

            // Load defects
            for (i = 0; i < cfg_num_nodes; i = i + 1) begin
                @(posedge clk);
                defect_wr_en   <= 1'b1;
                defect_wr_addr <= i[NODE_W-1:0];
                defect_wr_data <= defects[i];
            end
            @(posedge clk);
            defect_wr_en <= 1'b0;

            // Pulse start
            @(posedge clk);
            start <= 1'b1;
            @(posedge clk);
            start <= 1'b0;

            // Wait for done
            timeout = 0;
            while (!done && timeout < 500000) begin
                @(posedge clk);
                timeout = timeout + 1;
            end
            if (!done) begin
                $display("FAIL [%s]: timeout waiting for done!", test_name);
                total_fails = total_fails + 1;
                disable run_and_check;
            end

            // Verify syndrome cancellation and observable XOR
            syn_check = {MAX_NODES{1'b0}};
            obs_check = 1'b0;
            for (eid = 0; eid < cfg_num_edges; eid = eid + 1) begin
                corr_rd_addr <= eid[EDGE_W-1:0];
                @(posedge clk); #1;
                if (corr_rd_data) begin
                    syn_check[tb_edge_a[eid]] = syn_check[tb_edge_a[eid]] ^ 1'b1;
                    if (tb_edge_b[eid] != BOUNDARY_ID) begin
                        syn_check[tb_edge_b[eid]] = syn_check[tb_edge_b[eid]] ^ 1'b1;
                    end
                    obs_check = obs_check ^ tb_edge_obs[eid];
                end
            end

            for (i = 0; i < cfg_num_nodes; i = i + 1) begin
                if (syn_check[i] !== tb_in_defects[i]) begin
                    $display("FAIL [%s]: syndrome mismatch at node %0d (got %b, exp %b)",
                             test_name, i, syn_check[i], tb_in_defects[i]);
                    total_fails = total_fails + 1;
                end
            end
            if (obs_check !== pred_obs) begin
                $display("FAIL [%s]: pred_obs mismatch (got %b, exp %b)", test_name, pred_obs, obs_check);
                total_fails = total_fails + 1;
            end
        end
    endtask

    integer t;
    reg [31:0] lfsr;
    reg [MAX_NODES-1:0] rand_def;

    initial begin
        rst_n         = 1'b0;
        cfg_num_nodes = 0;
        cfg_num_edges = 0;
        cfg_mode      = `QEC_MODE_PLAIN;
        tbl_we        = 1'b0;
        tbl_sel       = 0;
        tbl_addr      = 0;
        tbl_wdata     = 0;
        defect_wr_en  = 1'b0;
        defect_wr_addr= 0;
        defect_wr_data= 0;
        start         = 1'b0;
        corr_rd_addr  = 0;
        lfsr          = 32'hCAFE_BEEF;

        repeat (5) @(posedge clk);
        rst_n = 1'b1;

        // -------------------------------------------------------------------
        // d = 3 (2x2 = 4 check nodes)
        // -------------------------------------------------------------------
        $display("=== Testing d=3 (2x2 grid) ===");
        build_grid_graph(2, 2);
        run_and_check(512'h0, "d3_zero_defects");
        run_and_check(512'h1, "d3_single_defect_0");
        run_and_check(512'h3, "d3_adj_pair_0_1");
        run_and_check(512'h9, "d3_diag_pair_0_3");
        run_and_check(512'hF, "d3_all_defects");

        for (t = 0; t < 1000; t = t + 1) begin
            lfsr = {lfsr[30:0], lfsr[31] ^ lfsr[21] ^ lfsr[1] ^ lfsr[0]};
            rand_def = {{(MAX_NODES-4){1'b0}}, lfsr[3:0]};
            run_and_check(rand_def, $sformatf("d3_rand_%0d", t));
        end

        // -------------------------------------------------------------------
        // d = 5 (3x4 = 12 check nodes)
        // -------------------------------------------------------------------
        $display("=== Testing d=5 (3x4 grid) ===");
        build_grid_graph(3, 4);
        run_and_check(512'h000, "d5_zero_defects");
        run_and_check(512'h001, "d5_single_defect_0");
        run_and_check(512'h801, "d5_long_chain_0_11");
        run_and_check(512'hFFF, "d5_all_defects");

        for (t = 0; t < 1000; t = t + 1) begin
            lfsr = {lfsr[30:0], lfsr[31] ^ lfsr[21] ^ lfsr[1] ^ lfsr[0]};
            rand_def = {{(MAX_NODES-12){1'b0}}, lfsr[11:0]};
            run_and_check(rand_def, $sformatf("d5_rand_%0d", t));
        end

        $display("==================================================");
        $display("Phase 3 Plain UF Summary: %0d tests, %0d failures", total_tests, total_fails);
        $display("==================================================");
        if (total_fails != 0) $fatal(1, "Phase 3 testbench failed!");
        $finish;
    end

endmodule
