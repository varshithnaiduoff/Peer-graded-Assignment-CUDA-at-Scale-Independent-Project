# Testing and Verification Guide

## Quick Verification Checklist

Use this guide to verify your installation and test the GPU image processing application.

## Pre-Test Verification

### 1. Check CUDA Installation
```bash
# Display CUDA version
nvcc --version

# Expected output:
# nvcc: NVIDIA (R) Cuda compiler driver
# ...
# Cuda compilation tools, release 11.8, V11.8.89
```

### 2. Check GPU Detection
```bash
# Display GPU information
nvidia-smi

# Expected output shows GPU name, memory, temperature
```

### 3. Check Build Tools
```bash
# Verify Make is available
make --version

# Verify C++ compiler
g++ --version
# or
clang++ --version
```

### 4. Verify Project Structure
```bash
# Check directory structure
ls -la src/
ls -la scripts/
ls -la data/

# Expected structure:
# src/imageRotationNPP.cpp     ✓
# scripts/generate_test_images.py ✓
# data/input/                   (created during build)
# data/output/                  (created during build)
```

## Build Verification

### Step 1: Clean Build
```bash
# Remove any previous build artifacts
make clean

# Expected output:
# Cleaning build files...
```

### Step 2: Build Project
```bash
# Build the application
make

# Expected output:
# Building GPU Image Processing Application...
# CUDA Path: /usr/local/cuda
# Source: src/imageRotationNPP.cpp
# Build complete: bin/imageRotationNPP
```

### Step 3: Verify Executable
```bash
# Check executable exists
ls -lh bin/imageRotationNPP

# Expected: -rwxr-xr-x  2.8M  Jan  1 12:00 bin/imageRotationNPP

# Test executable runs
./bin/imageRotationNPP --help 2>&1 | head -5
```

## Test Data Generation

### Step 1: Generate Test Images
```bash
# Generate 25 test images (512x512 each)
python3 scripts/generate_test_images.py --count 25

# Expected output:
# Generating 25 test images...
# Output directory: data/input
# Image size: 512x512
# Created gradient image: data/input/gradient_000.pgm
# ...
# Successfully generated 25 images
```

### Step 2: Verify Test Data
```bash
# Check generated images
ls -lh data/input/ | head -10

# Expected: List of .pgm files
# -rw-r--r-- 262K gradient_000.pgm
# -rw-r--r-- 262K checkerboard_000.pgm
# -rw-r--r-- 262K circles_000.pgm
# ...

# Count total images
ls data/input/*.pgm | wc -l
# Expected: 25
```

### Step 3: Verify Image Format
```bash
# Check PGM file format (first 5 bytes should be "P5\n")
head -c 5 data/input/gradient_000.pgm | od -c

# Expected output:
# 0000000   P   5  \n
```

## Functional Testing

### Test 1: Basic Execution (Default Parameters)
```bash
# Run with default settings (45-degree rotation)
./bin/imageRotationNPP --input_dir="data/input" --output_dir="data/output" --angle=45

# Expected behavior:
# - Application starts
# - Shows CUDA/NPP version info
# - Finds images in data/input/
# - Processes each image
# - Shows progress for each image
# - Displays processing summary
# - Creates output files in data/output/
```

### Test 2: Custom Angle
```bash
# Clean output directory
rm -rf data/output/*

# Run with 90-degree rotation
./bin/imageRotationNPP --angle=90

# Verify output files
ls data/output/ | wc -l
# Expected: Same number as input images (25)

# Compare file sizes (rotated images may differ)
ls -lh data/output/ | head -5
```

### Test 3: Custom Input/Output Directories
```bash
# Create test directories
mkdir -p /tmp/test_input /tmp/test_output

# Copy one test image
cp data/input/gradient_000.pgm /tmp/test_input/

# Process with custom directories
./bin/imageRotationNPP --input_dir="/tmp/test_input" --output_dir="/tmp/test_output" --angle=30

# Verify output
ls /tmp/test_output/
# Expected: gradient_000_rotated.pgm
```

### Test 4: Large Batch Processing
```bash
# Generate larger batch (100+ images)
python3 scripts/generate_test_images.py --count 100

# Run batch processing
time ./bin/imageRotationNPP

# Expected output shows timing information
# Processing Summary should show 100 successful images
```

### Test 5: Different Image Sizes
```bash
# Generate different image sizes
mkdir -p /tmp/various_sizes

# Small images
python3 scripts/generate_test_images.py \
    --output_dir=/tmp/various_sizes \
    --count=10 \
    --height=256 \
    --width=256

# Process small images
./bin/imageRotationNPP --input_dir="/tmp/various_sizes" --output_dir="data/output" --angle=45

# Large images
rm /tmp/various_sizes/*.pgm
python3 scripts/generate_test_images.py \
    --output_dir=/tmp/various_sizes \
    --count=5 \
    --height=1024 \
    --width=1024

# Process large images
./bin/imageRotationNPP --input_dir="/tmp/various_sizes" --output_dir="data/output" --angle=45
```

## Error Handling Tests

### Test 1: Empty Input Directory
```bash
# Create empty directory
mkdir -p /tmp/empty_input

# Try to process
./bin/imageRotationNPP --input_dir="/tmp/empty_input"

# Expected: Error message about no images found
```

### Test 2: Non-existent Input Directory
```bash
# Process from non-existent directory
./bin/imageRotationNPP --input_dir="/tmp/nonexistent"

# Expected: Error message about directory not found
```

### Test 3: Permission Issues
```bash
# Create read-only directory
mkdir -p /tmp/readonly
chmod 000 /tmp/readonly

# Try to process
./bin/imageRotationNPP --input_dir="/tmp/readonly" 2>&1

# Expected: Permission error message
chmod 755 /tmp/readonly  # Clean up
```

### Test 4: Invalid Angle Values
```bash
# Test extreme angles
./bin/imageRotationNPP --angle=360   # Full rotation
./bin/imageRotationNPP --angle=0     # No rotation
./bin/imageRotationNPP --angle=-45   # Negative rotation
./bin/imageRotationNPP --angle=1.5   # Fractional angle

# All should produce valid output
```

## Performance Testing

### Test 1: Single Image Performance
```bash
# Create single image
mkdir -p /tmp/single_image
cp data/input/gradient_000.pgm /tmp/single_image/

# Measure processing time
time ./bin/imageRotationNPP --input_dir="/tmp/single_image"

# Expected: Processing time 10-50 ms depending on GPU
```

### Test 2: Batch Performance Scaling
```bash
# Test with different batch sizes
for COUNT in 10 25 50 100; do
    rm -rf /tmp/batch_test/*
    python3 scripts/generate_test_images.py \
        --output_dir=/tmp/batch_test \
        --count=$COUNT
    
    echo "Testing with $COUNT images:"
    time ./bin/imageRotationNPP --input_dir="/tmp/batch_test"
done

# Expected: Throughput should increase with batch size
```

### Test 3: Memory Usage
```bash
# Monitor GPU memory during processing
# Terminal 1: Watch GPU memory
watch -n 0.5 nvidia-smi

# Terminal 2: Run application
./bin/imageRotationNPP

# Expected: GPU memory usage increases during processing
```

### Test 4: GPU Utilization
```bash
# Check GPU utilization
nvidia-smi dmon -s p

# Run application in another terminal
./bin/imageRotationNPP

# Expected: GPU utilization should be high (80%+)
```

## Output Verification

### Test 1: Output File Integrity
```bash
# Verify output files are valid PGM format
head -c 5 data/output/gradient_000_rotated.pgm | od -c

# Expected: P5 magic number

# Check file size is reasonable
ls -lh data/output/ | head -5

# Rotated images may be larger (due to bounding box expansion)
```

### Test 2: Output Image Properties
```bash
# Extract PGM header information
head -3 data/output/gradient_000_rotated.pgm

# Expected:
# P5
# <width> <height>
# 255
```

### Test 3: Batch Output Completeness
```bash
# Count input vs output images
INPUT_COUNT=$(ls data/input/*.pgm 2>/dev/null | wc -l)
OUTPUT_COUNT=$(ls data/output/*_rotated.pgm 2>/dev/null | wc -l)

echo "Input images: $INPUT_COUNT"
echo "Output images: $OUTPUT_COUNT"

# Expected: OUTPUT_COUNT == INPUT_COUNT
```

## Platform-Specific Tests

### Linux-Specific
```bash
# Check shared library dependencies
ldd bin/imageRotationNPP | grep npp

# Expected: Shows linked NPP libraries
# libnppc.so.11.8 => ...
# libnppimg.so.11.8 => ...
```

### Windows-Specific (PowerShell)
```powershell
# Run application
.\bin\imageRotationNPP.exe

# Check exit code
$LASTEXITCODE
# Expected: 0 for success
```

### macOS-Specific
```bash
# Check dynamic library links
otool -L bin/imageRotationNPP

# Expected: Shows CUDA libraries
```

## Integration Testing

### Test: Using Build System
```bash
# Clean build
make clean

# Build
make

# Run
make run

# Clean everything
make clean-all
```

### Test: Using Convenience Scripts
```bash
# Linux/macOS
./run.sh --generate --angle=45

# Windows
run.bat --generate --angle=45
```

## Regression Testing

Run these tests after making any modifications:

1. **Build Test**: Ensure project builds without errors
2. **Execution Test**: Basic execution with default parameters
3. **Batch Test**: Processing 25+ images successfully
4. **Error Handling Test**: Proper error messages for invalid inputs
5. **Output Test**: Verify output files are valid and complete

## Test Summary Template

Use this to document your test results:

```
Test Date: __________
GPU Model: __________
CUDA Version: __________
NPP Version: __________
Build Status: ✓ / ✗
Execution Status: ✓ / ✗
Output Status: ✓ / ✗
Performance: __________ images/second
Notes: ________________________________
```

## Troubleshooting Failed Tests

### Issue: "CUDA device not found"
- Solution: Run `nvidia-smi` to verify GPU detection
- Check NVIDIA drivers are installed: `nvidia-smi --query-gpu=driver_version`

### Issue: Build Fails
- Solution: Check CUDA_PATH environment variable
- Verify CUDA installation: `ls /usr/local/cuda/`
- Check G++ version: `g++ --version`

### Issue: No Output Files Generated
- Solution: Verify input directory: `ls data/input/`
- Check permissions: `ls -l data/output/`
- Run with verbose output: Check console messages

### Issue: Processing Very Slow
- Solution: Monitor GPU: `nvidia-smi`
- Check GPU memory: `nvidia-smi --query-gpu=memory.free`
- Reduce image size or batch size

### Issue: Memory Errors
- Solution: Check available GPU memory
- Process fewer images
- Reduce image dimensions

## Success Criteria

All tests pass if:
- ✓ Build completes without errors
- ✓ Application runs without crashes
- ✓ Output files are created
- ✓ Processing shows GPU computation (not CPU only)
- ✓ Error messages are informative
- ✓ Batch processing handles multiple images
- ✓ Performance is reasonable for GPU

---

**Testing Complete!** Your GPU image processing application is ready for use.
