module theremin (
    input  logic clk,
    input  logic rst_n,
    input  logic echo_in,
    output logic trig_out,
    output logic audio_out
);

    logic [13:0] timer;
    logic [6:0] echo_count;
    logic [3:0] tone;

    logic [7:0] audio_count;
    logic [7:0] half_period;

    logic echo_meta, echo_sync, echo_prev;
    logic measuring;

    // 100 ms trigger interval, 20 us pulse
    assign trig_out = (timer < 14'd2);

    // Sixteen selectable frequencies
    always_comb begin
        case (tone)
            4'd0:  half_period = 8'd226;
            4'd1:  half_period = 8'd206;
            4'd2:  half_period = 8'd188;
            4'd3:  half_period = 8'd172;
            4'd4:  half_period = 8'd157;
            4'd5:  half_period = 8'd143;
            4'd6:  half_period = 8'd130;
            4'd7:  half_period = 8'd119;
            4'd8:  half_period = 8'd108;
            4'd9:  half_period = 8'd99;
            4'd10: half_period = 8'd90;
            4'd11: half_period = 8'd82;
            4'd12: half_period = 8'd75;
            4'd13: half_period = 8'd68;
            4'd14: half_period = 8'd62;
            default: half_period = 8'd56;
        endcase
    end

    // Audio frequency generator
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            audio_count <= '0;
            audio_out   <= 1'b0;
        end else begin
            if (audio_count >= half_period) begin
                audio_count <= '0;
                audio_out <= ~audio_out;
            end else begin
                audio_count <= audio_count + 1'b1;
            end
        end
    end

    // Distance measurement and pitch selection
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            timer      <= '0;
            echo_count <= '0;
            tone       <= 4'd8;

            echo_meta  <= 1'b0;
            echo_sync  <= 1'b0;
            echo_prev  <= 1'b0;
            measuring  <= 1'b0;
        end else begin

            // Trigger timer
            if (timer == 14'd9999)
                timer <= '0;
            else
                timer <= timer + 1'b1;

            // Synchronize ECHO
            echo_meta <= echo_in;
            echo_sync <= echo_meta;
            echo_prev <= echo_sync;

            // Start measurement
            if (echo_sync && !echo_prev && !measuring) begin
                measuring  <= 1'b1;
                echo_count <= '0;
            end

            // Count every 16 clock cycles
            else if (measuring && echo_sync &&
                     timer[3:0] == 4'hf) begin
                if (echo_count != 7'd127)
                    echo_count <= echo_count + 1'b1;
            end

            // Select one of sixteen pitches
            else if (measuring && !echo_sync && echo_prev) begin
                measuring <= 1'b0;
                tone <= echo_count[6:3];
            end

            // Measurement timeout
            if (timer == 14'd9999)
                measuring <= 1'b0;

        end
    end

endmodule
