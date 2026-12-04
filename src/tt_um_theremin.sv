
module tt_um_theremin (
    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,
    input  wire clk,
    input  wire rst_n
);

    theremin core (
        .clk(clk),
        .rst_n(rst_n),
        .echo_in(ui_in[0]),
        .trig_out(uo_out[0]),
        .audio_out(uo_out[1])
    );

    assign uo_out[7:2] = 6'b0;

endmodule
