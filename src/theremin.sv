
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
    logic [5:0] tone;

    logic [7:0] audio_count;
    logic [7:0] half_period;
    logic [7:0] modulated_period;
    logic [7:0] active_period;

    logic [6:0] vibrato_count;
    logic [7:0] vibrato_phase;

    logic echo_meta, echo_sync, echo_prev;
    logic measuring;

    // 100 ms trigger interval, 20 us pulse
    assign trig_out = (timer < 14'd2);

    // 64 selectable pitches
    always_comb begin
        case (tone)
            6'd0:  half_period = 8'd226;
            6'd1:  half_period = 8'd221;
            6'd2:  half_period = 8'd216;
            6'd3:  half_period = 8'd212;
            6'd4:  half_period = 8'd207;
            6'd5:  half_period = 8'd203;
            6'd6:  half_period = 8'd198;
            6'd7:  half_period = 8'd194;
            6'd8:  half_period = 8'd190;
            6'd9:  half_period = 8'd185;
            6'd10: half_period = 8'd181;
            6'd11: half_period = 8'd177;
            6'd12: half_period = 8'd174;
            6'd13: half_period = 8'd170;
            6'd14: half_period = 8'd166;
            6'd15: half_period = 8'd162;
            6'd16: half_period = 8'd159;
            6'd17: half_period = 8'd155;
            6'd18: half_period = 8'd152;
            6'd19: half_period = 8'd149;
            6'd20: half_period = 8'd145;
            6'd21: half_period = 8'd142;
            6'd22: half_period = 8'd139;
            6'd23: half_period = 8'd136;
            6'd24: half_period = 8'd133;
            6'd25: half_period = 8'd130;
            6'd26: half_period = 8'd127;
            6'd27: half_period = 8'd124;
            6'd28: half_period = 8'd122;
            6'd29: half_period = 8'd119;
            6'd30: half_period = 8'd116;
            6'd31: half_period = 8'd114;
            6'd32: half_period = 8'd111;
            6'd33: half_period = 8'd109;
            6'd34: half_period = 8'd107;
            6'd35: half_period = 8'd104;
            6'd36: half_period = 8'd102;
            6'd37: half_period = 8'd100;
            6'd38: half_period = 8'd97;
            6'd39: half_period = 8'd95;
            6'd40: half_period = 8'd93;
            6'd41: half_period = 8'd91;
            6'd42: half_period = 8'd89;
            6'd43: half_period = 8'd87;
            6'd44: half_period = 8'd85;
            6'd45: half_period = 8'd83;
            6'd46: half_period = 8'd82;
            6'd47: half_period = 8'd80;
            6'd48: half_period = 8'd78;
            6'd49: half_period = 8'd76;
            6'd50: half_period = 8'd75;
            6'd51: half_period = 8'd73;
            6'd52: half_period = 8'd71;
            6'd53: half_period = 8'd70;
            6'd54: half_period = 8'd68;
            6'd55: half_period = 8'd67;
            6'd56: half_period = 8'd65;
            6'd57: half_period = 8'd64;
            6'd58: half_period = 8'd62;
            6'd59: half_period = 8'd61;
            6'd60: half_period = 8'd60;
            6'd61: half_period = 8'd58;
            6'd62: half_period = 8'd57;
            default: half_period = 8'd56;
        endcase
    end

    // Vibrato modulation: alternate divider +/- 3 counts
    always_comb begin
        if (vibrato_phase < 8'd128)
            modulated_period = half_period - 8'd3;
        else
            modulated_period = half_period + 8'd3;
    end

    // Select normal pitch or vibrato-modulated pitch
    always_comb begin
        if (vibrato_enable)
            active_period = modulated_period;
        else
            active_period = half_period;
    end

    // Approximately 5 Hz vibrato
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            vibrato_count <= '0;
            vibrato_phase <= '0;
        end else begin
            if (vibrato_count == 7'd77) begin
                vibrato_count <= '0;
                vibrato_phase <= vibrato_phase + 1'b1;
            end else begin
                vibrato_count <= vibrato_count + 1'b1;
            end
        end
    end

    // Audio frequency generator
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            audio_count <= '0;
            audio_out   <= 1'b0;
        end else begin
            if (audio_count >= active_period) begin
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
            tone       <= 6'd32;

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

            // Count ECHO every 16 clock cycles
            else if (measuring && echo_sync &&
                     timer[3:0] == 4'hf) begin
                if (echo_count != 7'd127)
                    echo_count <= echo_count + 1'b1;
            end

            // Select one of 64 pitches
            else if (measuring && !echo_sync && echo_prev) begin
                measuring <= 1'b0;
                tone <= echo_count[6:1];
            end

            // Measurement timeout
            if (timer == 14'd9999)
                measuring <= 1'b0;

        end
    end

endmodule
