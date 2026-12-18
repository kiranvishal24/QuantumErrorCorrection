`timescale 1ns / 1ps
`include "../rtl/qec_uf_defs.vh"

// Self-checking Vivado xsim testbench for Phase 7: Correlated Second Pass
// Pure Verilog-2001.
module tb_uf_correlated;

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

    reg         defect_wr_en;
    reg  [11:0] defect_wr_addr;
    reg         defect_wr_data;
    wire        corr_rd_data;
    wire        irq_done;

    uf_top dut (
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
        .corr_rd_addr  (14'd0),
        .corr_rd_data  (corr_rd_data),
        .irq_done      (irq_done)
    );

    task axi_write;
        input [11:0] addr;
        input [31:0] data;
        begin
            @(posedge clk);
            awaddr <= addr; awvalid <= 1'b1;
            wdata  <= data; wstrb   <= 4'hF; wvalid <= 1'b1;
            bready <= 1'b1;
            wait (awready && wready);
            @(posedge clk);
            awvalid <= 1'b0; wvalid <= 1'b0;
            wait (bvalid);
            @(posedge clk);
            bready  <= 1'b0;
        end
    endtask

    task axi_read;
        input  [11:0] addr;
        output [31:0] data_out;
        begin
            @(posedge clk);
            araddr <= addr; arvalid <= 1'b1; rready <= 1'b1;
            wait (arready);
            @(posedge clk);
            arvalid <= 1'b0;
            wait (rvalid);
            data_out = rdata;
            @(posedge clk);
            rready <= 1'b0;
        end
    endtask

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

    task run_shot;
        input [3:0] defects;
        output      obs_out;
        output [31:0] cyc_out;
        integer i, timeout;
        reg [31:0] st, res;
        begin
            for (i = 0; i < 4; i = i + 1) begin
                @(posedge clk);
                defect_wr_en   <= 1'b1;
                defect_wr_addr <= i[11:0];
                defect_wr_data <= defects[i];
            end
            @(posedge clk);
            defect_wr_en <= 1'b0;

            axi_write(`REG_CTRL, 32'd1);
            timeout = 0;
            st = 0;
            while (!st[1] && timeout < 10000) begin
                axi_read(`REG_STATUS, st);
                timeout = timeout + 1;
            end
            axi_read(`REG_LAST_RESULT, res);
            axi_read(`REG_CNT_DECODE_CYCLES, cyc_out);
            obs_out = res[0];
        end
    endtask

    reg obs_w, obs_c, obs_p;
    reg [31:0] cyc_w, cyc_c, cyc_p;
    integer fails;

    initial begin
        fails = 0;
        rst_n = 1'b0;
        awaddr = 0; awvalid = 0; wdata = 0; wstrb = 0; wvalid = 0; bready = 0;
        araddr = 0; arvalid = 0; rready = 0;
        defect_wr_en = 0; defect_wr_addr = 0; defect_wr_data = 0;
        repeat (5) @(posedge clk);
        rst_n = 1'b1;

        // 4-node graph:
        // e0=(0,1) w=2 obs=0 partner=e2
        // e1=(2,3) w=4 obs=1 partner=none (0x3FFF)
        // e2=(2,3) w=6 obs=0 partner=none (0x3FFF)
        axi_write(`REG_NUM_NODES, 32'd4);
        axi_write(`REG_NUM_EDGES, 32'd3);

        load_table_entry(2'd1, 18'd0, {1'b1, 1'b0, 6'd2, 12'd1, 12'd0}, 32'd2);      // partner=e2
        load_table_entry(2'd1, 18'd1, {1'b1, 1'b1, 6'd4, 12'd3, 12'd2}, 32'h3FFF);  // no partner
        load_table_entry(2'd1, 18'd2, {1'b1, 1'b0, 6'd5, 12'd3, 12'd2}, 32'h3FFF);  // no partner (5>>1=2 in pass 2)

        // Nodes + Adj: 0->{e0}, 1->{e0}, 2->{e1,e2}, 3->{e1,e2}
        load_table_entry(2'd0, 18'd0, {11'd0, 1'b1, 5'd1, 15'd0}, 32'd0);
        load_table_entry(2'd2, 18'd0, 32'd0, 32'd0);
        load_table_entry(2'd0, 18'd1, {11'd0, 1'b1, 5'd1, 15'd1}, 32'd0);
        load_table_entry(2'd2, 18'd1, 32'd0, 32'd0);
        load_table_entry(2'd0, 18'd2, {11'd0, 1'b1, 5'd2, 15'd2}, 32'd0);
        load_table_entry(2'd2, 18'd2, 32'd1, 32'd0);
        load_table_entry(2'd2, 18'd3, 32'd2, 32'd0);
        load_table_entry(2'd0, 18'd3, {11'd0, 1'b1, 5'd2, 15'd4}, 32'd0);
        load_table_entry(2'd2, 18'd4, 32'd1, 32'd0);
        load_table_entry(2'd2, 18'd5, 32'd2, 32'd0);

        // Runtime mode 0 (Plain)
        axi_write(`REG_MODE, `QEC_MODE_PLAIN);
        run_shot(4'b1111, obs_p, cyc_p);
        if (obs_p !== 1'b1) begin
            $display("FAIL Plain: expected obs=1, got %b", obs_p);
            fails = fails + 1;
        end

        // Runtime mode 1 (Weighted): e1 (w=4, obs=1) beats e2 (w=6, obs=0)
        axi_write(`REG_MODE, `QEC_MODE_WEIGHTED);
        run_shot(4'b1111, obs_w, cyc_w);
        if (obs_w !== 1'b1) begin
            $display("FAIL Weighted: expected obs=1, got %b", obs_w);
            fails = fails + 1;
        end

        // Runtime mode 2 (Correlated): Pass 1 picks e0 -> halves e2 (6->3) -> Pass 2 picks e2 (obs=0)
        axi_write(`REG_MODE, `QEC_MODE_CORRELATED);
        run_shot(4'b1111, obs_c, cyc_c);
        if (obs_c !== 1'b0 || cyc_c <= cyc_w) begin
            $display("FAIL Correlated: expected obs=0 and cyc_c(%0d) > cyc_w(%0d), got obs=%b",
                     cyc_c, cyc_w, obs_c);
            fails = fails + 1;
        end

        $display("==================================================");
        $display("Phase 7 Correlated Summary: plain=%b(%0d cyc) weighted=%b(%0d cyc) corr=%b(%0d cyc) failures=%0d",
                 obs_p, cyc_p, obs_w, cyc_w, obs_c, cyc_c, fails);
        $display("==================================================");
        if (fails != 0) begin
            $display("FATAL: Phase 7 testbench failed!");
            $stop;
        end
        $finish;
    end

endmodule
