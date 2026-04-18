#!/usr/bin/env python3
"""
Generate test images for GPU image processing demonstration.

This script creates synthetic test images to demonstrate the batch processing
capabilities of the GPU-accelerated image rotation application.

Supports creating various image types:
- Gradient images
- Pattern images (checkerboard, circles, lines)
- Shapes images
- Random noise images

Output: PGM format (Portable Graymap) - compatible with NPP library
"""

import os
import sys
import argparse
import numpy as np
from pathlib import Path


def create_gradient_image(height, width, filename):
    """Create a simple gradient image."""
    image = np.zeros((height, width), dtype=np.uint8)
    for i in range(height):
        image[i, :] = int(255 * i / height)
    save_pgm(image, filename)
    print(f"Created gradient image: {filename}")


def create_checkerboard_image(height, width, square_size, filename):
    """Create a checkerboard pattern image."""
    image = np.zeros((height, width), dtype=np.uint8)
    for i in range(height):
        for j in range(width):
            if ((i // square_size) + (j // square_size)) % 2 == 0:
                image[i, j] = 255
            else:
                image[i, j] = 0
    save_pgm(image, filename)
    print(f"Created checkerboard image: {filename}")


def create_circles_image(height, width, num_circles, filename):
    """Create an image with concentric circles."""
    image = np.zeros((height, width), dtype=np.uint8)
    center_y, center_x = height // 2, width // 2
    max_radius = min(height, width) // 2

    for i in range(height):
        for j in range(width):
            dist = np.sqrt((i - center_y) ** 2 + (j - center_x) ** 2)
            circle_index = int((dist / max_radius) * num_circles) % 2
            image[i, j] = 255 if circle_index == 0 else 0

    save_pgm(image, filename)
    print(f"Created circles image: {filename}")


def create_lines_image(height, width, num_lines, filename):
    """Create an image with diagonal lines."""
    image = np.zeros((height, width), dtype=np.uint8)
    for i in range(height):
        for j in range(width):
            line_index = int(((i + j) / (height + width)) * num_lines) % 2
            image[i, j] = 255 if line_index == 0 else 0
    save_pgm(image, filename)
    print(f"Created lines image: {filename}")


def create_random_image(height, width, filename):
    """Create a random noise image."""
    image = np.random.randint(0, 256, (height, width), dtype=np.uint8)
    save_pgm(image, filename)
    print(f"Created random noise image: {filename}")


def create_shapes_image(height, width, filename):
    """Create an image with various geometric shapes."""
    image = np.zeros((height, width), dtype=np.uint8)

    # Draw rectangles
    cv2_available = False
    try:
        import cv2
        cv2_available = True
    except ImportError:
        pass

    if cv2_available:
        # Use OpenCV if available for better shape rendering
        image = np.zeros((height, width), dtype=np.uint8)
        cv2.rectangle(image, (20, 20), (100, 100), 200, -1)
        cv2.circle(image, (200, 150), 50, 150, -1)
        cv2.ellipse(image, (300, 200), (80, 40), 45, 0, 360, 100, -1)
    else:
        # Manual shape drawing (NumPy only)
        # Rectangle
        image[20:100, 20:100] = 200

        # Circle (approximate with loops)
        center_y, center_x = 150, 200
        radius = 50
        for i in range(height):
            for j in range(width):
                if (i - center_y) ** 2 + (j - center_x) ** 2 <= radius ** 2:
                    image[i, j] = 150

    save_pgm(image, filename)
    print(f"Created shapes image: {filename}")


def create_sine_wave_image(height, width, frequency, filename):
    """Create an image with sine wave pattern."""
    image = np.zeros((height, width), dtype=np.uint8)
    for i in range(height):
        for j in range(width):
            value = 128 + 127 * np.sin(2 * np.pi * frequency * j / width)
            image[i, j] = int(value)
    save_pgm(image, filename)
    print(f"Created sine wave image: {filename}")


def save_pgm(image, filename):
    """Save image as PGM (Portable Graymap) format."""
    height, width = image.shape
    os.makedirs(os.path.dirname(filename), exist_ok=True)

    with open(filename, "wb") as f:
        # Write PGM header
        f.write(b"P5\n")  # Magic number for binary PGM
        f.write(f"{width} {height}\n".encode())  # Image dimensions
        f.write(b"255\n")  # Maximum gray value

        # Write image data
        f.write(image.tobytes())


def main():
    """Generate a set of test images."""
    parser = argparse.ArgumentParser(
        description="Generate test images for GPU image processing"
    )
    parser.add_argument(
        "--output_dir",
        default="data/input",
        help="Output directory for generated images (default: data/input)",
    )
    parser.add_argument(
        "--count",
        type=int,
        default=20,
        help="Number of images to generate (default: 20)",
    )
    parser.add_argument(
        "--height", type=int, default=512, help="Image height in pixels (default: 512)"
    )
    parser.add_argument(
        "--width", type=int, default=512, help="Image width in pixels (default: 512)"
    )

    args = parser.parse_args()

    # Create output directory
    output_dir = Path(args.output_dir)
    output_dir.mkdir(parents=True, exist_ok=True)

    print(f"Generating {args.count} test images...")
    print(f"Output directory: {output_dir}")
    print(f"Image size: {args.height}x{args.width}")
    print()

    # Generate various types of images
    image_count = 0

    # Gradient images
    for i in range(min(3, args.count - image_count)):
        filename = output_dir / f"gradient_{i:03d}.pgm"
        create_gradient_image(args.height, args.width, str(filename))
        image_count += 1

    # Checkerboard images
    for i in range(min(3, args.count - image_count)):
        square_size = (i + 1) * 32
        filename = output_dir / f"checkerboard_{i:03d}.pgm"
        create_checkerboard_image(
            args.height, args.width, square_size, str(filename)
        )
        image_count += 1

    # Circle images
    for i in range(min(3, args.count - image_count)):
        num_circles = (i + 1) * 5
        filename = output_dir / f"circles_{i:03d}.pgm"
        create_circles_image(args.height, args.width, num_circles, str(filename))
        image_count += 1

    # Line images
    for i in range(min(3, args.count - image_count)):
        num_lines = (i + 1) * 8
        filename = output_dir / f"lines_{i:03d}.pgm"
        create_lines_image(args.height, args.width, num_lines, str(filename))
        image_count += 1

    # Sine wave images
    for i in range(min(3, args.count - image_count)):
        frequency = (i + 1) * 0.05
        filename = output_dir / f"sine_wave_{i:03d}.pgm"
        create_sine_wave_image(args.height, args.width, frequency, str(filename))
        image_count += 1

    # Random noise images
    for i in range(min(3, args.count - image_count)):
        filename = output_dir / f"random_{i:03d}.pgm"
        create_random_image(args.height, args.width, str(filename))
        image_count += 1

    # Shapes images
    for i in range(min(2, args.count - image_count)):
        filename = output_dir / f"shapes_{i:03d}.pgm"
        create_shapes_image(args.height, args.width, str(filename))
        image_count += 1

    # Fill remaining with mixed patterns
    while image_count < args.count:
        pattern_type = image_count % 6
        filename = output_dir / f"pattern_{image_count:03d}.pgm"

        if pattern_type == 0:
            create_gradient_image(args.height, args.width, str(filename))
        elif pattern_type == 1:
            create_checkerboard_image(
                args.height, args.width, 64, str(filename)
            )
        elif pattern_type == 2:
            create_circles_image(args.height, args.width, 10, str(filename))
        elif pattern_type == 3:
            create_lines_image(args.height, args.width, 16, str(filename))
        elif pattern_type == 4:
            create_random_image(args.height, args.width, str(filename))
        else:
            create_sine_wave_image(args.height, args.width, 0.1, str(filename))

        image_count += 1

    print()
    print(f"Successfully generated {image_count} images in {output_dir}")
    print(
        f"Total size: approximately {image_count * args.height * args.width / (1024*1024):.1f} MB"
    )


if __name__ == "__main__":
    main()
