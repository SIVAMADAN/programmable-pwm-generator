`timescale 1ns/1ps

// Parameterized PWM generator.
// duty_count represents the number of HIGH counter states per PWM period.
// For COUNTER_WIDTH=8, valid values are 0..256:
//   0   = 0% duty
//   64  = 25% duty
//   128 = 50% duty
//   192 = 75% duty
//   256 = 100% duty
module pwm_generator #(
    parameter integer COUNTER_WIDTH = 8
) (
    input  wire                     clk,
    input  wire                     reset,       // synchronous, active high
    input  wire [COUNTER_WIDTH:0]   duty_count,  // 0 through 2**COUNTER_WIDTH
    output wire                     pwm_out
);

    reg [COUNTER_WIDTH-1:0] counter;

    // Synchronous reset and modulo-2**COUNTER_WIDTH counter.
    always @(posedge clk) begin
        if (reset)
            counter <= {COUNTER_WIDTH{1'b0}};
        else
            counter <= counter + {{(COUNTER_WIDTH-1){1'b0}}, 1'b1};
    end

    // A (COUNTER_WIDTH+1)-bit duty_count can represent the full-period
    // value 2**COUNTER_WIDTH, which produces a constant HIGH output.
    assign pwm_out = (duty_count == {(COUNTER_WIDTH+1){1'b0}}) ? 1'b0 :
                     (duty_count >= ( {1'b0, {COUNTER_WIDTH{1'b1}}} + 1'b1)) ? 1'b1 :
                     (counter < duty_count[COUNTER_WIDTH-1:0]);

endmodule
