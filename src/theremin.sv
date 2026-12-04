
module theremin (
    input  logic clk,
    input  logic rst_n,
    input  logic echo_in,
    input  logic vibrato_enable,
    output logic trig_out,
    output logic audio_out
);

    logic [13:0] timer;
    logic vibrato_state;

    logic [6:0] echo_count;
    logic measuring;
    logic echo_meta;
    logic echo_sync;

    logic [5:0] half_period;
    logic [5:0] active_period;
    logic [5:0] audio_count;

    // 20 us trigger pulse every 100 ms
    assign trig_out = ~(|timer[13:1]);

    // Vibrato: alternate +/- 3 counts
    always_comb begin
        if (!vibrato_enable)
            active_period = half_period;
        else if (vibrato_state)
            active_period = half_period - 6'd3;
        else
            active_period = half_period + 6'd3;
    end

    // Audio square-wave generator
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            audio_count <= 6'd0;
            audio_out   <= 1'b0;
        end else if (audio_count >= active_period) begin
            audio_count <= 6'd0;
            audio_out   <= ~audio_out;
        end else begin
            audio_count <= audio_count + 1'b1;
        end
    end

    // 100 ms timer; vibrato changes direction every 100 ms
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            timer         <= 14'd0;
            vibrato_state <= 1'b0;
        end else if (timer == 14'd9999) begin
            timer         <= 14'd0;
            vibrato_state <= ~vibrato_state;
        end else begin
            timer <= timer + 1'b1;
        end
    end

    // Synchronize ECHO and measure its pulse width
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            echo_meta   <= 1'b0;
            echo_sync   <= 1'b0;
            echo_count  <= 7'd0;
            measuring   <= 1'b0;
            half_period <= 6'd53;
        end else begin
            echo_meta <= echo_in;
            echo_sync <= echo_meta;

            if (!measuring && echo_sync) begin
                measuring  <= 1'b1;
                echo_count <= 7'd0;
            end else if (measuring && echo_sync &&
                         timer[3:0] == 4'hf) begin
                if (!(&echo_count))
                    echo_count <= echo_count + 1'b1;
            end else if (measuring && !echo_sync) begin
                measuring   <= 1'b0;
                half_period <= 6'd53 - {1'b0, echo_count[6:2]};
            end
        end
    end

endmodule
