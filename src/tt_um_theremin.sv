
module tt_um_theremin (
    input  logic [7:0] ui_in,
    output logic [7:0] uo_out,
    input  logic clk,
    input  logic rst_n
);

    logic trig;
    logic audio;

    theremin #(
        .CLK_HZ(10_000_000)
    ) theremin_core (
        .clk       (clk),
        .rst_n     (rst_n),
        .echo_in   (ui_in[0]),
        .trig_out  (trig),
        .audio_out (audio)
    );

    assign uo_out = {
        6'b000000,
        audio,
        trig
    };

endmodule
