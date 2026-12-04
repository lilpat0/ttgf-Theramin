
module theremin (
    input  logic clk,
    input  logic rst_n,
    input  logic echo_in,
    input  logic vibrato_enable,
    output logic trig_out,
    output logic audio_out
);

    logic [13:0] timer;

    // 16-pitch selection
    logic [3:0] distance_count;
    logic [3:0] tone;

    // Audio generator
    logic [7:0] audio_count;
    logic [7:0] half_period;
    logic [7:0] vibrato_offset;
    logic [7:0] active_period;

    // Vibrato
    logic vibrato_state;

    // ECHO synchronization
    logic echo_meta;
    logic echo_sync;
    logic measuring;

    // 100 ms trigger interval, 20 us pulse
    assign trig_out = ~(|timer[13:1]);

    // ------------------------------------------------
    // 16 selectable pitches
    // Approximately 220-877 Hz at 100 kHz
    // ------------------------------------------------

    always_comb begin
        case (tone)
            4'd0:  half_period = 8'd226;
            4'd1:  half_period = 8'd207;
            4'd2:  half_period = 8'd189;
            4'd3:  half_period = 8'd173;
            4'd4:  half_period = 8'd158;
            4'd5:  half_period = 8'd144;
            4'd6:  half_period = 8'd132;
            4'd7:  half_period = 8'd121;
            4'd8:  half_period = 8'd110;
            4'd9:  half_period = 8'd101;
            4'd10: half_period = 8'd92;
            4'd11: half_period = 8'd84;
            4'd12: half_period = 8'd77;
            4'd13: half_period = 8'd70;
            4'd14: half_period = 8'd64;
            default: half_period = 8'd56;
        endcase
    end

    // ------------------------------------------------
    // Shared-adder vibrato
    //
    // Vibrato OFF: no divider adjustment
    // Vibrato ON: alternate between +3 and -3
    //
    // Full vibrato cycle = 200 ms = 5 Hz
    // ------------------------------------------------

    always_comb begin
        if (!vibrato_enable)
            vibrato_offset = 8'd0;
        else if (vibrato_state)
            vibrato_offset = 8'hFD;
        else
            vibrato_offset = 8'd3;

        active_period = half_period + vibrato_offset;
    end

    // ------------------------------------------------
    // Audio generator
    // ------------------------------------------------

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            audio_count <= 8'd0;
            audio_out   <= 1'b0;
        end
        else begin
            if (audio_count >= active_period) begin
                audio_count <= 8'd0;
                audio_out   <= ~audio_out;
            end
            else begin
                audio_count <= audio_count + 1'b1;
            end
        end
    end

    // ------------------------------------------------
    // Shared trigger and vibrato timer
    // ------------------------------------------------

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            timer         <= 14'd0;
            vibrato_state <= 1'b0;
        end
        else begin
            if (timer == 14'd9999) begin
                timer         <= 14'd0;
                vibrato_state <= ~vibrato_state;
            end
            else begin
                timer <= timer + 1'b1;
            end
        end
    end

    // ------------------------------------------------
    // Distance measurement
    //
    // 4-bit counter = 16 pitch selections
    // Increment once every 128 clock cycles
    // Approximately 22 cm per pitch interval
    // ------------------------------------------------

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            distance_count <= 4'd0;
            tone           <= 4'd8;

            echo_meta <= 1'b0;
            echo_sync <= 1'b0;

            measuring <= 1'b0;
        end
        else begin

            // Synchronize ECHO
            echo_meta <= echo_in;
            echo_sync <= echo_meta;

            // Measurement timeout
            if (timer == 14'd9999) begin
                measuring <= 1'b0;
            end

            // Begin measurement when ECHO becomes active
            else if (!measuring && echo_sync) begin
                measuring      <= 1'b1;
                distance_count <= 4'd0;
            end

            // Count ECHO every 128 clocks
            else if (measuring && echo_sync &&
                     (&timer[6:0])) begin

                // Saturate at pitch 15
                if (!(&distance_count))
                    distance_count <= distance_count + 1'b1;

            end

            // Finish measurement when ECHO goes LOW
            else if (measuring && !echo_sync) begin
                measuring <= 1'b0;
                tone <= distance_count;
            end

        end
    end

endmodule
