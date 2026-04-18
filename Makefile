################################################################################
# Copyright (c) 2019, NVIDIA CORPORATION. All rights reserved.
#
# Redistribution and use in source and binary forms, with or without
# modification, are permitted provided that the following conditions
# are met:
#  * Redistributions of source code must retain the above copyright
#    notice, this list of conditions and the following disclaimer.
#  * Redistributions in binary form must reproduce the above copyright
#    notice, this list of conditions and the following disclaimer in the
#    documentation and/or other materials provided with the distribution.
#  * Neither the name of NVIDIA CORPORATION nor the names of its
#    contributors may be used to endorse or promote products derived
#    from this software without specific prior written permission.
#
# THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS ``AS IS'' AND ANY
# EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
# IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR
# PURPOSE ARE DISCLAIMED.  IN NO EVENT SHALL THE COPYRIGHT OWNER OR
# CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
# EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,
# PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR
# PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY
# OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
# (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
# OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
#
################################################################################
#
# Makefile project for CUDA-accelerated Image Processing
# Supports both Linux/Mac and Windows platforms
#
################################################################################

# Detect the operating system
UNAME_S := $(shell uname -s)

# Directories
SRC_DIR := src
BIN_DIR := bin
DATA_DIR := data
LIB_DIR := lib
CUDA_PATH ?= /usr/local/cuda
TARGET := $(BIN_DIR)/imageRotationNPP

# Source files
SRC := $(SRC_DIR)/imageRotationNPP.cpp

# Compiler settings
NVCC := $(CUDA_PATH)/bin/nvcc
CXX := g++

# Compilation flags
STD_FLAGS := -std=c++17
OPT_FLAGS := -O3

# Include paths
INCLUDES := -I$(CUDA_PATH)/include \
            -I$(CUDA_PATH)/samples/common/inc

# CUDA-specific flags
CUDA_FLAGS := -x cu

# Library paths and linking
ifeq ($(UNAME_S),Linux)
    LDFLAGS := -L$(CUDA_PATH)/lib64 \
               -lcudart -lnppc -lnppial -lnppicc -lnppidei -lnppif \
               -lnppig -lnppim -lnppist -lnppisu -lnppitc -lm
else ifeq ($(UNAME_S),Darwin)
    LDFLAGS := -L$(CUDA_PATH)/lib \
               -lcudart -lnppc -lnppial -lnppicc -lnppidei -lnppif \
               -lnppig -lnppim -lnppist -lnppisu -lnppitc -lm
else
    # Windows (MinGW)
    LDFLAGS := -L$(CUDA_PATH)/lib/x64 \
               -lcudart_static -lnppc -lnppial -lnppicc -lnppidei -lnppif \
               -lnppig -lnppim -lnppist -lnppisu -lnppitc -lm
endif

# Compilation flags
CXXFLAGS := $(STD_FLAGS) $(OPT_FLAGS) $(INCLUDES)

# Google C++ Style Guide compliance:
# - Use standard library instead of C library functions
# - Use proper naming conventions
# - Include guards and namespace usage
CXXFLAGS += -Wall -Wextra -Wpedantic

# Default target
.PHONY: all clean help run

all: $(TARGET)

# Create necessary directories
$(BIN_DIR):
	@mkdir -p $(BIN_DIR)

$(DATA_DIR)/input:
	@mkdir -p $(DATA_DIR)/input

$(DATA_DIR)/output:
	@mkdir -p $(DATA_DIR)/output

# Build target
$(TARGET): $(SRC) | $(BIN_DIR) $(DATA_DIR)/input $(DATA_DIR)/output
	@echo "Building GPU Image Processing Application..."
	@echo "CUDA Path: $(CUDA_PATH)"
	@echo "Source: $(SRC)"
	$(NVCC) $(STD_FLAGS) $(OPT_FLAGS) $(INCLUDES) $(CUDA_FLAGS) \
		$(SRC) -o $(TARGET) $(LDFLAGS)
	@echo "Build complete: $(TARGET)"

# Run the application with default parameters
run: $(TARGET)
	@echo "Running image processing on data/input directory..."
	@if [ -z "$(ls -A $(DATA_DIR)/input)" ]; then \
		echo "Warning: No images found in $(DATA_DIR)/input"; \
	fi
	$(TARGET) --input_dir="$(DATA_DIR)/input" --output_dir="$(DATA_DIR)/output" --angle=45

# Run with custom angle
run-angle: $(TARGET)
	@echo "Running with angle=$(ANGLE)..."
	$(TARGET) --input_dir="$(DATA_DIR)/input" --output_dir="$(DATA_DIR)/output" --angle=$(ANGLE)

# Clean build artifacts
clean:
	@echo "Cleaning build files..."
	@rm -rf $(BIN_DIR)/*
	@echo "Clean complete"

# Clean everything including output data
clean-all: clean
	@echo "Cleaning output data..."
	@rm -rf $(DATA_DIR)/output/*
	@echo "Full clean complete"

# Display help information
help:
	@echo "=== GPU Image Processing Makefile ==="
	@echo ""
	@echo "Available targets:"
	@echo "  make              - Build the application (default)"
	@echo "  make run          - Build and run with default angle (45 degrees)"
	@echo "  make run-angle    - Run with custom angle: make run-angle ANGLE=30"
	@echo "  make clean        - Remove build artifacts"
	@echo "  make clean-all    - Remove build artifacts and output data"
	@echo "  make help         - Show this help message"
	@echo ""
	@echo "Environment variables:"
	@echo "  CUDA_PATH         - Path to CUDA installation (default: /usr/local/cuda)"
	@echo ""
	@echo "Usage examples:"
	@echo "  make                           # Build the project"
	@echo "  make run                       # Run with default settings"
	@echo "  make run-angle ANGLE=90        # Run with 90 degree rotation"
	@echo "  CUDA_PATH=/usr/local/cuda-11.0 make  # Build with specific CUDA version"
	@echo ""

# Print configuration
info:
	@echo "=== Build Configuration ==="
	@echo "OS: $(UNAME_S)"
	@echo "CUDA Path: $(CUDA_PATH)"
	@echo "NVCC: $(NVCC)"
	@echo "CXX: $(CXX)"
	@echo "Source: $(SRC)"
	@echo "Target: $(TARGET)"
	@echo "CXXFLAGS: $(CXXFLAGS)"
	@echo "LDFLAGS: $(LDFLAGS)"
	@echo ""
