`timescale 1ns / 1ps
`include "../rtl/qec_uf_defs.vh"

// Self-checking Vivado xsim testbench for Phase 4:
// - Weighted growth vs plain mode (directed test)
// - AXI4-Lite runtime graph loading (d=3 circuit-level DEM -> 100 Stim shots)
// - Runtime graph reload without resynthesis/reset (d=5 circuit-level DEM -> 100 Stim shots)
// Pure Verilog-2001.
module tb_uf_core_weighted;

    localparam integer MAX_NODES = 512;
    localparam integer MAX_EDGES = 2048;
    localparam integer MAX_ADJ   = 4096;
    localparam integer NODE_W    = 12;
    localparam integer EDGE_W    = 14;
    localparam integer ADJ_W     = 15;
    localparam integer WEIGHT_W  = 6;
    localparam [NODE_W-1:0] BOUNDARY_ID = {NODE_W{1'b1}};

    reg clk;
    initial clk = 1'b0;
    always #5 clk = ~clk;

    reg         rst_n;
    reg  [11:0] awaddr;
    reg         awvalid;
    wire        awready;
    reg  [31:0] wdata;
    reg  [3:0]  wstrb;
    reg         wvalid;
    wire        wready;
    wire [1:0]  bresp;
    wire        bvalid;
    reg         bready;
    reg  [11:0] araddr;
    reg         arvalid;
    wire        arready;
    wire [31:0] rdata;
    wire [1:0]  rresp;
    wire        rvalid;
    reg         rready;

    reg               defect_wr_en;
    reg  [NODE_W-1:0] defect_wr_addr;
    reg               defect_wr_data;
    reg  [EDGE_W-1:0] corr_rd_addr;
    wire              corr_rd_data;
    wire              irq_done;

    uf_top #(
        .MAX_NODES(MAX_NODES),
        .MAX_EDGES(MAX_EDGES),
        .MAX_ADJ  (MAX_ADJ),
        .NODE_W   (NODE_W),
        .EDGE_W   (EDGE_W),
        .ADJ_W    (ADJ_W),
        .WEIGHT_W (WEIGHT_W)
    ) dut (
        .s_axi_aclk    (clk),
        .s_axi_aresetn (rst_n),
        .s_axi_awaddr  (awaddr),
        .s_axi_awvalid (awvalid),
        .s_axi_awready (awready),
        .s_axi_wdata   (wdata),
        .s_axi_wstrb   (wstrb),
        .s_axi_wvalid  (wvalid),
        .s_axi_wready  (wready),
        .s_axi_bresp   (bresp),
        .s_axi_bvalid  (bvalid),
        .s_axi_bready  (bready),
        .s_axi_araddr  (araddr),
        .s_axi_arvalid (arvalid),
        .s_axi_arready (arready),
        .s_axi_rdata   (rdata),
        .s_axi_rresp   (rresp),
        .s_axi_rvalid  (rvalid),
        .s_axi_rready  (rready),
        .defect_wr_en  (defect_wr_en),
        .defect_wr_addr(defect_wr_addr),
        .defect_wr_data(defect_wr_data),
        .corr_rd_addr  (corr_rd_addr),
        .corr_rd_data  (corr_rd_data),
        .irq_done      (irq_done)
    );

    // Hex vector memories
    reg [31:0]  d3_nodes [0:47];
    reg [31:0]  d3_edges [0:173];
    reg [15:0]  d3_adj   [0:299];
    reg [255:0] d3_syn   [0:99];

    reg [31:0]  d5_nodes [0:239];
    reg [31:0]  d5_edges [0:1061];
    reg [15:0]  d5_adj   [0:1991];
    reg [255:0] d5_syn   [0:99];

    // Shadow edge table for invariant checking
    reg [NODE_W-1:0] sh_edge_a  [0:MAX_EDGES-1];
    reg [NODE_W-1:0] sh_edge_b  [0:MAX_EDGES-1];
    reg              sh_edge_obs[0:MAX_EDGES-1];

    integer total_tests;
    integer total_fails;

    // AXI4-Lite write task
    task axi_write;
        input [11:0] addr;
        input [31:0] data;
        begin
            @(posedge clk);
            awaddr  <= addr;
            awvalid <= 1'b1;
            wdata   <= data;
            wstrb   <= 4'hF;
            wvalid  <= 1'b1;
            bready  <= 1'b1;
            wait (awready && wready);
            @(posedge clk);
            awvalid <= 1'b0;
            wvalid  <= 1'b0;
            wait (bvalid);
            @(posedge clk);
            bready  <= 1'b0;
        end
    endtask

    // AXI4-Lite read task
    task axi_read;
        input  [11:0] addr;
        output [31:0] data_out;
        begin
            @(posedge clk);
            araddr  <= addr;
            arvalid <= 1'b1;
            rready  <= 1'b1;
            wait (arready);
            @(posedge clk);
            arvalid <= 1'b0;
            wait (rvalid);
            data_out = rdata;
            @(posedge clk);
            rready  <= 1'b0;
        end
    endtask

    // Load a single table entry via AXI4-Lite
    task load_table_entry;
        input [1:0]  sel;
        input [17:0] idx;
        input [31:0] d0;
        input [31:0] d1;
        begin
            axi_write(`REG_GRAPH_LOAD_ADDR, {12'd0, idx, sel});
            axi_write(`REG_GRAPH_LOAD_DATA0, d0);
            axi_write(`REG_GRAPH_LOAD_DATA1, d1);
        end
    endtask

    task run_and_check_shot;
        input integer         n_nodes;
        input integer         n_edges;
        input [MAX_NODES-1:0] defects;
        input integer         test_id;
        output                out_pred_obs;
        integer i, eid, timeout;
        reg [31:0]          st, res;
        reg [MAX_NODES-1:0] syn_check;
        reg                 obs_check;
        begin
            total_tests = total_tests + 1;
            for (i = 0; i < n_nodes; i = i + 1) begin
                @(posedge clk);
                defect_wr_en   <= 1'b1;
                defect_wr_addr <= i[NODE_W-1:0];
                defect_wr_data <= defects[i];
            end
            @(posedge clk);
            defect_wr_en <= 1'b0;

            axi_write(`REG_CTRL, 32'h0000_0001); // start

            timeout = 0;
            st = 32'd0;
            while (!st[1] && timeout < 20000) begin
                axi_read(`REG_STATUS, st);
                timeout = timeout + 1;
            end
            if (!st[1]) begin
                $display("FAIL [test_id=%0d]: AXI STATUS.done timeout!", test_id);
                total_fails = total_fails + 1;
                out_pred_obs = 1'b0;
                disable run_and_check_shot;
            end

            axi_read(`REG_LAST_RESULT, res);
            out_pred_obs = res[0];

            syn_check = {MAX_NODES{1'b0}};
            obs_check = 1'b0;
            for (eid = 0; eid < n_edges; eid = eid + 1) begin
                corr_rd_addr <= eid[EDGE_W-1:0];
                @(posedge clk); #1;
                if (corr_rd_data) begin
                    syn_check[sh_edge_a[eid]] = syn_check[sh_edge_a[eid]] ^ 1'b1;
                    if (sh_edge_b[eid] != BOUNDARY_ID) begin
                        syn_check[sh_edge_b[eid]] = syn_check[sh_edge_b[eid]] ^ 1'b1;
                    end
                    obs_check = obs_check ^ sh_edge_obs[eid];
                end
            end

            for (i = 0; i < n_nodes; i = i + 1) begin
                if (syn_check[i] !== defects[i]) begin
                    $display("FAIL [test_id=%0d]: syndrome mismatch at node %0d (got %b, exp %b)",
                             test_id, i, syn_check[i], defects[i]);
                    total_fails = total_fails + 1;
                end
            end
            if (obs_check !== out_pred_obs) begin
                $display("FAIL [test_id=%0d]: pred_obs mismatch (got %b, exp %b)",
                         test_id, out_pred_obs, obs_check);
                total_fails = total_fails + 1;
            end
        end
    endtask

    integer i, s;
    reg obs_out;
    reg [31:0] w_word;

    initial begin
        $readmemh("/home/magiclab/kiran/qec/QuantumErrorCorrection/tb/vectors/d3_r6_nodes.hex", d3_nodes);
        $readmemh("/home/magiclab/kiran/qec/QuantumErrorCorrection/tb/vectors/d3_r6_edges.hex", d3_edges);
        $readmemh("/home/magiclab/kiran/qec/QuantumErrorCorrection/tb/vectors/d3_r6_adj.hex",   d3_adj);
        $readmemh("/home/magiclab/kiran/qec/QuantumErrorCorrection/tb/vectors/d3_r6_syndromes.hex", d3_syn);

        $readmemh("/home/magiclab/kiran/qec/QuantumErrorCorrection/tb/vectors/d5_r10_nodes.hex", d5_nodes);
        $readmemh("/home/magiclab/kiran/qec/QuantumErrorCorrection/tb/vectors/d5_r10_edges.hex", d5_edges);
        $readmemh("/home/magiclab/kiran/qec/QuantumErrorCorrection/tb/vectors/d5_r10_adj.hex",   d5_adj);
        $readmemh("/home/magiclab/kiran/qec/QuantumErrorCorrection/tb/vectors/d5_r10_syndromes.hex", d5_syn);

        total_tests    = 0;
        total_fails    = 0;
        rst_n          = 1'b0;
        awaddr         = 0; awvalid = 0; wdata = 0; wstrb = 0; wvalid = 0; bready = 0;
        araddr         = 0; arvalid = 0; rready = 0;
        defect_wr_en   = 0; defect_wr_addr = 0; defect_wr_data = 0;
        corr_rd_addr   = 0;

        repeat (5) @(posedge clk);
        rst_n = 1'b1;

        // -------------------------------------------------------------------
        // 1. Directed weighted vs plain test (3-node triangle)
        //    e0=(0,2) w=10 obs=1; e1=(0,1) w=2 obs=0; e2=(1,2) w=2 obs=0
        //    Defects at {0, 2}: weighted picks e1+e2 (obs=0), plain picks e0 (obs=1)
        // -------------------------------------------------------------------
        $display("=== Phase 4 Test 1: Directed Weighted vs Plain ===");
        axi_write(`REG_NUM_NODES, 32'd3);
        axi_write(`REG_NUM_EDGES, 32'd3);

        // Edges
        sh_edge_a[0]=0; sh_edge_b[0]=2; sh_edge_obs[0]=1;
        load_table_entry(2'd1, 18'd0, {1'b1, 1'b1, 6'd10, 12'd2, 12'd0}, 32'd0);
        sh_edge_a[1]=0; sh_edge_b[1]=1; sh_edge_obs[1]=0;
        load_table_entry(2'd1, 18'd1, {1'b1, 1'b0, 6'd2,  12'd1, 12'd0}, 32'd0);
        sh_edge_a[2]=1; sh_edge_b[2]=2; sh_edge_obs[2]=0;
        load_table_entry(2'd1, 18'd2, {1'b1, 1'b0, 6'd2,  12'd2, 12'd1}, 32'd0);

        // Nodes + Adj: node0->{e0,e1}, node1->{e1,e2}, node2->{e0,e2}
        load_table_entry(2'd0, 18'd0, {11'd0, 1'b1, 5'd2, 15'd0}, 32'd0);
        load_table_entry(2'd2, 18'd0, 32'd0, 32'd0);
        load_table_entry(2'd2, 18'd1, 32'd1, 32'd0);

        load_table_entry(2'd0, 18'd1, {11'd0, 1'b1, 5'd2, 15'd2}, 32'd0);
        load_table_entry(2'd2, 18'd2, 32'd1, 32'd0);
        load_table_entry(2'd2, 18'd3, 32'd2, 32'd0);

        load_table_entry(2'd0, 18'd2, {11'd0, 1'b1, 5'd2, 15'd4}, 32'd0);
        load_table_entry(2'd2, 18'd4, 32'd0, 32'd0);
        load_table_entry(2'd2, 18'd5, 32'd2, 32'd0);

        axi_write(`REG_MODE, `QEC_MODE_WEIGHTED);
        run_and_check_shot(3, 3, 512'b101, 1, obs_out);
        if (obs_out !== 1'b0) begin
            $display("FAIL: Weighted mode should pick e1+e2 (obs=0), got obs=%b", obs_out);
            total_fails = total_fails + 1;
        end

        axi_write(`REG_MODE, `QEC_MODE_PLAIN);
        run_and_check_shot(3, 3, 512'b101, 2, obs_out);
        if (obs_out !== 1'b1) begin
            $display("FAIL: Plain mode should pick e0 (obs=1), got obs=%b", obs_out);
            total_fails = total_fails + 1;
        end

        // -------------------------------------------------------------------
        // 2. Load d=3 circuit-level DEM (48 nodes, 174 edges, 300 adj) via AXI4-Lite
        // -------------------------------------------------------------------
        $display("=== Phase 4 Test 2: d=3 Circuit-Level Stim DEM (100 shots) ===");
        axi_write(`REG_MODE, `QEC_MODE_WEIGHTED);
        axi_write(`REG_DISTANCE, 32'd3);
        axi_write(`REG_NUM_NODES, 32'd48);
        axi_write(`REG_NUM_EDGES, 32'd174);

        for (i = 0; i < 48; i = i + 1) begin
            load_table_entry(2'd0, i[17:0], d3_nodes[i], 32'd0);
        end
        for (i = 0; i < 174; i = i + 1) begin
            w_word = d3_edges[i];
            sh_edge_a[i]   = w_word[11:0];
            sh_edge_b[i]   = w_word[23:12];
            sh_edge_obs[i] = w_word[30];
            load_table_entry(2'd1, i[17:0], w_word, 32'd0);
        end
        for (i = 0; i < 300; i = i + 1) begin
            load_table_entry(2'd2, i[17:0], {16'd0, d3_adj[i]}, 32'd0);
        end

        for (s = 0; s < 100; s = s + 1) begin
            run_and_check_shot(48, 174, {256'd0, d3_syn[s]}, 100 + s, obs_out);
        end

        // -------------------------------------------------------------------
        // 3. Reload d=5 circuit-level DEM (240 nodes, 1062 edges, 1992 adj)
        //    WITHOUT reset or resynthesis
        // -------------------------------------------------------------------
        $display("=== Phase 4 Test 3: Runtime Reload d=5 Circuit-Level Stim DEM (100 shots) ===");
        axi_write(`REG_DISTANCE, 32'd5);
        axi_write(`REG_NUM_NODES, 32'd240);
        axi_write(`REG_NUM_EDGES, 32'd1062);

        for (i = 0; i < 240; i = i + 1) begin
            load_table_entry(2'd0, i[17:0], d5_nodes[i], 32'd0);
        end
        for (i = 0; i < 1062; i = i + 1) begin
            w_word = d5_edges[i];
            sh_edge_a[i]   = w_word[11:0];
            sh_edge_b[i]   = w_word[23:12];
            sh_edge_obs[i] = w_word[30];
            load_table_entry(2'd1, i[17:0], w_word, 32'd0);
        end
        for (i = 0; i < 1992; i = i + 1) begin
            load_table_entry(2'd2, i[17:0], {16'd0, d5_adj[i]}, 32'd0);
        end

        for (s = 0; s < 100; s = s + 1) begin
            run_and_check_shot(240, 1062, {256'd0, d5_syn[s]}, 1000 + s, obs_out);
        end

        $display("==================================================");
        $display("Phase 4 Weighted UF Summary: %0d tests, %0d failures", total_tests, total_fails);
        $display("==================================================");
        if (total_fails != 0) begin
            $display("FATAL: Phase 4 testbench failed!");
            $stop;
        end
        $finish;
    end

endmodule
