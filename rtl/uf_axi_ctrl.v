`timescale 1ns / 1ps
`include "qec_uf_defs.vh"

// Pure Verilog AXI4-Lite Slave Control & Graph-Loading Interface (Phase 4)
module uf_axi_ctrl #(
    parameter integer NODE_W = 12,
    parameter integer EDGE_W = 14,
    parameter integer ADJ_W  = 15
) (
    input  wire        s_axi_aclk,
    input  wire        s_axi_aresetn,

    // AXI4-Lite Write Address
    input  wire [11:0] s_axi_awaddr,
    input  wire        s_axi_awvalid,
    output reg         s_axi_awready,

    // AXI4-Lite Write Data
    input  wire [31:0] s_axi_wdata,
    input  wire [3:0]  s_axi_wstrb,
    input  wire        s_axi_wvalid,
    output reg         s_axi_wready,

    // AXI4-Lite Write Response
    output reg  [1:0]  s_axi_bresp,
    output reg         s_axi_bvalid,
    input  wire        s_axi_bready,

    // AXI4-Lite Read Address
    input  wire [11:0] s_axi_araddr,
    input  wire        s_axi_arvalid,
    output reg         s_axi_arready,

    // AXI4-Lite Read Data
    output reg  [31:0] s_axi_rdata,
    output reg  [1:0]  s_axi_rresp,
    output reg         s_axi_rvalid,
    input  wire        s_axi_rready,

    // Core Configuration & Control Outputs
    output reg               core_start,
    output reg               core_soft_rst,
    output reg  [7:0]        cfg_distance,
    output reg  [NODE_W-1:0] cfg_num_nodes,
    output reg  [EDGE_W-1:0] cfg_num_edges,
    output reg  [7:0]        cfg_win_commit,
    output reg  [7:0]        cfg_win_buffer,
    output reg  [31:0]       cfg_round_period,
    output reg  [1:0]        cfg_mode,
    output reg  [7:0]        cfg_weight_shift,

    // Graph Table Write Port
    output reg               tbl_we,
    output reg  [1:0]        tbl_sel,
    output reg  [ADJ_W-1:0]  tbl_addr,
    output reg  [63:0]       tbl_wdata,

    // AXI-Lite Defect Write Port (single-shot fallback)
    output reg               axi_defect_we,
    output reg  [NODE_W-1:0] axi_defect_addr,
    output reg               axi_defect_data,

    // Core Status & Performance Counter Inputs
    input  wire              core_busy,
    input  wire              core_done,
    input  wire              core_pred_obs,
    input  wire [31:0]       cnt_decode_cycles,
    input  wire [15:0]       cnt_grow_iters
);

    reg        aw_en;
    reg [11:0] awaddr_lat;
    reg [31:0] graph_load_addr;
    reg [31:0] graph_load_data0;
    reg        sticky_done;
    reg        last_pred_obs;
    reg [31:0] cnt_win_count;

    wire slv_reg_wren = s_axi_wready && s_axi_wvalid && s_axi_awready && s_axi_awvalid;
    wire slv_reg_rden = s_axi_arready && s_axi_arvalid && ~s_axi_rvalid;

    always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn) begin
            s_axi_awready    <= 1'b0;
            s_axi_wready     <= 1'b0;
            s_axi_bvalid     <= 1'b0;
            s_axi_bresp      <= 2'b00;
            s_axi_arready    <= 1'b0;
            s_axi_rvalid     <= 1'b0;
            s_axi_rresp      <= 2'b00;
            s_axi_rdata      <= 32'd0;
            aw_en            <= 1'b1;
            awaddr_lat       <= 12'd0;

            core_start       <= 1'b0;
            core_soft_rst    <= 1'b0;
            cfg_distance     <= 8'd3;
            cfg_num_nodes    <= 0;
            cfg_num_edges    <= 0;
            cfg_win_commit   <= 8'd3;
            cfg_win_buffer   <= 8'd3;
            cfg_round_period <= 32'd250;
            cfg_mode         <= `QEC_MODE_WEIGHTED;
            cfg_weight_shift <= 8'd0;

            graph_load_addr  <= 32'd0;
            graph_load_data0 <= 32'd0;
            tbl_we           <= 1'b0;
            tbl_sel          <= 2'd0;
            tbl_addr         <= 0;
            tbl_wdata        <= 64'd0;
            axi_defect_we    <= 1'b0;
            axi_defect_addr  <= 0;
            axi_defect_data  <= 1'b0;

            sticky_done      <= 1'b0;
            last_pred_obs    <= 1'b0;
            cnt_win_count    <= 32'd0;
        end else begin
            core_start    <= 1'b0;
            core_soft_rst <= 1'b0;
            tbl_we        <= 1'b0;
            axi_defect_we <= 1'b0;

            if (core_done) begin
                sticky_done   <= 1'b1;
                last_pred_obs <= core_pred_obs;
                cnt_win_count <= cnt_win_count + 32'd1;
            end

            // AXI Write Address Handshake
            if (~s_axi_awready && s_axi_awvalid && s_axi_wvalid && aw_en) begin
                s_axi_awready <= 1'b1;
                aw_en         <= 1'b0;
                awaddr_lat    <= s_axi_awaddr;
            end else if (s_axi_bready && s_axi_bvalid) begin
                aw_en         <= 1'b1;
                s_axi_awready <= 1'b0;
            end else begin
                s_axi_awready <= 1'b0;
            end

            // AXI Write Data Handshake
            if (~s_axi_wready && s_axi_wvalid && s_axi_awvalid && aw_en) begin
                s_axi_wready <= 1'b1;
            end else begin
                s_axi_wready <= 1'b0;
            end

            // Register Writes
            if (slv_reg_wren) begin
                case (awaddr_lat)
                    `REG_CTRL: begin
                        if (s_axi_wdata[0]) begin
                            core_start  <= 1'b1;
                            sticky_done <= 1'b0;
                        end
                        if (s_axi_wdata[1]) begin
                            core_soft_rst <= 1'b1;
                            sticky_done   <= 1'b0;
                            cnt_win_count <= 32'd0;
                        end
                    end
                    `REG_DISTANCE:        cfg_distance     <= s_axi_wdata[7:0];
                    `REG_NUM_NODES:       cfg_num_nodes    <= s_axi_wdata[NODE_W-1:0];
                    `REG_NUM_EDGES:       cfg_num_edges    <= s_axi_wdata[EDGE_W-1:0];
                    `REG_WIN_COMMIT:      cfg_win_commit   <= s_axi_wdata[7:0];
                    `REG_WIN_BUFFER:      cfg_win_buffer   <= s_axi_wdata[7:0];
                    `REG_ROUND_PERIOD:    cfg_round_period <= s_axi_wdata;
                    `REG_MODE:            cfg_mode         <= s_axi_wdata[1:0];
                    `REG_WEIGHT_SHIFT:    cfg_weight_shift <= s_axi_wdata[7:0];
                    `REG_GRAPH_LOAD_ADDR: graph_load_addr  <= s_axi_wdata;
                    `REG_GRAPH_LOAD_DATA0:graph_load_data0 <= s_axi_wdata;
                    `REG_GRAPH_LOAD_DATA1: begin
                        if (!core_busy) begin
                            tbl_we    <= 1'b1;
                            tbl_sel   <= graph_load_addr[1:0];
                            tbl_addr  <= graph_load_addr[2 +: ADJ_W];
                            tbl_wdata <= {s_axi_wdata, graph_load_data0};
                        end
                    end
                    `REG_DEFECT_ADDR: axi_defect_addr <= s_axi_wdata[NODE_W-1:0];
                    `REG_DEFECT_DATA: begin
                        if (!core_busy) begin
                            axi_defect_we   <= 1'b1;
                            axi_defect_data <= s_axi_wdata[0];
                        end
                    end
                    default: ;
                endcase
            end

            // AXI Write Response
            if (s_axi_awready && s_axi_awvalid && ~s_axi_bvalid && s_axi_wready && s_axi_wvalid) begin
                s_axi_bvalid <= 1'b1;
                s_axi_bresp  <= 2'b00;
            end else if (s_axi_bvalid && s_axi_bready) begin
                s_axi_bvalid <= 1'b0;
            end

            // AXI Read Address Handshake
            if (~s_axi_arready && s_axi_arvalid) begin
                s_axi_arready <= 1'b1;
            end else begin
                s_axi_arready <= 1'b0;
            end

            // AXI Read Data
            if (slv_reg_rden) begin
                s_axi_rvalid <= 1'b1;
                s_axi_rresp  <= 2'b00;
                case (s_axi_araddr)
                    `REG_STATUS:            s_axi_rdata <= {30'd0, sticky_done, core_busy};
                    `REG_DISTANCE:          s_axi_rdata <= {24'd0, cfg_distance};
                    `REG_NUM_NODES:         s_axi_rdata <= {{(32-NODE_W){1'b0}}, cfg_num_nodes};
                    `REG_NUM_EDGES:         s_axi_rdata <= {{(32-EDGE_W){1'b0}}, cfg_num_edges};
                    `REG_WIN_COMMIT:        s_axi_rdata <= {24'd0, cfg_win_commit};
                    `REG_WIN_BUFFER:        s_axi_rdata <= {24'd0, cfg_win_buffer};
                    `REG_ROUND_PERIOD:      s_axi_rdata <= cfg_round_period;
                    `REG_MODE:              s_axi_rdata <= {30'd0, cfg_mode};
                    `REG_WEIGHT_SHIFT:      s_axi_rdata <= {24'd0, cfg_weight_shift};
                    `REG_CNT_DECODE_CYCLES: s_axi_rdata <= cnt_decode_cycles;
                    `REG_CNT_WIN_COUNT:     s_axi_rdata <= cnt_win_count;
                    `REG_CNT_GROW_ITERS:    s_axi_rdata <= {16'd0, cnt_grow_iters};
                    `REG_LAST_RESULT:       s_axi_rdata <= {31'd0, last_pred_obs};
                    default:                s_axi_rdata <= 32'd0;
                endcase
            end else if (s_axi_rvalid && s_axi_rready) begin
                s_axi_rvalid <= 1'b0;
            end
        end
    end

endmodule
