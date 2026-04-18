@echo off
REM ============================================================================
REM GPU Image Processing Execution Script for Windows
REM
REM This script demonstrates the batch image rotation application with various
REM command-line options and configurations.
REM
REM Usage:
REM   run.bat                    - Run with defaults
REM   run.bat --angle 90         - Run with 90-degree rotation
REM   run.bat --clean            - Clean before running
REM   run.bat --generate         - Generate test data first
REM ============================================================================

setlocal enabledelayedexpansion

REM Configuration
set PROJECT_ROOT=%~dp0
set BIN_DIR=%PROJECT_ROOT%bin
set DATA_DIR=%PROJECT_ROOT%data
set INPUT_DIR=%DATA_DIR%\input
set OUTPUT_DIR=%DATA_DIR%\output
set SCRIPT_DIR=%PROJECT_ROOT%scripts
set EXECUTABLE=%BIN_DIR%\imageRotationNPP.exe

REM Default parameters
set ROTATION_ANGLE=45
set GENERATE_DATA=0
set BUILD_PROJECT=1
set CLEAN_FIRST=0

REM Parse command-line arguments
:parse_args
if "%1"=="" goto start
if "%1"=="--angle" (
    set ROTATION_ANGLE=%2
    shift
    shift
    goto parse_args
)
if "%1"=="--generate" (
    set GENERATE_DATA=1
    shift
    goto parse_args
)
if "%1"=="--clean" (
    set CLEAN_FIRST=1
    shift
    goto parse_args
)
if "%1"=="--no-build" (
    set BUILD_PROJECT=0
    shift
    goto parse_args
)
if "%1"=="--help" (
    call :usage
    exit /b 0
)
shift
goto parse_args

:start
echo.
echo ============================================================
echo GPU-Accelerated Image Rotation - Windows Execution Script
echo ============================================================
echo.

REM Check prerequisites
call :check_prerequisites
if errorlevel 1 exit /b 1

REM Clean if requested
if %CLEAN_FIRST% equ 1 call :clean_build

REM Build project
if %BUILD_PROJECT% equ 1 call :build_project
if errorlevel 1 exit /b 1

REM Generate test images
if %GENERATE_DATA% equ 1 call :generate_test_images

REM Check input images
call :check_input_images
if errorlevel 1 (
    echo.
    echo WARNING: No input images found. Attempting to generate...
    set GENERATE_DATA=1
    call :generate_test_images
    call :check_input_images
    if errorlevel 1 exit /b 1
)

REM Create output directory
if not exist "%OUTPUT_DIR%" mkdir "%OUTPUT_DIR%"

REM Run application
call :run_application
if errorlevel 1 exit /b 1

REM Check results
call :check_results

echo.
echo ============================================================
echo Execution Complete
echo ============================================================
echo.
exit /b 0

REM ============================================================================
REM Subroutines
REM ============================================================================

:usage
echo Usage: run.bat [OPTIONS]
echo.
echo Options:
echo   --angle ANGLE          Rotation angle in degrees (default: 45)
echo   --generate             Generate test images before running
echo   --clean                Clean build artifacts before building
echo   --no-build             Skip building (assume already built)
echo   --help                 Display this help message
echo.
echo Examples:
echo   run.bat                     - Run with default settings
echo   run.bat --angle 90          - Run with 90-degree rotation
echo   run.bat --generate          - Generate test data and run
echo   run.bat --clean --angle 30  - Clean, rebuild, and run with 30 rotation
echo.
exit /b 0

:check_prerequisites
echo [INFO] Checking prerequisites...

REM Check if CUDA is available
where nvcc >nul 2>&1
if errorlevel 1 (
    echo [ERROR] CUDA toolkit not found
    echo   Visit: https://developer.nvidia.com/cuda-downloads
    exit /b 1
)

REM Check if GPU available
nvidia-smi >nul 2>&1
if errorlevel 1 (
    echo [ERROR] NVIDIA GPU not detected
    exit /b 1
)

echo [SUCCESS] All prerequisites found
exit /b 0

:clean_build
echo [INFO] Cleaning build artifacts...
cd /d "%PROJECT_ROOT%"
nmake clean >nul 2>&1
if errorlevel 1 (
    make clean >nul 2>&1
)
echo [SUCCESS] Clean complete
exit /b 0

:build_project
if exist "%EXECUTABLE%" (
    echo [INFO] Executable found, skipping rebuild
    exit /b 0
)

echo [INFO] Building project...
cd /d "%PROJECT_ROOT%"
nmake >nul 2>&1
if errorlevel 1 (
    make >nul 2>&1
)

if not exist "%EXECUTABLE%" (
    echo [ERROR] Build failed - executable not found
    exit /b 1
)

echo [SUCCESS] Build complete
exit /b 0

:generate_test_images
if %GENERATE_DATA% equ 0 exit /b 0

echo [INFO] Generating test images...

where python >nul 2>&1
if errorlevel 1 (
    where python3 >nul 2>&1
    if errorlevel 1 (
        echo [WARNING] Python not found - skipping image generation
        exit /b 0
    )
    set PYTHON=python3
) else (
    set PYTHON=python
)

if not exist "%SCRIPT_DIR%\generate_test_images.py" (
    echo [WARNING] Test image generator not found
    exit /b 0
)

%PYTHON% "%SCRIPT_DIR%\generate_test_images.py" ^
    --output_dir "%INPUT_DIR%" ^
    --count 25 ^
    --height 512 ^
    --width 512

echo [SUCCESS] Test images generated
exit /b 0

:check_input_images
echo [INFO] Checking for input images...

if not exist "%INPUT_DIR%" mkdir "%INPUT_DIR%"

setlocal enabledelayedexpansion
set IMAGE_COUNT=0
for %%F in ("%INPUT_DIR%\*.pgm" "%INPUT_DIR%\*.png" "%INPUT_DIR%\*.jpg") do (
    set /a IMAGE_COUNT+=1
)

if !IMAGE_COUNT! equ 0 (
    echo [WARNING] No images found in %INPUT_DIR%
    echo   To generate test images, run: run.bat --generate
    exit /b 1
)

echo [SUCCESS] Found !IMAGE_COUNT! image(s)
exit /b 0

:run_application
echo [INFO] Running image processing application...
echo.
cd /d "%PROJECT_ROOT%"

"%EXECUTABLE%" ^
    --input_dir="%INPUT_DIR%" ^
    --output_dir="%OUTPUT_DIR%" ^
    --angle=%ROTATION_ANGLE%

if errorlevel 1 (
    echo [ERROR] Application failed
    exit /b 1
)
exit /b 0

:check_results
echo.
echo [INFO] Checking results...

setlocal enabledelayedexpansion
set OUTPUT_COUNT=0
for %%F in ("%OUTPUT_DIR%\*_rotated.pgm") do (
    set /a OUTPUT_COUNT+=1
)

if !OUTPUT_COUNT! equ 0 (
    echo [WARNING] No output files generated
    exit /b 1
)

echo [SUCCESS] Generated !OUTPUT_COUNT! output image(s)
echo.
echo [INFO] Output files:
dir "%OUTPUT_DIR%" /s
echo.
exit /b 0
