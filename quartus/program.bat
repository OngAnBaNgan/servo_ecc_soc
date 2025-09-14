@echo off
echo ==========================================
echo SERVO-ECC SoC - FPGA Programming
echo ==========================================

REM Set Quartus installation path
set QUARTUS_PATH=C:\intelFPGA_lite\18.1\quartus\bin64

REM Check if Quartus is installed
if not exist "%QUARTUS_PATH%\quartus_pgm.exe" (
    echo ERROR: Quartus Programmer not found at %QUARTUS_PATH%
    echo Please update QUARTUS_PATH in this batch file
    pause
    exit /b 1
)

REM Add Quartus to PATH
set PATH=%QUARTUS_PATH%;%PATH%

REM Check if SOF file exists
if not exist "output_files\servo_ecc_soc.sof" (
    echo ERROR: SOF file not found!
    echo Please run build.bat first to compile the project
    pause
    exit /b 1
)

echo Using Quartus Programmer from: %QUARTUS_PATH%
echo SOF file: output_files\servo_ecc_soc.sof
echo.

echo Detecting JTAG devices...
quartus_pgm --list

echo.
echo Programming FPGA...
echo ==========================================

REM Program the FPGA with SOF file
quartus_pgm -m jtag -o "p;output_files\servo_ecc_soc.sof@1"

REM Check programming result
if errorlevel 1 (
    echo.
    echo ==========================================
    echo PROGRAMMING FAILED!
    echo.
    echo Possible issues:
    echo 1. FPGA board not connected
    echo 2. USB Blaster driver not installed
    echo 3. Wrong JTAG chain configuration
    echo.
    echo Try:
    echo 1. Check USB cable connection
    echo 2. Power cycle the FPGA board
    echo 3. Use Quartus Programmer GUI for manual setup
    echo ==========================================
    pause
    exit /b 1
) else (
    echo.
    echo ==========================================
    echo PROGRAMMING SUCCESSFUL!
    echo.
    echo The SERVO-ECC SoC is now running on FPGA
    echo.
    echo Testing instructions:
    echo 1. Connect UART (115200, 8-N-1)
    echo 2. Check LEDs for system status:
    echo    - LED[0]: Reset indicator
    echo    - LED[1]: Instruction fetch activity  
    echo    - LED[2]: Data bus activity
    echo    - LED[3]: ECC computation done
    echo.
    echo 3. GPIO[0] will go high when ECC completes
    echo 4. UART should output test data
    echo ==========================================
)

pause