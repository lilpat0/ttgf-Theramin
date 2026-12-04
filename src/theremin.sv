
module theremin (
    input  logic clk,
    input  logic rst_n,
    input  logic echo_in,
    input  logic vibrato_enable,
    output logic trig_out,
    output logic audio_out
);

    logic [13:0] timer;

    // 24 pitch selections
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
    logic measuring;

    // 100 ms trigger interval, 20 us pulse
    assign trig_out = ~(|timer[13:1]);

    // ------------------------------------------------
    // 24 selectable pitches
    // Approximately 220-877 Hz at 100 kHz
    // ------------------------------------------------

    always_comb begin
        case (tone)
            5'd0:  half_period = 8'd226;
            5'd1:  half_period = 8'd213;
            5'd2:  half_period = 8'd200;
            5'd3:  half_period = 8'd188;
            5'd4:  half_period = 8'd177;
            5'd5:  half_period = 8'd167;
            5'd6:  half_period = 8'd157;
            5'd7:  half_period = 8'd148;
            5'd8:  half_period = 8'd139;
            5'd9:  half_period = 8'd131;
            5'd10: half_period = 8'd123;
            5'd11: half_period = 8'd116;
            5'd12: half_period = 8'd109;
            5'd13: half_period = 8'd103;
            5'd14: half_period = 8'd97;
            5'd15: half_period = 8'd91;
            5'd16: half_period = 8'd85;
            5'd17: half_period = 8'd80;
            5'd18: half_period = 8'd76;
            5'd19: half_period = 8'd71;
            5'd20: half_period = 8'd67;
            5'd21: half_period = 8'd63;
            5'd22: half_period = 8'd59;
            5'd23: half_period = 8'd56;
            default: half_period = 8'd56;
        endcase
    end

    // ------------------------------------------------
    // Compact shared-adder vibrato
    // ------------------------------------------------

    always_comb begin
        if (!vibrato_enable)
            vibrato_offset = 8'd0;
        else if (vibrato_state)
            vibrato_offset = 8'hFD;  // -3
        else
            vibrato_offset = 8'd3;   // +3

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
    // 100 ms per half-cycle
    // 200 ms full vibrato cycle = 5 Hz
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
    // 24 selectable pitches
    // Count every 64 clock cycles
    // Approximately 11 cm per pitch interval
    // ------------------------------------------------

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            distance_count <= 5'd0;
            tone           <= 5'd12;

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

            // Begin measurement
            else if (!measuring && echo_sync) begin
                measuring <= 1'b1;
                distance_count <= 5'd0;
            end

            // Count ECHO every 64 clocks
            else if (measuring && echo_sync &&
                     (&timer[5:0])) begin

                // Saturate at pitch 23
                if (distance_count < 5'd23)
                    distance_count <= distance_count + 1'b1;

            end

            // Finish measurement
            else if (measuring && !echo_sync) begin
                measuring <= 1'b0;
                tone <= distance_count;
            end

        end
    end

endmodule
