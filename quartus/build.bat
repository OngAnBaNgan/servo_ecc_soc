@echo off
echo ==========================================
echo SERVO-ECC SoC - Quartus Compilation
echo ==========================================

REM Set Quartus installation path
set QUARTUS_PATH=C:\intelFPGA_lite\18.1\quartus\bin64

REM Check if Quartus is installed
if not exist "%QUARTUS_PATH%\quartus_sh.exe" (
    echo ERROR: Quartus not found at %QUARTUS_PATH%
    echo Please update QUARTUS_PATH in this batch file
    pause
    exit /b 1
)

REM Add Quartus to PATH
set PATH=%QUARTUS_PATH%;%PATH%

echo Using Quartus from: %QUARTUS_PATH%
echo Current directory: %CD%
echo.

REM Check if project files exist
if not exist "servo_ecc_soc.qpf" (
    echo Project file not found. Creating project first...
    quartus_sh -t create_project.tcl
    if errorlevel 1 (
        echo ERROR: Project creation failed!
        pause
        exit /b 1
    )
    echo Project created successfully!
    echo.
)

echo Starting compilation...
echo ==========================================

REM Run compilation
quartus_sh -t compile_project.tcl

REM Check compilation result
if errorlevel 1 (
    echo.
    echo ==========================================
    echo COMPILATION FAILED!
    echo Check the messages above for errors
    echo ==========================================
    pause
    exit /b 1
) else (
    echo.
    echo ==========================================
    echo COMPILATION SUCCESSFUL!
    echo.
    echo Generated files:
    echo - output_files\servo_ecc_soc.sof ^(SRAM Object File^)
    echo - output_files\servo_ecc_soc.rbf ^(Raw Binary File^)
    echo.
    echo Next steps:
    echo 1. Program FPGA: quartus_pgm -m jtag -o p;output_files\servo_ecc_soc.sof
    echo 2. Or use Quartus Programmer GUI
    echo ==========================================
)

pause