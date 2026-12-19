# Programmable PWM Generator with Synthesis Analysis

A parameterized, synthesizable Pulse Width Modulation (PWM) generator written in Verilog HDL. The project includes a self-checking testbench, VCD waveform generation, and a Yosys synthesis-analysis script.

Verification status: Successfully simulated using Icarus Verilog 13.0 and synthesized using Yosys 0.66. All self-checking testbench cases passed.

## 1. Design specifications

| Item | Specification |
|---|---:|
| HDL | Verilog-2001 |
| Default clock frequency | 50 MHz |
| Clock period | 20 ns |
| Counter width | 8 bits |
| PWM period | 256 clock cycles |
| PWM frequency | 195.3125 kHz |
| Duty input width | 9 bits |
| Duty input range | 0 to 256 HIGH counts |
| Reset | Synchronous, active-high |
| Default parameter | `COUNTER_WIDTH = 8` |

The RTL is parameterized by `COUNTER_WIDTH`. The supplied verification testbench uses the required 8-bit counter configuration.

## 2. Architecture

The design consists of:
1. **Modulo counter:** increments on each rising clock edge and rolls over naturally after `2**COUNTER_WIDTH` states.
2. **Duty comparator / endpoint handling:** compares the counter with the programmed duty count.
3. **PWM output:** LOW for a duty count of zero, HIGH for a duty count equal to or greater than the period, and otherwise HIGH while `counter < duty_count`.

The output is combinational from the registered counter and duty input. During reset the counter is synchronously cleared to zero; consequently, the output at that boundary is HIGH for nonzero duty and LOW for zero duty. Duty changes therefore affect the output immediately; the testbench changes duty only after resetting to a known period boundary.

## 3. Module interface

| Port | Direction | Width | Description |
|---|---|---:|---|
| `clk` | Input | 1 | Clock input |
| `reset` | Input | 1 | Synchronous active-high reset |
| `duty_count` | Input | `COUNTER_WIDTH+1` | Number of HIGH counter states per PWM period |
| `pwm_out` | Output | 1 | PWM signal |

Parameter: `COUNTER_WIDTH` (default `8`).

## 4. Duty-cycle representation

For an 8-bit counter, one PWM period contains 256 counter states. An 8-bit unsigned value can represent only 0–255, so it cannot encode both exact 0% and exact 100% as HIGH-count endpoints.

This design uses a **9-bit `duty_count`** input:

| `duty_count` | HIGH samples per 256 | Duty cycle |
|---:|---:|---:|
| 0 | 0 | 0% |
| 1 | 1 | 0.390625% |
| 64 | 64 | 25% |
| 128 | 128 | 50% |
| 192 | 192 | 75% |
| 255 | 255 | 99.609375% |
| 256 | 256 | 100% |

Values above 256 are treated as 100% by the RTL's `>= period` endpoint condition.

Duty-cycle equation:

`Duty cycle (%) = (duty_count / 256) × 100`

For the default configuration:

`PWM frequency = Clock frequency / PWM period`

`= 50,000,000 / 256 = 195,312.5 Hz = 195.3125 kHz`

The 50 MHz value is the specified operating clock; it is not measured by the RTL or testbench.

## 5. Project structure

```text
programmable-pwm-generator/
├── rtl/
│   └── pwm_generator.v
├── tb/
│   └── tb_pwm_generator.v
├── synthesis/
│   └── pwm_generator.ys
├── run_sim.bat
├── run_sim.sh
└── README.md
```

The simulation scripts create a `build/` directory for the compiled simulation executable. The testbench writes `pwm_generator.vcd` in the current working directory (the project root when using the provided scripts).

## 6. Simulation with Icarus Verilog

Run these commands from the project root in the MSYS2 UCRT64 terminal:

```bash
iverilog -V
vvp -V
iverilog -g2005 -Wall -s tb_pwm_generator -o pwm_sim rtl/pwm_generator.v tb/tb_pwm_generator.v
vvp pwm_sim
```

Or use the provided script:

```bash
bash run_sim.sh
```

On Windows Command Prompt, run:

```bat
run_sim.bat
```

A successful run should print a PASS line for each duty-cycle case and finish with `ALL PWM TESTS PASSED`. This is an expected message format, not a claim that the project has already been run.

## 7. GTKWave waveform inspection

After simulation:

```bash
gtkwave pwm_generator.vcd
```

Useful signals to inspect:
- `clk`
- `reset`
- `duty_count`
- `dut.counter`
- `pwm_out`

Inspect the 0%, 25%, 50%, 75%, and 100% cases. The testbench resets between duty cases so each begins from counter state zero.

## 8. Yosys synthesis analysis

From the project root:

```bash
yosys -s synthesis/pwm_generator.ys
```

The script reads the RTL, checks hierarchy, lowers procedural logic, optimizes the design, checks for structural problems, and prints generic synthesis statistics.

Expected hardware structure includes an 8-bit counter register, increment/rollover logic, duty comparison logic, and endpoint handling. Actual cell counts depend on the Yosys version and synthesis flow. No area, timing, FPGA utilization, or cell-count result is claimed here; record only values produced by your own run.

## 9. Verification plan

The self-checking testbench checks:
- 0% duty cycle
- Minimum nonzero duty cycle (1/256)
- 25% duty cycle
- 50% duty cycle
- 75% duty cycle
- Maximum representable value below 100% (255/256)
- 100% duty cycle
- Exact HIGH-sample count over a complete 256-sample period
- Counter sequence and rollover
- Synchronous counter-reset behavior
- X/Z detection on the PWM output
- Simulation timeout protection

Samples are taken 1 ns after each rising edge, allowing nonblocking assignments in the DUT to update before checks. Duty settings are applied during reset, and each duty test begins with the counter at zero.

## 10. Verification results

Verified using Icarus Verilog 13.0.

| Test case | Result |
|---|---|
| 0% duty cycle | PASS |
| 1/256 duty cycle | PASS |
| 25% duty cycle | PASS |
| 50% duty cycle | PASS |
| 75% duty cycle | PASS |
| 255/256 duty cycle | PASS |
| 100% duty cycle | PASS |
| Synchronous reset | PASS |

**Overall simulation result: ALL PWM TESTS PASSED**

VCD waveform generated successfully and inspected using GTKWave 3.3.128.

## 11. Synthesis results

Verified using Yosys 0.66.

- Synthesis completed successfully.
- Total generic cells: 53
- SDFF_PP0 cells: 8
- Structural check: 0 problems reported.
- No latch cells reported in the final statistics.

These are generic synthesis statistics, not FPGA utilization or physical-design results.
