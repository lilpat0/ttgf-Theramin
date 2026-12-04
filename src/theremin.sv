
module theremin (
    input  logic clk,
    input  logic rst_n,
    input  logic echo_in,
    input  logic vibrato_enable,
    output logic trig_out,
    output logic audio_out
);

    logic [13:0] timer;

    // 128-level distance measurement
    logic [6:0] echo_count;
    logic measuring;

    // Pitch conversion
    logic [14:0] scaled_count;
    logic [7:0] pitch_drop;
    logic [7:0] half_period;

    // Audio and vibrato
    logic [7:0] audio_count;
    logic [7:0] vibrato_offset;
    logic [7:0] active_period;
    logic vibrato_state;

    // ECHO synchronization
    logic echo_meta;
    logic echo_sync;

    // 100 ms trigger interval, 20 us pulse
    assign trig_out = ~(|timer[13:1]);

    // Convert distance measurement into pitch
    always_comb begin
        scaled_count = {8'b0, echo_count} * 15'd172;
        pitch_drop   = scaled_count[14:7];
    end

    // Vibrato: alternating +/- 3 timer counts
    always_comb begin
        if (!vibrato_enable)
            vibrato_offset = 8'd0;
        else if (vibrato_state)
            vibrato_offset = 8'hFD;
        else
            vibrato_offset = 8'd3;

        active_period = half_period + vibrato_offset;
    end

    // Audio generator
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            audio_count <= 8'd0;
            audio_out   <= 1'b0;
        end else begin
            if (audio_count >= active_period) begin
                audio_count <= 8'd0;
                audio_out   <= ~audio_out;
            end else begin
                audio_count <= audio_count + 1'b1;
            end
        end
    end

    // Shared trigger and vibrato timer
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            timer         <= 14'd0;
            vibrato_state <= 1'b0;
        end else begin
            if (timer == 14'd9999) begin
                timer         <= 14'd0;
                vibrato_state <= ~vibrato_state;
            end else begin
                timer <= timer + 1'b1;
            end
        end
    end

    // Ultrasonic distance measurement
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            echo_count <= 7'd0;
            half_period <= 8'd110;
            echo_meta <= 1'b0;
            echo_sync <= 1'b0;
            measuring <= 1'b0;
        end else begin
            echo_meta <= echo_in;
            echo_sync <= echo_meta;

            if (!measuring && echo_sync) begin
                measuring <= 1'b1;
                echo_count <= 7'd0;
            end else if (measuring && echo_sync &&
                         timer[3:0] == 4'hf) begin
                if (!(&echo_count))
                    echo_count <= echo_count + 1'b1;
            end else if (measuring && !echo_sync) begin
                measuring <= 1'b0;
                half_period <= 8'd226 - pitch_drop;
            end
        end
    end

endmodule
