
module theremin (
    input  logic clk,
    input  logic rst_n,
    input  logic echo_in,
    input  logic vibrato_enable,
    output logic trig_out,
    output logic audio_out
);

    logic [13:0] timer;

    // 20 selectable pitches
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

    // ---------------------------------------------
    // 20 selectable pitches
    // Approximately 220-877 Hz at 100 kHz
    // ---------------------------------------------

    always_comb begin
        case (tone)
            5'd0:  half_period = 8'd226;
            5'd1:  half_period = 8'd210;
            5'd2:  half_period = 8'd195;
            5'd3:  half_period = 8'd182;
            5'd4:  half_period = 8'd169;
            5'd5:  half_period = 8'd157;
            5'd6:  half_period = 8'd146;
            5'd7:  half_period = 8'd135;
            5'd8:  half_period = 8'd126;
            5'd9:  half_period = 8'd117;
            5'd10: half_period = 8'd109;
            5'd11: half_period = 8'd101;
            5'd12: half_period = 8'd94;
            5'd13: half_period = 8'd87;
            5'd14: half_period = 8'd81;
            5'd15: half_period = 8'd75;
            5'd16: half_period = 8'd70;
            5'd17: half_period = 8'd65;
            5'd18: half_period = 8'd60;
            default: half_period = 8'd56;
        endcase
    end

    // ---------------------------------------------
    // Vibrato: shared-adder implementation
    // ---------------------------------------------

    always_comb begin
        if (!vibrato_enable)
            vibrato_offset = 8'd0;
        else if (vibrato_state)
            vibrato_offset = 8'hFD;  // -3
        else
            vibrato_offset = 8'd3;   // +3

        active_period = half_period + vibrato_offset;
    end

    // ---------------------------------------------
    // Audio generator
    // ---------------------------------------------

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

    // ---------------------------------------------
    // Shared trigger and vibrato timer
    // 100 ms per half-cycle = 5 Hz vibrato
    // ---------------------------------------------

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

    // ---------------------------------------------
    // Distance measurement
    // Count once every 64 clock cycles
    // Saturate at 20 pitch selections
    // ---------------------------------------------

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            distance_count <= 5'd0;
            tone           <= 5'd10;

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

                if (distance_count < 5'd19)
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
