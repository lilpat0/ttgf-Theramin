
module theremin (
    input  logic clk,
    input  logic rst_n,
    input  logic echo_in,
    input  logic vibrato_enable,
    output logic trig_out,
    output logic audio_out
);

    logic [13:0] timer;
    logic [6:0] echo_count;
    logic [4:0] tone;

    logic [7:0] pitch_base;
    logic [3:0] pitch_step;
    logic [4:0] pitch_offset;

    logic signed [5:0] pitch_adjust;
    logic signed [8:0] adjusted_period;
    logic [7:0] active_period;

    logic [7:0] audio_count;

    logic vibrato_state;

    logic echo_meta, echo_sync, echo_prev;
    logic measuring;

    // 100 ms trigger interval, 20 us pulse
    assign trig_out = (timer < 14'd2);

    // ------------------------------------------------
    // Compact 8-segment pitch generator
    //
    // 32 selectable pitches
    // Approximately 220-862 Hz
    // ------------------------------------------------

    always_comb begin
        case (tone[4:2])
            3'd0: pitch_base = 8'd226;
            3'd1: pitch_base = 8'd189;
            3'd2: pitch_base = 8'd158;
            3'd3: pitch_base = 8'd132;
            3'd4: pitch_base = 8'd110;
            3'd5: pitch_base = 8'd92;
            3'd6: pitch_base = 8'd77;
            default: pitch_base = 8'd63;
        endcase

        // Steps: 9, 8, 7, 6, 5, 4, 3, 2
        pitch_step = 4'd9 - {1'b0, tone[4:2]};
    end

    // Select one of four pitches within each segment
    always_comb begin
        case (tone[1:0])
            2'd0: pitch_offset = 5'd0;
            2'd1: pitch_offset = {1'b0, pitch_step};
            2'd2: pitch_offset = {pitch_step, 1'b0};
            default:
                pitch_offset = {1'b0, pitch_step}
                             + {pitch_step, 1'b0};
        endcase
    end

    // ------------------------------------------------
    // Vibrato
    //
    // Reuses the existing 100 ms timer.
    // Full cycle = 200 ms = 5 Hz.
    // ------------------------------------------------

    always_comb begin
        if (!vibrato_enable)
            pitch_adjust = $signed({1'b0, pitch_offset});
        else if (vibrato_state)
            pitch_adjust = $signed({1'b0, pitch_offset})
                         + 6'sd3;
        else
            pitch_adjust = $signed({1'b0, pitch_offset})
                         - 6'sd3;

        adjusted_period =
            $signed({1'b0, pitch_base}) - pitch_adjust;

        active_period = adjusted_period[7:0];
    end

    // ------------------------------------------------
    // Audio generator
    // ------------------------------------------------

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            audio_count <= '0;
            audio_out   <= 1'b0;
        end
        else begin
            if (audio_count >= active_period) begin
                audio_count <= '0;
                audio_out   <= ~audio_out;
            end
            else begin
                audio_count <= audio_count + 1'b1;
            end
        end
    end

    // ------------------------------------------------
    // Distance measurement and trigger timing
    // ------------------------------------------------

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            timer         <= '0;
            echo_count    <= '0;
            tone          <= 5'd16;

            vibrato_state <= 1'b0;

            echo_meta     <= 1'b0;
            echo_sync     <= 1'b0;
            echo_prev     <= 1'b0;
            measuring     <= 1'b0;
        end
        else begin

            // 100 ms timer
            if (timer == 14'd9999) begin
                timer         <= '0;
                vibrato_state <= ~vibrato_state;
                measuring     <= 1'b0;
            end
            else begin
                timer <= timer + 1'b1;
            end

            // Synchronize ECHO
            echo_meta <= echo_in;
            echo_sync <= echo_meta;
            echo_prev <= echo_sync;

            // Start measurement
            if (echo_sync && !echo_prev && !measuring) begin
                measuring  <= 1'b1;
                echo_count <= '0;
            end

            // Count ECHO every 16 clock cycles
            else if (measuring && echo_sync &&
                     timer[3:0] == 4'hf) begin

                if (echo_count != 7'd127)
                    echo_count <= echo_count + 1'b1;

            end

            // Select one of 32 pitches
            else if (measuring && !echo_sync && echo_prev) begin
                measuring <= 1'b0;
                tone <= echo_count[6:2];
            end

        end
    end

endmodule
