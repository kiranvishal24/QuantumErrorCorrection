`timescale 1ns / 1ps
`include "../rtl/qec_uf_defs.vh"

// Self-checking Vivado xsim testbench for Phase 5: uf_pl_top (AXI4-Lite + AXI4-Stream MM2S/S2MM)
// Pure Verilog-2001.
module tb_uf_pl_top;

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

    reg  [31:0] s_axis_tdata;
    reg         s_axis_tvalid;
    wire        s_axis_tready;
    reg         s_axis_tlast;

    wire [31:0] m_axis_tdata;
    wire        m_axis_tvalid;
    reg         m_axis_tready;
    wire        m_axis_tlast;
    wire        irq_done;

    uf_pl_top dut (
        .s_axi_aclk   (clk),
        .s_axi_aresetn(rst_n),
        .s_axi_awaddr (awaddr),
        .s_axi_awvalid(awvalid),
        .s_axi_awready(awready),
        .s_axi_wdata  (wdata),
        .s_axi_wstrb  (wstrb),
        .s_axi_wvalid (wvalid),
        .s_axi_wready (wready),
        .s_axi_bresp  (bresp),
        .s_axi_bvalid (bvalid),
        .s_axi_bready (bready),
        .s_axi_araddr (araddr),
        .s_axi_arvalid(arvalid),
        .s_axi_arready(arready),
        .s_axi_rdata  (rdata),
        .s_axi_rresp  (rresp),
        .s_axi_rvalid (rvalid),
        .s_axi_rready (rready),
        .s_axis_tdata (s_axis_tdata),
        .s_axis_tvalid(s_axis_tvalid),
        .s_axis_tready(s_axis_tready),
        .s_axis_tlast (s_axis_tlast),
        .m_axis_tdata (m_axis_tdata),
        .m_axis_tvalid(m_axis_tvalid),
        .m_axis_tready(m_axis_tready),
        .m_axis_tlast (m_axis_tlast),
        .irq_done     (irq_done)
    );

    reg [31:0]  d3_nodes [0:47];
    reg [31:0]  d3_edges [0:173];
    reg [15:0]  d3_adj   [0:299];
    reg [255:0] d3_syn   [0:99];

    integer total_tests;
    integer total_fails;

    task axi_write;
        input [11:0] addr;
        input [31:0] data;
        begin
            @(posedge clk);
            awaddr  <= addr; awvalid <= 1'b1;
            wdata   <= data; wstrb   <= 4'hF; wvalid <= 1'b1;
            bready  <= 1'b1;
            wait (awready && wready);
            @(posedge clk);
            awvalid <= 1'b0; wvalid <= 1'b0;
            wait (bvalid);
            @(posedge clk);
            bready  <= 1'b0;
        end
    endtask

    task load_table_entry;
        input [1:0]  sel;
        input [17:0] idx;
        input [31:0] d0;
        begin
            axi_write(`REG_GRAPH_LOAD_ADDR, {12'd0, idx, sel});
            axi_write(`REG_GRAPH_LOAD_DATA0, d0);
            axi_write(`REG_GRAPH_LOAD_DATA1, 32'd0);
        end
    endtask

    task send_axis_word;
        input [31:0] word;
        input        last;
        begin
            @(posedge clk);
            s_axis_tdata  <= word;
            s_axis_tvalid <= 1'b1;
            s_axis_tlast  <= last;
            wait (s_axis_tready);
            @(posedge clk);
            s_axis_tvalid <= 1'b0;
            s_axis_tlast  <= 1'b0;
        end
    endtask

    task recv_axis_word;
        output [31:0] word;
        output        last;
        begin
            @(posedge clk);
            while (!m_axis_tvalid) @(posedge clk);
            word = m_axis_tdata;
            last = m_axis_tlast;
        end
    endtask

    integer i, s;
    reg [31:0] res_w0, res_w1, res_w2, res_w3;
    reg        res_last0, res_last1, res_last2, res_last3;

    initial begin
        $readmemh("/home/magiclab/kiran/qec/QuantumErrorCorrection/tb/vectors/d3_r6_nodes.hex", d3_nodes);
        $readmemh("/home/magiclab/kiran/qec/QuantumErrorCorrection/tb/vectors/d3_r6_edges.hex", d3_edges);
        $readmemh("/home/magiclab/kiran/qec/QuantumErrorCorrection/tb/vectors/d3_r6_adj.hex",   d3_adj);
        $readmemh("/home/magiclab/kiran/qec/QuantumErrorCorrection/tb/vectors/d3_r6_syndromes.hex", d3_syn);

        total_tests   = 0;
        total_fails   = 0;
        rst_n         = 1'b0;
        awaddr        = 0; awvalid = 0; wdata = 0; wstrb = 0; wvalid = 0; bready = 0;
        araddr        = 0; arvalid = 0; rready = 0;
        s_axis_tdata  = 0; s_axis_tvalid = 0; s_axis_tlast = 0;
        m_axis_tready = 1'b1;

        repeat (5) @(posedge clk);
        rst_n = 1'b1;

        axi_write(`REG_MODE, `QEC_MODE_WEIGHTED);
        axi_write(`REG_DISTANCE, 32'd3);
        axi_write(`REG_NUM_NODES, 32'd48);
        axi_write(`REG_NUM_EDGES, 32'd174);

        for (i = 0; i < 48; i = i + 1)  load_table_entry(2'd0, i[17:0], d3_nodes[i]);
        for (i = 0; i < 174; i = i + 1) load_table_entry(2'd1, i[17:0], d3_edges[i]);
        for (i = 0; i < 300; i = i + 1) load_table_entry(2'd2, i[17:0], {16'd0, d3_adj[i]});

        $display("=== Phase 5 AXI-Stream Closed-Loop Test (50 d=3 shots) ===");
        for (s = 0; s < 50; s = s + 1) begin
            total_tests = total_tests + 1;
            // Send 3-word syndrome packet: header (payload_words=2) + 2 x 32-bit words (48 bits)
            send_axis_word({7'd2, 1'b1, 8'd0, s[15:0]}, 1'b0);
            send_axis_word(d3_syn[s][31:0], 1'b0);
            send_axis_word(d3_syn[s][63:32], 1'b1);

            // Receive 4-word result packet
            recv_axis_word(res_w0, res_last0);
            recv_axis_word(res_w1, res_last1);
            recv_axis_word(res_w2, res_last2);
            recv_axis_word(res_w3, res_last3);
            if (res_w0[15:0] !== s[15:0] || !res_last3 || res_w2 == 32'd0) begin
                $display("FAIL [shot %0d]: w0=%h w1=%h w2=%0d tlast=%b",
                         s, res_w0, res_w1, res_w2, res_last3);
                total_fails = total_fails + 1;
            end
        end

        $display("==================================================");
        $display("Phase 5 PL Top Summary: %0d tests, %0d failures", total_tests, total_fails);
        $display("==================================================");
        if (total_fails != 0) begin
            $display("FATAL: Phase 5 testbench failed!");
            $stop;
        end
        $finish;
    end

endmodule
