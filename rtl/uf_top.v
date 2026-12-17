`timescale 1ns / 1ps
`include "qec_uf_defs.vh"

// Pure Verilog Top-Level integrating AXI4-Lite Control + Weighted Union-Find Core (Phase 4)
module uf_top #(
    parameter integer MAX_NODES = 512,
    parameter integer MAX_EDGES = 2048,
    parameter integer MAX_ADJ   = 4096,
    parameter integer NODE_W    = 12,
    parameter integer EDGE_W    = 14,
    parameter integer ADJ_W     = 15,
    parameter integer WEIGHT_W  = 6
) (
    input  wire        s_axi_aclk,
    input  wire        s_axi_aresetn,

    // AXI4-Lite Control & Graph Loading
    input  wire [11:0] s_axi_awaddr,
    input  wire        s_axi_awvalid,
    output wire        s_axi_awready,
    input  wire [31:0] s_axi_wdata,
    input  wire [3:0]  s_axi_wstrb,
    input  wire        s_axi_wvalid,
    output wire        s_axi_wready,
    output wire [1:0]  s_axi_bresp,
    output wire        s_axi_bvalid,
    input  wire        s_axi_bready,
    input  wire [11:0] s_axi_araddr,
    input  wire        s_axi_arvalid,
    output wire        s_axi_arready,
    output wire [31:0] s_axi_rdata,
    output wire [1:0]  s_axi_rresp,
    output wire        s_axi_rvalid,
    input  wire        s_axi_rready,

    // Defect Input Write Port (driven by DMA/Window Controller in Phase 5/6)
    input  wire              defect_wr_en,
    input  wire [NODE_W-1:0] defect_wr_addr,
    input  wire              defect_wr_data,

    // Correction Readout Port (for verification & Phase 5/6)
    input  wire [EDGE_W-1:0] corr_rd_addr,
    output wire              corr_rd_data,

    // Status / IRQ
    output wire              irq_done
);

    wire              core_start;
    wire              core_soft_rst;
    wire [7:0]        cfg_distance;
    wire [NODE_W-1:0] cfg_num_nodes;
    wire [EDGE_W-1:0] cfg_num_edges;
    wire [7:0]        cfg_win_commit;
    wire [7:0]        cfg_win_buffer;
    wire [31:0]       cfg_round_period;
    wire [1:0]        cfg_mode;
    wire [7:0]        cfg_weight_shift;

    wire              tbl_we;
    wire [1:0]        tbl_sel;
    wire [ADJ_W-1:0]  tbl_addr;
    wire [63:0]       tbl_wdata;
    wire              axi_defect_we;
    wire [NODE_W-1:0] axi_defect_addr;
    wire              axi_defect_data;

    wire              core_busy;
    wire              core_done;
    wire              core_pred_obs;
    wire [31:0]       cnt_decode_cycles;
    wire [15:0]       cnt_grow_iters;

    assign irq_done = core_done;

    uf_axi_ctrl #(
        .NODE_W(NODE_W),
        .EDGE_W(EDGE_W),
        .ADJ_W (ADJ_W)
    ) u_ctrl (
        .s_axi_aclk       (s_axi_aclk),
        .s_axi_aresetn    (s_axi_aresetn),
        .s_axi_awaddr     (s_axi_awaddr),
        .s_axi_awvalid    (s_axi_awvalid),
        .s_axi_awready    (s_axi_awready),
        .s_axi_wdata      (s_axi_wdata),
        .s_axi_wstrb      (s_axi_wstrb),
        .s_axi_wvalid     (s_axi_wvalid),
        .s_axi_wready     (s_axi_wready),
        .s_axi_bresp      (s_axi_bresp),
        .s_axi_bvalid     (s_axi_bvalid),
        .s_axi_bready     (s_axi_bready),
        .s_axi_araddr     (s_axi_araddr),
        .s_axi_arvalid    (s_axi_arvalid),
        .s_axi_arready    (s_axi_arready),
        .s_axi_rdata      (s_axi_rdata),
        .s_axi_rresp      (s_axi_rresp),
        .s_axi_rvalid     (s_axi_rvalid),
        .s_axi_rready     (s_axi_rready),
        .core_start       (core_start),
        .core_soft_rst    (core_soft_rst),
        .cfg_distance     (cfg_distance),
        .cfg_num_nodes    (cfg_num_nodes),
        .cfg_num_edges    (cfg_num_edges),
        .cfg_win_commit   (cfg_win_commit),
        .cfg_win_buffer   (cfg_win_buffer),
        .cfg_round_period (cfg_round_period),
        .cfg_mode         (cfg_mode),
        .cfg_weight_shift (cfg_weight_shift),
        .tbl_we           (tbl_we),
        .tbl_sel          (tbl_sel),
        .tbl_addr         (tbl_addr),
        .tbl_wdata        (tbl_wdata),
        .axi_defect_we    (axi_defect_we),
        .axi_defect_addr  (axi_defect_addr),
        .axi_defect_data  (axi_defect_data),
        .core_busy        (core_busy),
        .core_done        (core_done),
        .core_pred_obs    (core_pred_obs),
        .cnt_decode_cycles(cnt_decode_cycles),
        .cnt_grow_iters   (cnt_grow_iters)
    );

    uf_core #(
        .MAX_NODES(MAX_NODES),
        .MAX_EDGES(MAX_EDGES),
        .MAX_ADJ  (MAX_ADJ),
        .NODE_W   (NODE_W),
        .EDGE_W   (EDGE_W),
        .ADJ_W    (ADJ_W),
        .WEIGHT_W (WEIGHT_W)
    ) u_core (
        .clk           (s_axi_aclk),
        .rst_n         (s_axi_aresetn & ~core_soft_rst),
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
        .start         (core_start),
        .busy          (core_busy),
        .done          (core_done),
        .pred_obs      (core_pred_obs),
        .decode_cycles (cnt_decode_cycles),
        .grow_iters    (cnt_grow_iters),
        .corr_rd_addr  (corr_rd_addr),
        .corr_rd_data  (corr_rd_data)
    );

endmodule
