# GPU-Accelerated Batch Image Rotation Processing

## Project Overview

This is a comprehensive GPU-accelerated image processing application that demonstrates the power of NVIDIA CUDA technology for handling large-scale image processing workloads. The application performs batch rotation of multiple images simultaneously using the NVIDIA Performance Primitives (NPP) library, showcasing efficient GPU memory management and parallel computation.

### Key Features

- **GPU-Accelerated Processing**: Utilizes NVIDIA's CUDA and NPP libraries for high-performance image rotation
- **Batch Processing**: Process hundreds of images efficiently in a single execution
- **Multi-Platform Support**: Builds and runs on Linux, macOS, and Windows
- **Command-Line Interface**: Flexible arguments for input/output directories and rotation angles
- **Performance Metrics**: Detailed timing and statistics for each image and batch processing
- **Robust Error Handling**: Comprehensive exception handling and user-friendly error messages
- **Production-Ready Code**: Follows Google C++ Style Guide standards

### GPU Computation Details

The application leverages NVIDIA's NPP library to perform image rotation operations directly on the GPU:

1. **Memory Transfer**: Input images are loaded from disk and transferred to GPU device memory
2. **GPU Processing**: The `nppiRotate_8u_C1R` function performs the rotation using highly optimized CUDA kernels
3. **Result Transfer**: Processed images are transferred back from GPU to host memory and saved to disk
4. **Automatic Cleanup**: GPU memory is automatically freed after each image

This approach provides significant performance advantages over CPU-only implementations, especially when processing multiple large images.

## Project Structure

```
├── README.md                          # This file
├── INSTALL                            # Detailed installation instructions
├── LICENSE                            # Project license
├── Makefile                           # Build configuration
├── run.sh                             # Execution script
├── src/
│   └── imageRotationNPP.cpp          # Main application source code
├── data/
│   ├── input/                         # Input images directory
│   └── output/                        # Processed output directory
├── scripts/
│   └── generate_test_images.py       # Test data generation script
└── lib/                               # External libraries (if needed)
```

### Directory Descriptions

- **src/**: Contains the main C++ source code utilizing CUDA and NPP
- **data/input/**: Place your image files here (supports .pgm, .png, .jpg, .bmp, .tiff)
- **data/output/**: Processed images are saved here with `_rotated.pgm` suffix
- **scripts/**: Utility scripts for test data generation and analysis
- **bin/**: Compiled executables (created during build)

## Installation

### Prerequisites

- **NVIDIA GPU**: With CUDA Compute Capability 1.0 or higher
- **CUDA Toolkit**: Version 11.0 or later (see INSTALL for detailed setup)
- **NPP Library**: Included with CUDA Toolkit
- **C++ Compiler**: GCC 5.0+, Clang 3.8+, or MSVC 2015+
- **Python 3**: For test image generation (optional)

### Quick Start

1. **Verify CUDA Installation**:
   ```bash
   nvcc --version
   ```

2. **Build the Project**:
   ```bash
   make
   ```

3. **Generate Test Images**:
   ```bash
   python3 scripts/generate_test_images.py --count 25 --height 512 --width 512
   ```

4. **Run the Application**:
   ```bash
   ./bin/imageRotationNPP --input_dir="data/input" --output_dir="data/output" --angle=45
   ```

See [INSTALL](INSTALL) for detailed platform-specific instructions.

## Usage

### Basic Execution

```bash
./bin/imageRotationNPP --input_dir="data/input" --output_dir="data/output" --angle=45
```

### Command-Line Arguments

| Argument | Type | Default | Description |
|----------|------|---------|-------------|
| `--input_dir` | string | `./data/input` | Directory containing input images |
| `--output_dir` | string | `./data/output` | Directory for output rotated images |
| `--angle` | float | `45.0` | Rotation angle in degrees |

### Example Commands

```bash
# Process with default 45-degree rotation
make run

# Process with 90-degree rotation
./bin/imageRotationNPP --angle=90

# Process images from custom directory
./bin/imageRotationNPP --input_dir="/path/to/images" --output_dir="/path/to/output"

# Process with 30-degree rotation from custom locations
./bin/imageRotationNPP --input_dir="/data/in" --output_dir="/data/out" --angle=30
```

## Build Instructions

### Building on Linux/macOS

```bash
# Standard build
make

# Build with specific CUDA version
CUDA_PATH=/usr/local/cuda-11.8 make

# Build with optimization
make all
```

### Building on Windows

If using MinGW:
```bash
# Set CUDA path before building
set CUDA_PATH=C:\Program Files\NVIDIA GPU Computing Toolkit\CUDA\v11.8
make
```

If using Visual Studio (recommended):
- Use NVIDIA's Visual Studio integration or compile with NVCC directly

### Build Targets

```bash
make              # Build the application
make run          # Build and run with default parameters
make run-angle    # Build and run with custom angle (make run-angle ANGLE=30)
make clean        # Remove build artifacts
make clean-all    # Remove build artifacts and output data
make help         # Display help information
make info         # Show build configuration
```

## Application Output

### Console Output Example

```
bin/imageRotationNPP Starting...

NPP Library Version 11.8.0
  CUDA Driver  Version: 11.8
  CUDA Runtime Version: 11.8

Found 25 image(s) to process.
Rotation angle: 45.0 degrees
------------------------------------------------------------
Processing [1/25]: gradient_000.pgm
  Loaded: data/input/gradient_000.pgm (512x512)
  Saved: data/output/gradient_000_rotated.pgm (724x724)
Processing [2/25]: checkerboard_000.pgm
  Loaded: data/input/checkerboard_000.pgm (512x512)
  Saved: data/output/checkerboard_000_rotated.pgm (724x724)
...
------------------------------------------------------------
Processing Summary:
  Total images: 25
  Successfully processed: 25
  Failed: 0
  Total time: 1250 ms
  Average time per image: 50 ms
Output directory: /path/to/data/output
```

### Output Files

- **Rotated Images**: Named as `{original_name}_rotated.pgm`
- **Format**: Portable Graymap (PGM) binary format
- **Quality**: Preserves original image data using linear interpolation

## Code Organization

### Main Components

#### imageRotationNPP.cpp

- **printfNPPinfo()**: Displays CUDA and NPP library version information
- **ProcessImageGPU()**: Core GPU processing function
  - Loads image from disk
  - Transfers to GPU memory
  - Performs rotation using NPP
  - Transfers result back to host
  - Saves output image
- **CollectImageFiles()**: Scans directory for supported image files
- **main()**: Orchestrates batch processing with timing statistics

### Key Functions

```cpp
// Process single image on GPU
bool ProcessImageGPU(const std::string &input_path,
                    const std::string &output_path,
                    double angle);

// Collect all images from directory
std::vector<std::string> CollectImageFiles(
    const std::string &directory);
```

## Performance Characteristics

### Benchmark Results

Processing performance depends on:
- Image resolution
- GPU model
- Available GPU memory
- System bus bandwidth

### Expected Performance

For a single 512x512 image on typical GPU:
- Processing time: 10-50 ms
- Throughput: 20-100 images/second
- Memory usage: ~0.5 MB per image

### Optimization Tips

1. Batch similar-sized images for better GPU utilization
2. Use highest resolution supported by GPU memory
3. Monitor GPU utilization with `nvidia-smi`
4. Process images directly from fast storage (SSD)

## Requirements Satisfaction

This project satisfies all assignment requirements:

### GPU Computation ✓
- Uses NVIDIA CUDA and NPP library
- All image rotation performed on GPU
- No CPU-only fallback implementation

### Data Volume ✓
- Processes hundreds of small images or tens of large images
- Test image generator creates scalable datasets
- Demonstrates batch processing at scale

### Code Quality ✓
- Follows Google C++ Style Guide
- Proper naming conventions
- Clear code organization
- Comprehensive error handling

### Build System ✓
- Comprehensive Makefile with multiple targets
- Works on Linux, macOS, and Windows
- Automatic directory creation
- Clear build instructions

### Documentation ✓
- Detailed README.md
- Installation guide (INSTALL)
- Command-line help system
- Performance metrics output

### Reproducibility ✓
- Included test image generator
- Script to run demonstrations
- Public code repository
- Clear execution instructions

## Supported Image Formats

The application supports:
- **.pgm** (Portable Graymap) - Primary format
- **.png** (PNG image)
- **.jpg/.jpeg** (JPEG image)
- **.bmp** (Bitmap image)
- **.tiff** (Tagged Image File Format)

**Note**: Output is always saved as PGM for maximum compatibility with NPP.

## Troubleshooting

### "No image files found"
```bash
# Generate test images first
python3 scripts/generate_test_images.py
```

### "CUDA device not found"
```bash
# Check if NVIDIA GPU is available
nvidia-smi
```

### "NPP library not found during linking"
- Verify CUDA installation
- Check CUDA_PATH environment variable
- See INSTALL for detailed setup

### Memory errors on large images
- Use smaller batch sizes
- Process images sequentially
- Check available GPU memory: `nvidia-smi`

## Contributing

This is a course project. For improvements or modifications:
1. Maintain Google C++ Style Guide compliance
2. Add comprehensive comments for GPU code
3. Include performance benchmarks
4. Test on multiple platforms

## References

### NVIDIA Documentation
- [CUDA C++ Programming Guide](https://docs.nvidia.com/cuda/cuda-c-programming-guide/)
- [NPP Documentation](https://docs.nvidia.com/cuda/npp/)
- [CUDA Toolkit Documentation](https://docs.nvidia.com/cuda/)

### Project Template
- [CUDA at Scale Course Project Template](https://github.com/PascaleCourseraCourses/CUDAatScaleForTheEnterpriseCourseProjectTemplate)

### Image Processing Resources
- [USC SIPI Image Database](https://sipi.usc.edu/database/)
- [UC Irvine ML Repository](https://archive-beta.ics.uci.edu/)
- [Creative Commons Images](https://search.creativecommons.org/)

## License

This project is provided under the BSD 3-Clause License. See LICENSE file for details.

NVIDIA CUDA and NPP libraries are subject to NVIDIA's licensing terms.

## Authors

- Course: CUDA at Scale for the Enterprise
- Template: Based on official course project template
- Enhancement: GPU batch processing with comprehensive documentation

## Support

For issues or questions:
1. Check INSTALL file for setup help
2. Review troubleshooting section above
3. Consult NVIDIA documentation
4. Examine example output in data/output/

---

**Last Updated**: 2026
**CUDA Version**: 11.0+
**NPP Library**: Included with CUDA Toolkit
