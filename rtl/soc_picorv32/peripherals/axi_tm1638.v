module axi_tm1638 #(parameter DIV = 8) (   // 12 MHz -> tm_clk 750 kHz
    input             clk, rst_n,
    input      [31:0] awaddr,
    input             awvalid,
    output            awready,
    input      [31:0] wdata,
    input      [3:0]  wstrb,
    input             wvalid,
    output            wready,
    output reg        bvalid,
    input             bready,
    input      [31:0] araddr,
    input             arvalid,
    output            arready,
    output reg [31:0] rdata,
    output reg        rvalid,
    input             rready,
    output reg        tm_cs,
    output reg        tm_clk,
    inout             tm_dio
);
    reg [31:0] digits;
    reg [7:0]  leds, keys;
    integer k;

    // ---------- AXI4-Lite ----------
    wire wr = awvalid && wvalid && !bvalid;
    assign awready = wr;
    assign wready  = wr;
    assign arready = !rvalid;

    always @(posedge clk) begin
        if (!rst_n) begin
            digits <= 0; leds <= 0; bvalid <= 0; rvalid <= 0; rdata <= 0;
        end else begin
            if (bvalid && bready) bvalid <= 0;
            if (wr) begin
                bvalid <= 1;
                if (awaddr[3:2] == 0)
                    for (k = 0; k < 4; k = k + 1)
                        if (wstrb[k]) digits[8*k +: 8] <= wdata[8*k +: 8];
                if (awaddr[3:2] == 1 && wstrb[0]) leds <= wdata[7:0];
            end
            if (rvalid && rready) rvalid <= 0;
            if (arvalid && arready) begin
                rvalid <= 1;
                case (araddr[3:2])
                    2'd0:    rdata <= digits;
                    2'd1:    rdata <= leds;
                    2'd2:    rdata <= keys;
                    default: rdata <= 0;
                endcase
            end
        end
    end

    // ---------- Serial TM1638 ----------
    function [7:0] seg7(input [3:0] h);
        case (h)
            4'h0: seg7=8'h3F; 4'h1: seg7=8'h06; 4'h2: seg7=8'h5B; 4'h3: seg7=8'h4F;
            4'h4: seg7=8'h66; 4'h5: seg7=8'h6D; 4'h6: seg7=8'h7D; 4'h7: seg7=8'h07;
            4'h8: seg7=8'h7F; 4'h9: seg7=8'h6F; 4'hA: seg7=8'h77; 4'hB: seg7=8'h7C;
            4'hC: seg7=8'h39; 4'hD: seg7=8'h5E; 4'hE: seg7=8'h79; 4'hF: seg7=8'h71;
        endcase
    endfunction

    // urutan byte: 0=0x40 | 1=0xC0, 2..17=data | 18=0x8F | 19=0x42, 20..23=baca
    reg [4:0] idx;
    reg [2:0] state, bitn;
    reg [7:0] sh, rx, div;
    reg       dio_out;
    reg [1:0] sync;

    wire       last = (idx == 0) || (idx == 17) || (idx == 18) || (idx == 23);
    wire       rd   = (idx >= 20);
    wire [4:0] pos  = idx - 5'd2;
    wire [2:0] n    = pos[3:1];
    wire [7:0] tx   = (idx == 0)  ? 8'h40 :
                      (idx == 1)  ? 8'hC0 :
                      (idx == 18) ? 8'h8F :
                      (idx == 19) ? 8'h42 :
                      pos[0]      ? {7'b0, leds[n]} : seg7(digits[{~n, 2'b00} +: 4]);

    assign tm_dio = rd ? 1'bz : dio_out;

    always @(posedge clk) begin
        sync <= {sync[0], tm_dio};
        if (!rst_n) begin
            tm_cs <= 1; tm_clk <= 1; dio_out <= 1;
            idx <= 0; state <= 0; bitn <= 0; div <= 0; keys <= 0;
        end else if (div != DIV-1) begin
            div <= div + 1;
        end else begin
            div <= 0;
            case (state)
                0: begin tm_cs <= 0; sh <= tx; state <= 1; end
                1: begin tm_clk <= 0; dio_out <= sh[0]; state <= 2; end
                2: begin
                    tm_clk <= 1;
                    rx <= {sync[1], rx[7:1]};
                    sh <= sh >> 1;
                    bitn <= bitn + 1;
                    state <= (bitn == 7) ? 3'd3 : 3'd1;
                end
                3: begin
                    if (rd) begin keys[idx-20] <= rx[0]; keys[idx-16] <= rx[4]; end
                    if (last) begin tm_cs <= 1; state <= 4; end
                    else      begin idx <= idx + 1; state <= 0; end
                end
                default: begin idx <= (idx == 23) ? 5'd0 : idx + 5'd1; state <= 0; end
            endcase
        end
    end
endmodule