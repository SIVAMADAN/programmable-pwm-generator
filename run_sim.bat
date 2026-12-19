@echo off
cd /d "%~dp0"

if not exist build mkdir build
iverilog -g2005 -Wall -s tb_pwm_generator -o build\pwm_sim rtl\pwm_generator.v tb\tb_pwm_generator.v
if errorlevel 1 (
    echo.
    echo Compilation failed.
    pause
    exit /b 1
)

vvp build\pwm_sim
if errorlevel 1 (
    echo.
    echo Simulation failed.
    pause
    exit /b 1
)

pause
