`timescale 1ns/1ps

module tb_pwm_generator;

    localparam integer COUNTER_WIDTH = 8;
    localparam integer PERIOD        = (1 << COUNTER_WIDTH);

    reg clk;
    reg reset;
    reg [COUNTER_WIDTH:0] duty_count;
    wire pwm_out;

    integer errors;
    integer high_count;
    integer i;

    pwm_generator #(
        .COUNTER_WIDTH(COUNTER_WIDTH)
    ) dut (
        .clk       (clk),
        .reset     (reset),
        .duty_count(duty_count),
        .pwm_out   (pwm_out)
    );

    // 50 MHz clock: 20 ns period.
    initial begin
        clk = 1'b0;
        forever #10 clk = ~clk;
    end

    task check_known_output;
        begin
            if ((pwm_out !== 1'b0) && (pwm_out !== 1'b1)) begin
                $display("FAIL: pwm_out is X/Z at time %0t", $time);
                errors = errors + 1;
            end
        end
    endtask

    // Assert reset across a rising edge, then release on a falling edge.
    // All subsequent samples are taken 1 ns after rising edges.
    task start_period;
        input [COUNTER_WIDTH:0] requested_duty;
        begin
            @(negedge clk);
            reset = 1'b1;
            duty_count = requested_duty;

            @(posedge clk);
            #1;
            check_known_output;
            if (dut.counter !== {COUNTER_WIDTH{1'b0}}) begin
                $display("FAIL: counter did not clear during synchronous reset");
                errors = errors + 1;
            end
            // At counter=0 the combinational PWM output is HIGH for any
            // nonzero duty count, and LOW for duty_count=0.
            if (pwm_out !== ((requested_duty == 0) ? 1'b0 : 1'b1)) begin
                $display("FAIL: unexpected PWM level at reset counter boundary");
                errors = errors + 1;
            end

            @(negedge clk);
            reset = 1'b0;
        end
    endtask

    task check_duty;
        input [COUNTER_WIDTH:0] requested_duty;
        input integer expected_high;
        begin
            start_period(requested_duty);
            high_count = 0;

            // Over 256 post-edge samples, counter visits 1..255,0 once.
            for (i = 0; i < PERIOD; i = i + 1) begin
                @(posedge clk);
                #1;
                check_known_output;

                if (pwm_out === 1'b1)
                    high_count = high_count + 1;

                if (dut.counter !== ((i + 1) % PERIOD)) begin
                    $display("FAIL: counter sequence/rollover error at sample %0d; got %0d expected %0d",
                             i, dut.counter, ((i + 1) % PERIOD));
                    errors = errors + 1;
                end
            end

            if (high_count != expected_high) begin
                $display("FAIL: duty_count=%0d produced %0d HIGH samples; expected %0d",
                         requested_duty, high_count, expected_high);
                errors = errors + 1;
            end else begin
                $display("PASS: duty_count=%0d => %0d/%0d HIGH samples",
                         requested_duty, high_count, PERIOD);
            end
        end
    endtask

    initial begin
        errors = 0;
        reset = 1'b1;
        duty_count = 9'd0;
        high_count = 0;

        repeat (2) begin
            @(posedge clk);
            #1;
            check_known_output;
            if (dut.counter !== 8'd0) begin
                $display("FAIL: initial reset did not clear counter");
                errors = errors + 1;
            end
        end

        check_duty(9'd0,   0);
        check_duty(9'd1,   1);
        check_duty(9'd64,  64);
        check_duty(9'd128, 128);
        check_duty(9'd192, 192);
        check_duty(9'd255, 255);
        check_duty(9'd256, 256);

        // Verify reset while a nonzero duty value is programmed.
        @(negedge clk);
        reset = 1'b1;
        duty_count = 9'd128;
        @(posedge clk);
        #1;
        check_known_output;
        if (dut.counter !== 8'd0 || pwm_out !== 1'b1) begin
            $display("FAIL: reset behavior incorrect (counter=%0d pwm_out=%b)",
                     dut.counter, pwm_out);
            errors = errors + 1;
        end else begin
            $display("PASS: synchronous reset clears counter to zero");
        end

        if (errors == 0) begin
            $display("");
            $display("========================================");
            $display("ALL PWM TESTS PASSED");
            $display("========================================");
        end else begin
            $display("");
            $display("========================================");
            $display("PWM TESTBENCH FAILED: %0d error(s)", errors);
            $display("========================================");
            $fatal(1, "PWM verification failed");
        end

        $finish;
    end

    initial begin
        $dumpfile("pwm_generator.vcd");
        $dumpvars(0, tb_pwm_generator);
    end

    initial begin
        #200000;
        $fatal(1, "TIMEOUT: testbench did not finish");
    end

endmodule
