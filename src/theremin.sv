module theremin (
    input  logic clk,
    input  logic rst_n,
    input  logic echo_in,
    output logic trig_out,
    output logic audio_out
);

    logic [13:0] timer;
    logic [6:0] echo_count;
    logic [2:0] tone;

    logic echo_meta, echo_sync, echo_prev;
    logic measuring;
    logic sound;

    // 100 ms trigger interval, 20 us trigger pulse
    assign trig_out = (timer < 14'd2);

    // Six selectable PWM frequencies
    always_comb begin
        case (tone)
            3'd0: sound = timer[3];
            3'd1: sound = timer[4];
            3'd2: sound = timer[5];
            3'd3: sound = timer[6];
            3'd4: sound = timer[7];
            default: sound = timer[8];
        endcase
    end

    // Audio plays during the second half of each cycle
    assign audio_out = (timer >= 14'd5000) && sound;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            timer      <= '0;
            echo_count <= '0;
            tone       <= 3'd2;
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

            // ECHO synchronizer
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

            // Select pitch on ECHO falling edge
            else if (measuring && !echo_sync && echo_prev) begin
                measuring <= 1'b0;

                if (echo_count < 7'd4)
                    tone <= 3'd0;
                else if (echo_count < 7'd8)
                    tone <= 3'd1;
                else if (echo_count < 7'd12)
                    tone <= 3'd2;
                else if (echo_count < 7'd16)
                    tone <= 3'd3;
                else if (echo_count < 7'd24)
                    tone <= 3'd4;
                else
                    tone <= 3'd5;
            end

            // End measurement at timer rollover
            if (timer == 14'd9999)
                measuring <= 1'b0;

        end
    end

endmodule
