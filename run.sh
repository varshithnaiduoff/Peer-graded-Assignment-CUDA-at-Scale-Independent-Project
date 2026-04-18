#!/bin/bash

################################################################################
# GPU Image Processing Execution Script
#
# This script demonstrates the batch image rotation application with various
# command-line options and configurations.
#
# Usage:
#   ./run.sh                    # Run with defaults
#   ./run.sh --angle 90         # Run with 90-degree rotation
#   ./run.sh --clean            # Clean before running
#   ./run.sh --generate         # Generate test data first
#
################################################################################

set -e  # Exit on error

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BIN_DIR="$PROJECT_ROOT/bin"
DATA_DIR="$PROJECT_ROOT/data"
INPUT_DIR="$DATA_DIR/input"
OUTPUT_DIR="$DATA_DIR/output"
SCRIPT_DIR="$PROJECT_ROOT/scripts"
EXECUTABLE="$BIN_DIR/imageRotationNPP"

# Default parameters
ROTATION_ANGLE=45
GENERATE_DATA=false
BUILD_PROJECT=true
CLEAN_FIRST=false

################################################################################
# Function: Print colored output
################################################################################
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

################################################################################
# Function: Display usage
################################################################################
usage() {
    echo "Usage: $0 [OPTIONS]"
    echo ""
    echo "Options:"
    echo "  --angle ANGLE          Rotation angle in degrees (default: 45)"
    echo "  --generate             Generate test images before running"
    echo "  --clean                Clean build artifacts before building"
    echo "  --no-build             Skip building (assume already built)"
    echo "  --help                 Display this help message"
    echo ""
    echo "Examples:"
    echo "  ./run.sh                    # Run with default settings"
    echo "  ./run.sh --angle 90         # Run with 90-degree rotation"
    echo "  ./run.sh --generate         # Generate test data and run"
    echo "  ./run.sh --clean --angle 30 # Clean, rebuild, and run with 30° rotation"
    echo ""
}

################################################################################
# Function: Parse command-line arguments
################################################################################
parse_arguments() {
    while [[ $# -gt 0 ]]; do
        case $1 in
            --angle)
                ROTATION_ANGLE="$2"
                shift 2
                ;;
            --generate)
                GENERATE_DATA=true
                shift
                ;;
            --clean)
                CLEAN_FIRST=true
                shift
                ;;
            --no-build)
                BUILD_PROJECT=false
                shift
                ;;
            --help)
                usage
                exit 0
                ;;
            *)
                print_error "Unknown option: $1"
                usage
                exit 1
                ;;
        esac
    done
}

################################################################################
# Function: Check prerequisites
################################################################################
check_prerequisites() {
    print_info "Checking prerequisites..."

    # Check CUDA
    if ! command -v nvcc &> /dev/null; then
        print_error "CUDA toolkit not found. Please install CUDA."
        echo "  Visit: https://developer.nvidia.com/cuda-downloads"
        exit 1
    fi

    # Check if GPU available
    if ! nvidia-smi &> /dev/null; then
        print_error "NVIDIA GPU not detected. Please ensure GPU driver is installed."
        exit 1
    fi

    # Check for make
    if ! command -v make &> /dev/null; then
        print_error "make command not found. Please install build-essential."
        exit 1
    fi

    print_success "All prerequisites found"
}

################################################################################
# Function: Clean build artifacts
################################################################################
clean_build() {
    if [ "$CLEAN_FIRST" = true ]; then
        print_info "Cleaning build artifacts..."
        cd "$PROJECT_ROOT"
        make clean
        print_success "Clean complete"
    fi
}

################################################################################
# Function: Build the project
################################################################################
build_project() {
    if [ "$BUILD_PROJECT" = false ]; then
        print_info "Skipping build (--no-build specified)"
        return
    fi

    if [ ! -f "$EXECUTABLE" ]; then
        print_info "Executable not found. Building project..."
        cd "$PROJECT_ROOT"
        make
        print_success "Build complete"
    else
        print_info "Executable found, skipping rebuild"
    fi

    # Verify executable exists
    if [ ! -f "$EXECUTABLE" ]; then
        print_error "Build failed - executable not found at $EXECUTABLE"
        exit 1
    fi
}

################################################################################
# Function: Generate test images
################################################################################
generate_test_images() {
    if [ "$GENERATE_DATA" = false ]; then
        return
    fi

    print_info "Generating test images..."

    if ! command -v python3 &> /dev/null; then
        print_warning "Python3 not found - skipping image generation"
        return
    fi

    if [ ! -f "$SCRIPT_DIR/generate_test_images.py" ]; then
        print_warning "Test image generator not found"
        return
    fi

    # Check if input directory already has images
    if [ -f "$INPUT_DIR"/*.pgm ] 2>/dev/null; then
        print_info "Test images already exist, skipping generation"
        return
    fi

    python3 "$SCRIPT_DIR/generate_test_images.py" \
        --output_dir "$INPUT_DIR" \
        --count 25 \
        --height 512 \
        --width 512

    print_success "Test images generated"
}

################################################################################
# Function: Check for input images
################################################################################
check_input_images() {
    print_info "Checking for input images..."

    if [ ! -d "$INPUT_DIR" ]; then
        mkdir -p "$INPUT_DIR"
    fi

    local image_count=$(find "$INPUT_DIR" -type f \( -name "*.pgm" -o -name "*.png" -o -name "*.jpg" -o -name "*.jpeg" -o -name "*.bmp" -o -name "*.tiff" \) 2>/dev/null | wc -l)

    if [ "$image_count" -eq 0 ]; then
        print_warning "No images found in $INPUT_DIR"
        echo "  To generate test images, run: ./run.sh --generate"
        echo "  Or place images in: $INPUT_DIR"
        return 1
    fi

    print_success "Found $image_count image(s)"
    return 0
}

################################################################################
# Function: Create output directory
################################################################################
create_output_directory() {
    if [ ! -d "$OUTPUT_DIR" ]; then
        mkdir -p "$OUTPUT_DIR"
    fi
}

################################################################################
# Function: Display GPU information
################################################################################
display_gpu_info() {
    print_info "GPU Information:"
    nvidia-smi --query-gpu=name,memory.total,driver_version,compute_cap \
        --format=csv,noheader,nounits | while read -r line; do
        echo "  $line"
    done
    echo ""
}

################################################################################
# Function: Run the application
################################################################################
run_application() {
    print_info "Running image processing application..."
    echo ""

    cd "$PROJECT_ROOT"

    # Run with error handling
    if "$EXECUTABLE" \
        --input_dir="$INPUT_DIR" \
        --output_dir="$OUTPUT_DIR" \
        --angle="$ROTATION_ANGLE"; then
        return 0
    else
        return 1
    fi
}

################################################################################
# Function: Check output results
################################################################################
check_results() {
    print_info "Checking results..."

    local output_count=$(find "$OUTPUT_DIR" -type f -name "*_rotated.pgm" 2>/dev/null | wc -l)

    if [ "$output_count" -eq 0 ]; then
        print_warning "No output files generated"
        return 1
    fi

    print_success "Generated $output_count output image(s)"

    # Show file sizes
    echo ""
    print_info "Output files:"
    du -sh "$OUTPUT_DIR"/* 2>/dev/null | head -5
    if [ $(find "$OUTPUT_DIR" -type f | wc -l) -gt 5 ]; then
        echo "  ... and more"
    fi

    return 0
}

################################################################################
# Function: Main execution
################################################################################
main() {
    echo ""
    echo "╔════════════════════════════════════════════════════════════╗"
    echo "║  GPU-Accelerated Image Rotation - Execution Script         ║"
    echo "╚════════════════════════════════════════════════════════════╝"
    echo ""

    # Parse arguments
    parse_arguments "$@"

    # Check prerequisites
    check_prerequisites
    echo ""

    # Display GPU info
    display_gpu_info

    # Clean if requested
    clean_build

    # Build project
    build_project
    echo ""

    # Generate test data if requested
    generate_test_images
    echo ""

    # Check for input images
    if ! check_input_images; then
        print_warning "Attempting to generate test images..."
        GENERATE_DATA=true
        generate_test_images

        if ! check_input_images; then
            print_error "No input images available and generation failed"
            exit 1
        fi
    fi
    echo ""

    # Create output directory
    create_output_directory

    # Run application
    print_info "Starting batch image processing..."
    print_info "Configuration:"
    echo "  Input directory:  $INPUT_DIR"
    echo "  Output directory: $OUTPUT_DIR"
    echo "  Rotation angle:   $ROTATION_ANGLE degrees"
    echo ""

    if run_application; then
        echo ""
        print_success "Batch processing completed successfully"

        # Check results
        echo ""
        check_results

        echo ""
        print_info "Output available at: $OUTPUT_DIR"
        echo ""
    else
        print_error "Batch processing failed"
        exit 1
    fi

    echo ""
    echo "╔════════════════════════════════════════════════════════════╗"
    echo "║  Execution Complete                                        ║"
    echo "╚════════════════════════════════════════════════════════════╝"
    echo ""
}

# Run main function with all arguments
main "$@"
