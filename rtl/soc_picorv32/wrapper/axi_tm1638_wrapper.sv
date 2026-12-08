module axi_tm1638_wrapper (
    input              clk,
    input              rst_n,
    if_axi4_lite.slave s0,
    output             tm_cs,
    output             tm_clk,
    inout              tm_dio
);
    assign s0.bresp = 2'b00;
    assign s0.rresp = 2'b00;

    axi_tm1638 u_tm (
        .clk(clk), 
        .rst_n(rst_n),
        .awaddr(s0.awaddr), 
        .awvalid(s0.awvalid), 
        .awready(s0.awready),
        .wdata(s0.wdata), 
        .wstrb(s0.wstrb), 
        .wvalid(s0.wvalid), 
        .wready(s0.wready),
        .bvalid(s0.bvalid), 
        .bready(s0.bready),
        .araddr(s0.araddr), 
        .arvalid(s0.arvalid), 
        .arready(s0.arready),
        .rdata(s0.rdata), 
        .rvalid(s0.rvalid), 
        .rready(s0.rready),
        .tm_cs(tm_cs), 
        .tm_clk(tm_clk), 
        .tm_dio(tm_dio)
    );
endmodule