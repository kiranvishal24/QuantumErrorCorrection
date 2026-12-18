`timescale 1ns / 1ps
`include "qec_uf_defs.vh"

// Sequential sweep-based Weighted Union-Find + Peeling Core (Phase 3 v1)
// Supports Plain (mode=0) and Weighted (mode=1) growth on arbitrary loaded graphs.
module uf_core #(
    parameter integer MAX_NODES = 512,
    parameter integer MAX_EDGES = 2048,
    parameter integer MAX_ADJ   = 4096,
    parameter integer NODE_W    = 12,
    parameter integer EDGE_W    = 14,
    parameter integer ADJ_W     = 15,
    parameter integer WEIGHT_W  = 6
) (
    input  wire                 clk,
    input  wire                 rst_n,

    // Configuration
    input  wire [NODE_W-1:0]    cfg_num_nodes,
    input  wire [EDGE_W-1:0]    cfg_num_edges,
    input  wire [1:0]           cfg_mode,       // 0=plain, 1=weighted

    // Static Graph Table Write Port (active when !busy)
    input  wire                 tbl_we,
    input  wire [1:0]           tbl_sel,        // 0=node, 1=edge, 2=adj
    input  wire [ADJ_W-1:0]     tbl_addr,
    input  wire [63:0]          tbl_wdata,

    // Defect Input Write Port (active when !busy)
    input  wire                 defect_wr_en,
    input  wire [NODE_W-1:0]    defect_wr_addr,
    input  wire                 defect_wr_data,

    // Control / Status
    input  wire                 start,
    output reg                  busy,
    output reg                  done,
    output reg                  pred_obs,
    output reg  [31:0]          decode_cycles,
    output reg  [15:0]          grow_iters,

    // Correction Edge Readout Port
    input  wire [EDGE_W-1:0]    corr_rd_addr,
    output wire                 corr_rd_data
);

    localparam [NODE_W-1:0] BOUNDARY_ID = {NODE_W{1'b1}};

    // -----------------------------------------------------------------------
    // Static Graph Memories
    // -----------------------------------------------------------------------
    // Node static: {in_commit[0], degree[4:0], adj_offset[ADJ_W-1:0]}
    reg [ADJ_W-1:0]  node_adj_off  [0:MAX_NODES-1];
    reg [4:0]        node_deg      [0:MAX_NODES-1];
    reg              node_in_commit[0:MAX_NODES-1];

    // Edge static: node_a, node_b, weight, obs, in_commit, partner
    reg [NODE_W-1:0]   edge_node_a   [0:MAX_EDGES-1];
    reg [NODE_W-1:0]   edge_node_b   [0:MAX_EDGES-1];
    reg [WEIGHT_W-1:0] edge_weight   [0:MAX_EDGES-1];
    reg                edge_obs      [0:MAX_EDGES-1];
    reg                edge_in_commit[0:MAX_EDGES-1];
    reg [EDGE_W-1:0]   edge_partner  [0:MAX_EDGES-1];

    // Adjacency list: edge_id
    reg [EDGE_W-1:0] adj_edge_id   [0:MAX_ADJ-1];

    always @(posedge clk) begin
        if (tbl_we && !busy) begin
            case (tbl_sel)
                2'd0: begin
                    node_adj_off[tbl_addr[NODE_W-1:0]]   <= tbl_wdata[ADJ_W-1:0];
                    node_deg[tbl_addr[NODE_W-1:0]]       <= tbl_wdata[19:15];
                    node_in_commit[tbl_addr[NODE_W-1:0]] <= tbl_wdata[20];
                end
                2'd1: begin
                    edge_node_a[tbl_addr[EDGE_W-1:0]]    <= tbl_wdata[NODE_W-1:0];
                    edge_node_b[tbl_addr[EDGE_W-1:0]]    <= tbl_wdata[12 +: NODE_W];
                    edge_weight[tbl_addr[EDGE_W-1:0]]    <= tbl_wdata[24 +: WEIGHT_W];
                    edge_obs[tbl_addr[EDGE_W-1:0]]       <= tbl_wdata[30];
                    edge_in_commit[tbl_addr[EDGE_W-1:0]] <= tbl_wdata[31];
                    edge_partner[tbl_addr[EDGE_W-1:0]]   <= tbl_wdata[32 +: EDGE_W];
                end
                2'd2: begin
                    adj_edge_id[tbl_addr[ADJ_W-1:0]]     <= tbl_wdata[EDGE_W-1:0];
                end
                default: ;
            endcase
        end
    end

    // -----------------------------------------------------------------------
    // Dynamic Union-Find & Peeling Memories
    // -----------------------------------------------------------------------
    reg [NODE_W-1:0]   uf_parent   [0:MAX_NODES-1];
    reg [NODE_W-1:0]   uf_size     [0:MAX_NODES-1];
    reg                uf_parity   [0:MAX_NODES-1];
    reg                uf_bnd      [0:MAX_NODES-1];
    reg                node_defect     [0:MAX_NODES-1];
    reg                node_defect_orig[0:MAX_NODES-1];

    reg [WEIGHT_W-1:0] edge_eff_weight [0:MAX_EDGES-1];
    reg [WEIGHT_W-1:0] edge_growth     [0:MAX_EDGES-1];
    reg                edge_merged [0:MAX_EDGES-1];
    reg                edge_corr   [0:MAX_EDGES-1];

    reg                peel_visited[0:MAX_NODES-1];
    reg [NODE_W-1:0]   peel_parent [0:MAX_NODES-1];
    reg [EDGE_W-1:0]   peel_pedge  [0:MAX_NODES-1];
    reg [NODE_W-1:0]   bfs_queue   [0:MAX_NODES-1];

    assign corr_rd_data = edge_corr[corr_rd_addr];

    // -----------------------------------------------------------------------
    // FSM States
    // -----------------------------------------------------------------------
    localparam [4:0]
        ST_IDLE          = 5'd0,
        ST_INIT_NODES    = 5'd1,
        ST_INIT_EDGES    = 5'd2,
        ST_GROW_NODE     = 5'd3,
        ST_GROW_FIND     = 5'd4,
        ST_GROW_ADJ      = 5'd5,
        ST_MERGE_EDGE    = 5'd6,
        ST_MERGE_FIND_A  = 5'd7,
        ST_MERGE_FIND_B  = 5'd8,
        ST_MERGE_UNION   = 5'd9,
        ST_CHECK_STOP    = 5'd10,
        ST_CHECK_FIND    = 5'd11,
        ST_PEEL_BND_SCAN = 5'd12,
        ST_PEEL_INT_SCAN = 5'd13,
        ST_PEEL_BFS_ADJ  = 5'd14,
        ST_PEEL_POP      = 5'd15,
        ST_DONE          = 5'd16,
        ST_PASS2_REWEIGHT= 5'd17;

    reg [4:0]        state;
    reg              pass2_active;
    reg [NODE_W-1:0] idx_n;
    reg [EDGE_W-1:0] idx_e;
    reg [4:0]        idx_deg;
    reg              any_odd;

    // Find (with path halving) scratch registers
    reg [NODE_W-1:0] find_curr;
    reg [NODE_W-1:0] find_root_a;
    reg [NODE_W-1:0] find_root_b;

    // Peeling BFS scratch registers
    reg              peel_bnd_mode;
    reg [EDGE_W-1:0] peel_bnd_edge;
    reg [NODE_W-1:0] bfs_head;
    reg [NODE_W-1:0] bfs_tail;
    reg [NODE_W-1:0] bfs_curr;

    // Effective edge weight helper
    function [WEIGHT_W-1:0] get_eff_weight;
        input [1:0]          mode;
        input [NODE_W-1:0]   nb;
        input [WEIGHT_W-1:0] w;
        begin
            if (mode == 2'd0)
                get_eff_weight = (nb == BOUNDARY_ID) ? 6'd1 : 6'd2;
            else
                get_eff_weight = (w == 0) ? 6'd1 : w;
        end
    endfunction

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state         <= ST_IDLE;
            pass2_active  <= 1'b0;
            busy          <= 1'b0;
            done          <= 1'b0;
            pred_obs      <= 1'b0;
            decode_cycles <= 32'd0;
            grow_iters    <= 16'd0;
            idx_n         <= 0;
            idx_e         <= 0;
            idx_deg       <= 0;
            any_odd       <= 1'b0;
            find_curr     <= 0;
            find_root_a   <= 0;
            find_root_b   <= 0;
            peel_bnd_mode <= 1'b0;
            peel_bnd_edge <= 0;
            bfs_head      <= 0;
            bfs_tail      <= 0;
            bfs_curr      <= 0;
        end else begin
            done <= 1'b0;

            // Defect loading while idle
            if (defect_wr_en && !busy) begin
                node_defect[defect_wr_addr]      <= defect_wr_data;
                node_defect_orig[defect_wr_addr] <= defect_wr_data;
            end

            if (busy) begin
                decode_cycles <= decode_cycles + 32'd1;
            end

            case (state)
                ST_IDLE: begin
                    if (start) begin
                        busy          <= 1'b1;
                        pass2_active  <= 1'b0;
                        pred_obs      <= 1'b0;
                        decode_cycles <= 32'd1;
                        grow_iters    <= 16'd0;
                        idx_n         <= 0;
                        state         <= ST_INIT_NODES;
                    end
                end

                ST_INIT_NODES: begin
                    uf_parent[idx_n]    <= idx_n;
                    uf_size[idx_n]      <= {{(NODE_W-1){1'b0}}, 1'b1};
                    uf_parity[idx_n]    <= pass2_active ? node_defect_orig[idx_n] : node_defect[idx_n];
                    node_defect[idx_n]  <= pass2_active ? node_defect_orig[idx_n] : node_defect[idx_n];
                    uf_bnd[idx_n]       <= 1'b0;
                    peel_visited[idx_n] <= 1'b0;
                    if (idx_n + 1 >= cfg_num_nodes) begin
                        idx_e <= 0;
                        state <= ST_INIT_EDGES;
                    end else begin
                        idx_n <= idx_n + 1'b1;
                    end
                end

                ST_INIT_EDGES: begin
                    if (!pass2_active) begin
                        edge_eff_weight[idx_e] <= edge_weight[idx_e];
                    end
                    edge_growth[idx_e] <= 0;
                    edge_merged[idx_e] <= 1'b0;
                    edge_corr[idx_e]   <= 1'b0;
                    if (idx_e + 1 >= cfg_num_edges) begin
                        idx_n <= 0;
                        state <= ST_GROW_NODE;
                    end else begin
                        idx_e <= idx_e + 1'b1;
                    end
                end

                // -----------------------------------------------------------
                // GROW PHASE
                // -----------------------------------------------------------
                ST_GROW_NODE: begin
                    find_curr <= idx_n;
                    state     <= ST_GROW_FIND;
                end

                ST_GROW_FIND: begin
                    if (uf_parent[find_curr] != find_curr) begin
                        uf_parent[find_curr] <= uf_parent[uf_parent[find_curr]]; // path halving
                        find_curr            <= uf_parent[find_curr];
                    end else begin
                        // Root found: find_curr
                        if (uf_parity[find_curr] && !uf_bnd[find_curr] && (node_deg[idx_n] != 0)) begin
                            idx_deg <= 0;
                            state   <= ST_GROW_ADJ;
                        end else begin
                            if (idx_n + 1 >= cfg_num_nodes) begin
                                idx_e <= 0;
                                state <= ST_MERGE_EDGE;
                            end else begin
                                idx_n <= idx_n + 1'b1;
                                state <= ST_GROW_NODE;
                            end
                        end
                    end
                end

                ST_GROW_ADJ: begin
                    begin : grow_adj_blk
                        reg [EDGE_W-1:0]   e;
                        reg [WEIGHT_W-1:0] ew;
                        e  = adj_edge_id[node_adj_off[idx_n] + idx_deg];
                        ew = get_eff_weight(cfg_mode, edge_node_b[e], edge_eff_weight[e]);
                        if (!edge_merged[e] && (edge_growth[e] < ew)) begin
                            edge_growth[e] <= edge_growth[e] + 1'b1;
                        end
                        if (idx_deg + 1 >= node_deg[idx_n]) begin
                            if (idx_n + 1 >= cfg_num_nodes) begin
                                idx_e <= 0;
                                state <= ST_MERGE_EDGE;
                            end else begin
                                idx_n <= idx_n + 1'b1;
                                state <= ST_GROW_NODE;
                            end
                        end else begin
                            idx_deg <= idx_deg + 1'b1;
                        end
                    end
                end

                // -----------------------------------------------------------
                // MERGE PHASE
                // -----------------------------------------------------------
                ST_MERGE_EDGE: begin
                    begin : merge_chk_blk
                        reg [WEIGHT_W-1:0] ew;
                        ew = get_eff_weight(cfg_mode, edge_node_b[idx_e], edge_eff_weight[idx_e]);
                        if (!edge_merged[idx_e] && (edge_growth[idx_e] >= ew)) begin
                            find_curr <= edge_node_a[idx_e];
                            state     <= ST_MERGE_FIND_A;
                        end else begin
                            if (idx_e + 1 >= cfg_num_edges) begin
                                idx_n   <= 0;
                                any_odd <= 1'b0;
                                state   <= ST_CHECK_STOP;
                            end else begin
                                idx_e <= idx_e + 1'b1;
                            end
                        end
                    end
                end

                ST_MERGE_FIND_A: begin
                    if (uf_parent[find_curr] != find_curr) begin
                        uf_parent[find_curr] <= uf_parent[uf_parent[find_curr]];
                        find_curr            <= uf_parent[find_curr];
                    end else begin
                        find_root_a <= find_curr;
                        if (edge_node_b[idx_e] == BOUNDARY_ID) begin
                            if (!uf_bnd[find_curr]) begin
                                edge_merged[idx_e] <= 1'b1;
                                uf_bnd[find_curr]  <= 1'b1;
                            end
                            if (idx_e + 1 >= cfg_num_edges) begin
                                idx_n   <= 0;
                                any_odd <= 1'b0;
                                state   <= ST_CHECK_STOP;
                            end else begin
                                idx_e <= idx_e + 1'b1;
                                state <= ST_MERGE_EDGE;
                            end
                        end else begin
                            find_curr <= edge_node_b[idx_e];
                            state     <= ST_MERGE_FIND_B;
                        end
                    end
                end

                ST_MERGE_FIND_B: begin
                    if (uf_parent[find_curr] != find_curr) begin
                        uf_parent[find_curr] <= uf_parent[uf_parent[find_curr]];
                        find_curr            <= uf_parent[find_curr];
                    end else begin
                        find_root_b <= find_curr;
                        state       <= ST_MERGE_UNION;
                    end
                end

                ST_MERGE_UNION: begin
                    if (find_root_a != find_root_b) begin
                        edge_merged[idx_e] <= 1'b1;
                        if ((uf_size[find_root_a] > uf_size[find_root_b]) ||
                            ((uf_size[find_root_a] == uf_size[find_root_b]) && (find_root_a < find_root_b))) begin
                            uf_parent[find_root_b] <= find_root_a;
                            uf_size[find_root_a]   <= uf_size[find_root_a] + uf_size[find_root_b];
                            uf_parity[find_root_a] <= uf_parity[find_root_a] ^ uf_parity[find_root_b];
                            uf_bnd[find_root_a]    <= uf_bnd[find_root_a] | uf_bnd[find_root_b];
                        end else begin
                            uf_parent[find_root_a] <= find_root_b;
                            uf_size[find_root_b]   <= uf_size[find_root_a] + uf_size[find_root_b];
                            uf_parity[find_root_b] <= uf_parity[find_root_a] ^ uf_parity[find_root_b];
                            uf_bnd[find_root_b]    <= uf_bnd[find_root_a] | uf_bnd[find_root_b];
                        end
                    end
                    if (idx_e + 1 >= cfg_num_edges) begin
                        idx_n   <= 0;
                        any_odd <= 1'b0;
                        state   <= ST_CHECK_STOP;
                    end else begin
                        idx_e <= idx_e + 1'b1;
                        state <= ST_MERGE_EDGE;
                    end
                end

                // -----------------------------------------------------------
                // STOP CHECK
                // -----------------------------------------------------------
                ST_CHECK_STOP: begin
                    find_curr <= idx_n;
                    state     <= ST_CHECK_FIND;
                end

                ST_CHECK_FIND: begin
                    if (uf_parent[find_curr] != find_curr) begin
                        uf_parent[find_curr] <= uf_parent[uf_parent[find_curr]];
                        find_curr            <= uf_parent[find_curr];
                    end else begin
                        if (uf_parity[find_curr] && !uf_bnd[find_curr]) begin
                            any_odd <= 1'b1;
                        end
                        if (idx_n + 1 >= cfg_num_nodes) begin
                            if (any_odd || (uf_parity[find_curr] && !uf_bnd[find_curr])) begin
                                grow_iters <= grow_iters + 16'd1;
                                idx_n      <= 0;
                                state      <= ST_GROW_NODE;
                            end else begin
                                idx_e         <= 0;
                                peel_bnd_mode <= 1'b1;
                                state         <= ST_PEEL_BND_SCAN;
                            end
                        end else begin
                            idx_n <= idx_n + 1'b1;
                            state <= ST_CHECK_STOP;
                        end
                    end
                end

                // -----------------------------------------------------------
                // PEEL PHASE (Pass 1: boundary clusters, Pass 2: internal)
                // -----------------------------------------------------------
                ST_PEEL_BND_SCAN: begin
                    if (edge_merged[idx_e] && (edge_node_b[idx_e] == BOUNDARY_ID) &&
                        !peel_visited[edge_node_a[idx_e]]) begin
                        peel_bnd_edge               <= idx_e;
                        bfs_queue[0]                <= edge_node_a[idx_e];
                        peel_visited[edge_node_a[idx_e]] <= 1'b1;
                        bfs_head                    <= 0;
                        bfs_tail                    <= 1;
                        bfs_curr                    <= edge_node_a[idx_e];
                        idx_deg                     <= 0;
                        state                       <= ST_PEEL_BFS_ADJ;
                    end else begin
                        if (idx_e + 1 >= cfg_num_edges) begin
                            idx_n         <= 0;
                            peel_bnd_mode <= 1'b0;
                            state         <= ST_PEEL_INT_SCAN;
                        end else begin
                            idx_e <= idx_e + 1'b1;
                        end
                    end
                end

                ST_PEEL_INT_SCAN: begin
                    if (!peel_visited[idx_n] && node_defect[idx_n]) begin
                        bfs_queue[0]        <= idx_n;
                        peel_visited[idx_n] <= 1'b1;
                        bfs_head            <= 0;
                        bfs_tail            <= 1;
                        bfs_curr            <= idx_n;
                        idx_deg             <= 0;
                        state               <= ST_PEEL_BFS_ADJ;
                    end else begin
                        if (idx_n + 1 >= cfg_num_nodes) begin
                            if ((cfg_mode == `QEC_MODE_CORRELATED) && !pass2_active) begin
                                idx_e <= 0;
                                state <= ST_PASS2_REWEIGHT;
                            end else begin
                                state <= ST_DONE;
                            end
                        end else begin
                            idx_n <= idx_n + 1'b1;
                        end
                    end
                end

                ST_PEEL_BFS_ADJ: begin
                    if (idx_deg < node_deg[bfs_curr]) begin : bfs_adj_blk
                        reg [EDGE_W-1:0] e;
                        reg [NODE_W-1:0] nbr;
                        e = adj_edge_id[node_adj_off[bfs_curr] + idx_deg];
                        if (edge_merged[e] && (edge_node_b[e] != BOUNDARY_ID)) begin
                            nbr = (edge_node_a[e] == bfs_curr) ? edge_node_b[e] : edge_node_a[e];
                            if (!peel_visited[nbr]) begin
                                peel_visited[nbr]   <= 1'b1;
                                peel_parent[nbr]    <= bfs_curr;
                                peel_pedge[nbr]     <= e;
                                bfs_queue[bfs_tail] <= nbr;
                                bfs_tail            <= bfs_tail + 1'b1;
                            end
                        end
                        idx_deg <= idx_deg + 1'b1;
                    end else begin
                        if (bfs_head + 1 < bfs_tail) begin
                            bfs_head <= bfs_head + 1'b1;
                            bfs_curr <= bfs_queue[bfs_head + 1'b1];
                            idx_deg  <= 0;
                        end else begin
                            // BFS complete; pop leaves from bfs_tail - 1 down to 0
                            bfs_head <= bfs_tail - 1'b1;
                            state    <= ST_PEEL_POP;
                        end
                    end
                end

                ST_PEEL_POP: begin : peel_pop_blk
                    reg [NODE_W-1:0] v;
                    reg [NODE_W-1:0] p;
                    reg [EDGE_W-1:0] pe;
                    v = bfs_queue[bfs_head];
                    if (bfs_head == 0) begin
                        // Root of tree
                        if (peel_bnd_mode && node_defect[v]) begin
                            edge_corr[peel_bnd_edge] <= 1'b1;
                            node_defect[v]           <= 1'b0;
                            if (edge_in_commit[peel_bnd_edge]) begin
                                pred_obs <= pred_obs ^ edge_obs[peel_bnd_edge];
                            end
                        end
                        if (peel_bnd_mode) begin
                            if (idx_e + 1 >= cfg_num_edges) begin
                                idx_n         <= 0;
                                peel_bnd_mode <= 1'b0;
                                state         <= ST_PEEL_INT_SCAN;
                            end else begin
                                idx_e <= idx_e + 1'b1;
                                state <= ST_PEEL_BND_SCAN;
                            end
                        end else begin
                            if (idx_n + 1 >= cfg_num_nodes) begin
                                if ((cfg_mode == `QEC_MODE_CORRELATED) && !pass2_active) begin
                                    idx_e <= 0;
                                    state <= ST_PASS2_REWEIGHT;
                                end else begin
                                    state <= ST_DONE;
                                end
                            end else begin
                                idx_n <= idx_n + 1'b1;
                                state <= ST_PEEL_INT_SCAN;
                            end
                        end
                    end else begin
                        if (node_defect[v]) begin
                            p  = peel_parent[v];
                            pe = peel_pedge[v];
                            edge_corr[pe]  <= 1'b1;
                            node_defect[v] <= 1'b0;
                            node_defect[p] <= ~node_defect[p];
                            if (edge_in_commit[pe]) begin
                                pred_obs <= pred_obs ^ edge_obs[pe];
                            end
                        end
                        bfs_head <= bfs_head - 1'b1;
                    end
                end

                ST_PASS2_REWEIGHT: begin : pass2_blk
                    reg [EDGE_W-1:0] p_edge;
                    p_edge = edge_partner[idx_e];
                    if (edge_corr[idx_e] && (p_edge < cfg_num_edges)) begin
                        edge_eff_weight[p_edge] <= (edge_eff_weight[p_edge] > 6'd1) ?
                                                   (edge_eff_weight[p_edge] >> 1) : 6'd1;
                    end
                    if (idx_e + 1 >= cfg_num_edges) begin
                        pass2_active <= 1'b1;
                        pred_obs     <= 1'b0;
                        idx_n        <= 0;
                        state        <= ST_INIT_NODES;
                    end else begin
                        idx_e <= idx_e + 1'b1;
                    end
                end

                ST_DONE: begin
                    busy  <= 1'b0;
                    done  <= 1'b1;
                    state <= ST_IDLE;
                end

                default: state <= ST_IDLE;
            endcase
        end
    end

endmodule
