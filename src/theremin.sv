
module theremin (
    input  logic clk,
    input  logic rst_n,
    input  logic echo_in,
    input  logic vibrato_enable,
    output logic trig_out,
    output logic audio_out
);

    logic [13:0] timer;

    // 32-pitch distance measurement
    logic [4:0] distance_count;
    logic [4:0] tone;

    // Audio generation
    logic [7:0] audio_count;
    logic [7:0] half_period;
    logic [7:0] vibrato_offset;
    logic [7:0] active_period;

    // Vibrato
    logic vibrato_state;

    // ECHO synchronization
    logic echo_meta;
    logic echo_sync;
    logic echo_prev;
    logic measuring;

    // 100 ms trigger interval, 20 us pulse
    assign trig_out = (timer < 14'd2);

    // ------------------------------------------------
    // 32 selectable pitches
    // Approximately 220-877 Hz at 100 kHz
    // ------------------------------------------------

    always_comb begin
        case (tone)
            5'd0:  half_period = 8'd226;
            5'd1:  half_period = 8'd216;
            5'd2:  half_period = 8'd207;
            5'd3:  half_period = 8'd198;
            5'd4:  half_period = 8'd189;
            5'd5:  half_period = 8'd181;
            5'd6:  half_period = 8'd173;
            5'd7:  half_period = 8'd165;
            5'd8:  half_period = 8'd158;
            5'd9:  half_period = 8'd151;
            5'd10: half_period = 8'd144;
            5'd11: half_period = 8'd138;
            5'd12: half_period = 8'd132;
            5'd13: half_period = 8'd126;
            5'd14: half_period = 8'd121;
            5'd15: half_period = 8'd115;
            5'd16: half_period = 8'd110;
            5'd17: half_period = 8'd105;
            5'd18: half_period = 8'd101;
            5'd19: half_period = 8'd96;
            5'd20: half_period = 8'd92;
            5'd21: half_period = 8'd88;
            5'd22: half_period = 8'd84;
            5'd23: half_period = 8'd80;
            5'd24: half_period = 8'd77;
            5'd25: half_period = 8'd73;
            5'd26: half_period = 8'd70;
            5'd27: half_period = 8'd67;
            5'd28: half_period = 8'd64;
            5'd29: half_period = 8'd61;
            5'd30: half_period = 8'd59;
            default: half_period = 8'd56;
        endcase
    end

    // ------------------------------------------------
    // Shared-adder vibrato
    //
    // 0      = vibrato disabled
    // +3     = one direction
    // -3     = opposite direction (8'hFD)
    //
    // Divider adjustment uses one adder.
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
    // Audio frequency generator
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
    // Trigger timer and vibrato timing
    //
    // Timer period = 10,000 clocks = 100 ms
    // Vibrato toggles every 100 ms.
    // Full vibrato cycle = 200 ms = 5 Hz.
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
    // Distance measurement and pitch selection
    //
    // Uses the existing timer as a timebase.
    // Counts once every 64 clock cycles.
    // 5-bit counter provides 32 pitch selections.
    // ------------------------------------------------

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            distance_count <= 5'd0;
            tone           <= 5'd16;

            echo_meta <= 1'b0;
            echo_sync <= 1'b0;
            echo_prev <= 1'b0;

            measuring <= 1'b0;
        end
        else begin

            // Synchronize ECHO
            echo_meta <= echo_in;
            echo_sync <= echo_meta;
            echo_prev <= echo_sync;

            // Measurement timeout at timer rollover
            if (timer == 14'd9999) begin
                measuring <= 1'b0;
            end

            // Detect ECHO rising edge
            else if (echo_sync && !echo_prev && !measuring) begin
                measuring     <= 1'b1;
                distance_count <= 5'd0;
            end

            // Count ECHO every 64 clocks
            else if (measuring && echo_sync &&
                     timer[5:0] == 6'b111111) begin

                // Saturate at pitch 31
                if (distance_count != 5'd31)
                    distance_count <= distance_count + 1'b1;

            end

            // Detect ECHO falling edge and save pitch
            else if (measuring && !echo_sync && echo_prev) begin
                measuring <= 1'b0;
                tone <= distance_count;
            end

        end
    end

endmodule
