#!/usr/bin/env bash
set -e
cd "$(dirname "$0")"

mkdir -p build
iverilog -g2005 -Wall -s tb_pwm_generator \
    -o build/pwm_sim rtl/pwm_generator.v tb/tb_pwm_generator.v
vvp build/pwm_sim
