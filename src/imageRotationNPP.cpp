/* Copyright (c) 2019, NVIDIA CORPORATION. All rights reserved.
 *
 * Redistribution and use in source and binary forms, with or without
 * modification, are permitted provided that the following conditions
 * are met:
 *  * Redistributions of source code must retain the above copyright
 *    notice, this list of conditions and the following disclaimer.
 *  * Redistributions in binary form must reproduce the above copyright
 *    notice, this list of conditions and the following disclaimer in the
 *    documentation and/or other materials provided with the distribution.
 *  * Neither the name of NVIDIA CORPORATION nor the names of its
 *    contributors may be used to endorse or promote products derived
 *    from this software without specific prior written permission.
 *
 * THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS ``AS IS'' AND ANY
 * EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO, THE
 * IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR
 * PURPOSE ARE DISCLAIMED.  IN NO EVENT SHALL THE COPYRIGHT OWNER OR
 * CONTRIBUTORS BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
 * EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO,
 * PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR
 * PROFITS; OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY
 * OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY, OR TORT
 * (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE
 * OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
 */

#if defined(WIN32) || defined(_WIN32) || defined(WIN64) || defined(_WIN64)
#define WINDOWS_LEAN_AND_MEAN
#define NOMINMAX
#include <windows.h>
#pragma warning(disable : 4819)
#endif

#include <Exceptions.h>
#include <ImageIO.h>
#include <ImagesCPU.h>
#include <ImagesNPP.h>

#include <string.h>
#include <fstream>
#include <iostream>
#include <vector>
#include <chrono>
#include <filesystem>
#include <iomanip>

#include <cuda_runtime.h>
#include <npp.h>

#include <helper_cuda.h>
#include <helper_string.h>

namespace fs = std::filesystem;

void printfNPPinfo(int argc, char *argv[]) {
  const NppLibraryVersion *libVer = nppGetLibVersion();

  printf("NPP Library Version %d.%d.%d\n", libVer->major, libVer->minor,
         libVer->build);

  int driverVersion, runtimeVersion;
  cudaDriverGetVersion(&driverVersion);
  cudaRuntimeGetVersion(&runtimeVersion);

  printf("  CUDA Driver  Version: %d.%d\n", driverVersion / 1000,
         (driverVersion % 100) / 10);
  printf("  CUDA Runtime Version: %d.%d\n", runtimeVersion / 1000,
         (runtimeVersion % 100) / 10);

  // Min spec is SM 1.0 devices
  bool bVal = checkCudaCapabilities(1, 0);
  if (!bVal) {
    fprintf(stderr, "Warning: CUDA capabilities may be insufficient.\n");
  }
}

// Function to process a single image with rotation on GPU
bool ProcessImageGPU(const std::string &input_path, const std::string &output_path,
                     double angle) {
  try {
    // Declare host image object for 8-bit grayscale
    npp::ImageCPU_8u_C1 host_src;

    // Load grayscale image from disk
    npp::loadImage(input_path, host_src);
    std::cout << "  Loaded: " << input_path << " (" << host_src.width() << "x"
              << host_src.height() << ")" << std::endl;

    // Declare device image and copy construct from host
    npp::ImageNPP_8u_C1 device_src(host_src);

    // Create ROI size struct
    NppiSize src_size = {static_cast<int>(device_src.width()),
                         static_cast<int>(device_src.height())};
    NppiPoint src_offset = {0, 0};

    // Calculate bounding box of rotated image
    NppiRect bounding_box;
    NPP_CHECK_NPP(nppiGetRotateBound(src_size, angle, &bounding_box));

    // Allocate device image for rotated result
    npp::ImageNPP_8u_C1 device_dst(bounding_box.width, bounding_box.height);

    // Set rotation center (center of image)
    NppiPoint rotation_center = {static_cast<int>(src_size.width / 2),
                                 static_cast<int>(src_size.height / 2)};

    // Run GPU rotation using NPP
    NPP_CHECK_NPP(nppiRotate_8u_C1R(
        device_src.data(), src_size, device_src.pitch(), src_offset,
        device_dst.data(), device_dst.pitch(), bounding_box, angle,
        rotation_center, NPPI_INTER_LINEAR));

    // Copy result back to host
    npp::ImageCPU_8u_C1 host_dst(device_dst.size());
    device_dst.copyTo(host_dst.data(), host_dst.pitch());

    // Save result image
    saveImage(output_path, host_dst);
    std::cout << "  Saved: " << output_path << " (" << host_dst.width() << "x"
              << host_dst.height() << ")" << std::endl;

    // Cleanup GPU memory
    nppiFree(device_src.data());
    nppiFree(device_dst.data());

    return true;
  } catch (npp::Exception &e) {
    std::cerr << "  Error processing image: " << e << std::endl;
    return false;
  }
}

// Function to collect image files from directory
std::vector<std::string> CollectImageFiles(const std::string &directory) {
  std::vector<std::string> image_files;

  if (!fs::exists(directory)) {
    std::cerr << "Directory not found: " << directory << std::endl;
    return image_files;
  }

  // Common image extensions
  const std::vector<std::string> extensions = {".pgm", ".png", ".jpg", ".jpeg",
                                               ".bmp", ".tiff"};

  for (const auto &entry : fs::directory_iterator(directory)) {
    if (entry.is_regular_file()) {
      std::string ext = entry.path().extension().string();

      // Convert to lowercase for comparison
      std::transform(ext.begin(), ext.end(), ext.begin(), ::tolower);

      if (std::find(extensions.begin(), extensions.end(), ext) !=
          extensions.end()) {
        image_files.push_back(entry.path().string());
      }
    }
  }

  std::sort(image_files.begin(), image_files.end());
  return image_files;
}

int main(int argc, char *argv[]) {
  printf("%s Starting...\n\n", argv[0]);

  try {
    findCudaDevice(argc, (const char **)argv);
    printfNPPinfo(argc, argv);

    // Parse command-line arguments
    std::string input_dir = "./data/input";
    std::string output_dir = "./data/output";
    double rotation_angle = 45.0;

    if (checkCmdLineFlag(argc, (const char **)argv, "input_dir")) {
      char *arg = nullptr;
      getCmdLineArgumentString(argc, (const char **)argv, "input_dir", &arg);
      if (arg) input_dir = arg;
    }

    if (checkCmdLineFlag(argc, (const char **)argv, "output_dir")) {
      char *arg = nullptr;
      getCmdLineArgumentString(argc, (const char **)argv, "output_dir", &arg);
      if (arg) output_dir = arg;
    }

    if (checkCmdLineFlag(argc, (const char **)argv, "angle")) {
      getCmdLineArgumentFloat(argc, (const char **)argv, "angle",
                              &rotation_angle);
    }

    // Create output directory if it doesn't exist
    if (!fs::exists(output_dir)) {
      fs::create_directories(output_dir);
      std::cout << "Created output directory: " << output_dir << std::endl;
    }

    // Collect image files from input directory
    std::vector<std::string> image_files = CollectImageFiles(input_dir);

    if (image_files.empty()) {
      std::cerr << "No image files found in: " << input_dir << std::endl;
      std::cerr << "Supported formats: .pgm, .png, .jpg, .jpeg, .bmp, .tiff"
                << std::endl;
      exit(EXIT_FAILURE);
    }

    std::cout << "Found " << image_files.size() << " image(s) to process."
              << std::endl;
    std::cout << "Rotation angle: " << rotation_angle << " degrees" << std::endl;
    std::cout << std::string(60, '-') << std::endl;

    // Process each image
    auto start_time = std::chrono::high_resolution_clock::now();
    int success_count = 0;
    int failure_count = 0;

    for (size_t i = 0; i < image_files.size(); ++i) {
      const std::string &input_path = image_files[i];
      std::string filename = fs::path(input_path).filename().string();
      std::string basename = fs::path(filename).stem().string();
      std::string output_path = output_dir + "/" + basename + "_rotated.pgm";

      std::cout << "Processing [" << (i + 1) << "/" << image_files.size()
                << "]: " << filename << std::endl;

      if (ProcessImageGPU(input_path, output_path, rotation_angle)) {
        success_count++;
      } else {
        failure_count++;
      }
    }

    auto end_time = std::chrono::high_resolution_clock::now();
    auto duration = std::chrono::duration_cast<std::chrono::milliseconds>(
        end_time - start_time);

    std::cout << std::string(60, '-') << std::endl;
    std::cout << "Processing Summary:" << std::endl;
    std::cout << "  Total images: " << image_files.size() << std::endl;
    std::cout << "  Successfully processed: " << success_count << std::endl;
    std::cout << "  Failed: " << failure_count << std::endl;
    std::cout << "  Total time: " << duration.count() << " ms" << std::endl;
    std::cout << "  Average time per image: "
              << (image_files.size() > 0
                      ? duration.count() / image_files.size()
                      : 0)
              << " ms" << std::endl;
    std::cout << "Output directory: " << fs::absolute(output_dir).string()
              << std::endl;

    exit(success_count > 0 ? EXIT_SUCCESS : EXIT_FAILURE);
  } catch (npp::Exception &e) {
    std::cerr << "Program error! NPP exception occurred: \n";
    std::cerr << e << std::endl;
    std::cerr << "Aborting." << std::endl;
    exit(EXIT_FAILURE);
  } catch (std::exception &e) {
    std::cerr << "Program error! Exception occurred: \n";
    std::cerr << e.what() << std::endl;
    std::cerr << "Aborting." << std::endl;
    exit(EXIT_FAILURE);
  } catch (...) {
    std::cerr << "Program error! An unknown type of exception occurred.\n";
    std::cerr << "Aborting." << std::endl;
    exit(EXIT_FAILURE);
  }

  return 0;
}
