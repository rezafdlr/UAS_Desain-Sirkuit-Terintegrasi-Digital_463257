`timescale 1ns / 1ps

module top_soc_picorv32_tb;
    reg         clock;
    reg         reset;
    wire [15:0] gpio;
    wire        tm_cs;
    wire        tm_clk;
    wire        tm_dio;
    wire        led_g;
    wire        led_r;

    pullup(tm_dio);

    top_soc_picorv32 dut (
        .clock  (clock),
        .reset  (reset),
        .gpio   (gpio),
        .tm_cs  (tm_cs),
        .tm_clk (tm_clk),
        .tm_dio (tm_dio),
        .led_g  (led_g),
        .led_r  (led_r)
    );

    initial begin
        clock = 1'b0;
        forever #42 clock = ~clock;
    end

    initial begin
        $dumpfile("top_soc_picorv32_tb.vcd");
        $dumpvars(0, top_soc_picorv32_tb);
        $monitor("[%0t ns] tm_cs=%b tm_clk=%b tm_dio=%b | led_g=%b led_r=%b",
                 $time, tm_cs, tm_clk, tm_dio, led_g, led_r);

        reset = 1'b1;
        repeat (10) @(posedge clock);
        reset = 1'b0;

        repeat (4500) @(posedge clock);
        $display("Simulasi selesai pada %0t ns", $time);
        $finish;
    end
endmodule