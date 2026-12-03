
module theremin #(
    parameter integer CLK_HZ = 10_000_000
) (
    input  logic clk,
    input  logic rst_n,

    input  logic echo_in,
    output logic trig_out,
    output logic audio_out
);

    // -----------------------------------------
    // Ultrasonic trigger
    // -----------------------------------------

    localparam integer TRIG_PERIOD = CLK_HZ / 16;
    localparam integer TRIG_WIDTH  = CLK_HZ / 100_000;

    logic [31:0] trig_count;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            trig_count <= 0;
            trig_out   <= 0;
        end else begin
            if (trig_count >= TRIG_PERIOD - 1)
                trig_count <= 0;
            else
                trig_count <= trig_count + 1;

            trig_out <= (trig_count < TRIG_WIDTH);
        end
    end

    // -----------------------------------------
    // Synchronize echo input
    // -----------------------------------------

    logic echo_meta;
    logic echo_sync;
    logic echo_prev;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            echo_meta <= 0;
            echo_sync <= 0;
            echo_prev <= 0;
        end else begin
            echo_meta <= echo_in;
            echo_sync <= echo_meta;
            echo_prev <= echo_sync;
        end
    end

    // -----------------------------------------
    // Echo pulse measurement
    // -----------------------------------------

    logic echo_active;
    logic [31:0] echo_count;
    logic [31:0] tone_half_period;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            echo_active      <= 0;
            echo_count       <= 0;
            tone_half_period <= 0;
        end else begin

            // Rising edge
            if (!echo_active && echo_sync && !echo_prev) begin
                echo_active <= 1;
                echo_count  <= 0;
            end

            // Counting pulse width
            else if (echo_active && echo_sync) begin
                if (echo_count < 380_000)
                    echo_count <= echo_count + 1;
                else begin
                    echo_active      <= 0;
                    tone_half_period <= 0;
                end
            end

            // Falling edge
            else if (echo_active && !echo_sync && echo_prev) begin
                echo_active      <= 0;
                tone_half_period <= select_pitch(echo_count);
            end
        end
    end

    // -----------------------------------------
    // Distance-to-pitch lookup
    // -----------------------------------------

    function automatic [31:0] select_pitch(
        input logic [31:0] distance_count
    );
        begin
            if      (distance_count <  2900) select_pitch = 9560;
            else if (distance_count <  5800) select_pitch = 10121;
            else if (distance_count <  8700) select_pitch = 11364;
            else if (distance_count < 11600) select_pitch = 12755;
            else if (distance_count < 14500) select_pitch = 14327;
            else if (distance_count < 17400) select_pitch = 15152;
            else if (distance_count < 20300) select_pitch = 17026;
            else if (distance_count < 23200) select_pitch = 19120;
            else if (distance_count < 26100) select_pitch = 22727;
            else if (distance_count < 29000) select_pitch = 25510;
            else                            select_pitch = 0;
        end
    endfunction

    // -----------------------------------------
    // Square-wave audio generator
    // -----------------------------------------

    logic [31:0] audio_count;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            audio_count <= 0;
            audio_out   <= 0;
        end else if (tone_half_period == 0) begin
            audio_count <= 0;
            audio_out   <= 0;
        end else if (audio_count >= tone_half_period - 1) begin
            audio_count <= 0;
            audio_out   <= ~audio_out;
        end else begin
            audio_count <= audio_count + 1;
        end
    end

endmodule
