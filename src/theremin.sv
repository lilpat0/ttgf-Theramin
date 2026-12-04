
module theremin (
    input  wire clk,
    input  wire rst_n,
    input  wire echo_in,
    output wire trig_out,
    output reg  audio_out
);

    // 1 MHz clock
    // Trigger every 100 ms
    reg [16:0] timer;
    reg [15:0] echo_count;
    reg [9:0] audio_count;

    reg echo_a, echo_b, echo_old;
    reg measuring;

    reg [9:0] pitch;

    assign trig_out = (timer < 10);

    // Shared timer
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            timer <= 0;
        else if (timer == 99999)
            timer <= 0;
        else
            timer <= timer + 1'b1;
    end

    // Synchronize sensor input
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            echo_a <= 0;
            echo_b <= 0;
            echo_old <= 0;
        end else begin
            echo_a <= echo_in;
            echo_b <= echo_a;
            echo_old <= echo_b;
        end
    end

    // Measure echo and select pitch
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            echo_count <= 0;
            measuring <= 0;
            pitch <= 0;
        end else begin

            if (timer == 0)
                measuring <= 0;

            if (timer == 40000 && !measuring)
                pitch <= 0;

            if (!measuring && echo_b && !echo_old) begin
                measuring <= 1;
                echo_count <= 0;
            end

            else if (measuring && echo_b) begin
                echo_count <= echo_count + 1'b1;
            end

            else if (measuring && !echo_b && echo_old) begin
                measuring <= 0;

                if (echo_count < 16'd580)
                    pitch <= 10'd956;
                else if (echo_count < 16'd1740)
                    pitch <= 10'd1136;
                else if (echo_count < 16'd2900)
                    pitch <= 10'd1433;
                else
                    pitch <= 10'd1908;
            end
        end
    end

    // Audio oscillator
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            audio_count <= 0;
            audio_out <= 0;
        end else if (pitch == 0) begin
            audio_count <= 0;
            audio_out <= 0;
        end else if (audio_count >= pitch - 1'b1) begin
            audio_count <= 0;
            audio_out <= ~audio_out;
        end else begin
            audio_count <= audio_count + 1'b1;
        end
    end

endmodule
