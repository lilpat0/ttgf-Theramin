
module theremin (
    input  logic clk,
    input  logic rst_n,

    input  logic echo_in,
    output logic trig_out,
    output logic audio_out
);

    // Clock: 1 MHz
    // Trigger interval: 100 ms
    // Trigger pulse: 10 us

    // -----------------------------------------
    // Ultrasonic trigger generator
    // -----------------------------------------

    logic [16:0] trigger_count;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            trigger_count <= 0;
        end else begin
            if (trigger_count == 17'd99999)
                trigger_count <= 0;
            else
                trigger_count <= trigger_count + 1'b1;
        end
    end

    assign trig_out = (trigger_count < 17'd10);

    // -----------------------------------------
    // Synchronize ECHO input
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
    // Echo measurement state
    // -----------------------------------------

    localparam WAIT_RISE = 1'b0;
    localparam MEASURE   = 1'b1;

    logic echo_state;
    logic [15:0] echo_count;
    logic echo_received;

    logic [10:0] tone_half_period;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            echo_state      <= WAIT_RISE;
            echo_count      <= 0;
            echo_received   <= 0;
            tone_half_period <= 0;
        end else begin

            // New measurement cycle
            if (trigger_count == 0)
                echo_received <= 0;

            // No echo received within 40 ms
            if (trigger_count == 17'd40000 &&
                !echo_received) begin
                tone_half_period <= 0;
                echo_state <= WAIT_RISE;
            end

            case (echo_state)

                WAIT_RISE: begin
                    if (echo_sync && !echo_prev) begin
                        echo_state    <= MEASURE;
                        echo_count    <= 0;
                        echo_received <= 1;
                    end
                end

                MEASURE: begin
                    if (echo_sync) begin
                        if (echo_count < 16'd38000)
                            echo_count <= echo_count + 1'b1;
                        else begin
                            echo_state <= WAIT_RISE;
                            tone_half_period <= 0;
                        end
                    end else if (echo_prev) begin
                        echo_state <= WAIT_RISE;
                        tone_half_period <= select_pitch(echo_count);
                    end
                end

                default: begin
                    echo_state <= WAIT_RISE;
                end

            endcase
        end
    end

    // -----------------------------------------
    // Eight-note pitch selection
    // -----------------------------------------

    function automatic [10:0] select_pitch(
        input logic [15:0] distance_count
    );

        begin
            if      (distance_count < 16'd580)
                select_pitch = 11'd956;  // C5

            else if (distance_count < 16'd1160)
                select_pitch = 11'd1012; // B4

            else if (distance_count < 16'd1740)
                select_pitch = 11'd1136; // A4

            else if (distance_count < 16'd2320)
                select_pitch = 11'd1276; // G4

            else if (distance_count < 16'd2900)
                select_pitch = 11'd1433; // F4

            else if (distance_count < 16'd3480)
                select_pitch = 11'd1517; // E4

            else if (distance_count < 16'd4060)
                select_pitch = 11'd1701; // D4

            else
                select_pitch = 11'd1908; // C4
        end

    endfunction

    // -----------------------------------------
    // Digital audio oscillator
    // -----------------------------------------

    logic [10:0] audio_count;

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            audio_count <= 0;
            audio_out   <= 0;
        end else if (tone_half_period == 0) begin
            audio_count <= 0;
            audio_out   <= 0;
        end else if (audio_count >= tone_half_period - 1'b1) begin
            audio_count <= 0;
            audio_out   <= ~audio_out;
        end else begin
            audio_count <= audio_count + 1'b1;
        end
    end

endmodule
