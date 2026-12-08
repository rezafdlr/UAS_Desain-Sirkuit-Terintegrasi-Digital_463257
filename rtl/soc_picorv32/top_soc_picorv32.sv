module top_soc_picorv32(
    input           clock,
    input           reset,
    inout [15:0]    gpio,
    output tm_cs,
    output tm_clk,
    inout tm_dio,
    output led_g,
    output led_r
);
    wire clk = clock;
    //wire rst_n = ~reset;
    reg [7:0] por = 0;
    always @(posedge clk)
        if (!por[7]) por <= por + 1;
    wire rst_n = por[7];    
    if_axi4_lite bus_picorv32(.clk(clk), .rst_n(rst_n));
    if_axi4_lite bus_rom(.clk(clk), .rst_n(rst_n));
    if_axi4_lite bus_ram(.clk(clk), .rst_n(rst_n));
    if_axi4_lite bus_gpio(.clk(clk), .rst_n(rst_n));
    if_axi4_lite bus_tm1638(.clk(clk), .rst_n(rst_n));
    
    reg [23:0] hb = 0;
    always @(posedge clk) hb <= hb + 1;
    wire cpu_trap;
    assign led_g = cpu_trap ? 1'b1 : ~hb[23];    // hijau berkedip = bitstream & clock hidup
    assign led_r = ~cpu_trap;   // merah menyala = CPU trap (kalau terbalik, buang ~)

    picorv32_axi_wrapper u_picorv32_axi_wrapper (
        .clk(clk),
        .rstn(rst_n),
        .trap(cpu_trap),        
        .m0(bus_picorv32.master)
    );        
    axi4_lite_interconnect_m1s4_wrapper u_interconnect(
        .iCLK(clk),
        .iRST(rst_n),
        .s0(bus_picorv32.slave),
        .m0(bus_rom.master),
        .m1(bus_ram.master),
        .m2(bus_gpio.master),
        .m3(bus_tm1638.master)
    );
    axi4_lite_rom_wrapper u_axi4_lite_rom_wrapper(
        .clk(clk),
        .rst_n(rst_n),
        .s0(bus_rom.slave)
    );
    axi4_lite_ram_wrapper u_axi4_lite_ram_wrapper(
        .clk(clk),
        .rst_n(rst_n),
        .s0(bus_ram.slave)
    );
    
    axi4_lite_gpio_wrapper u_axi4_lite_gpio_wrapper(
        .clk(clk),
        .rstn(rst_n),
        .s0(bus_gpio.slave),
        .gpio(gpio),
        .gpio_dir()
    );

    axi_tm1638_wrapper u_tm1638 (
        .clk(clk), 
        .rst_n(rst_n), 
        .s0(bus_tm1638.slave),
        .tm_cs(tm_cs), 
        .tm_clk(tm_clk), 
        .tm_dio(tm_dio)
    );
endmodule

