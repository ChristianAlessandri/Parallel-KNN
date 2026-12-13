
# Compiler
CXX = g++

# Compiler flags
CXXFLAGS = -std=c++20 -O3 -march=native -Wall -Wextra
OMPFLAGS = -fopenmp

# Directories
BUILD_DIR = build
TEST_DIR = tests

# Executable
TARGET = $(BUILD_DIR)/test_openmp

# Source file
SRC = $(TEST_DIR)/test_openmp.cpp

# OpenMP threads
THREADS ?= 4

# Default target
all: $(TARGET)

# Compilation
$(TARGET): $(SRC) Makefile | $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) $(OMPFLAGS) $(SRC) -o $(TARGET)

# Create build directory
$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

# Compile and execute
run: $(TARGET)
	OMP_NUM_THREADS=$(THREADS) ./$(TARGET)

# Remove build artifacts
clean:
	rm -rf $(BUILD_DIR)

# Force recompilation
rebuild:
	$(MAKE) clean
	$(MAKE) all

.PHONY: all run clean rebuild

# Dataset module
INCLUDE_DIR = include
SRC_DIR = src

DATASET_TEST = $(BUILD_DIR)/test_dataset

$(DATASET_TEST): $(TEST_DIR)/test_dataset.cpp \
                $(SRC_DIR)/dataset.cpp \
                $(INCLUDE_DIR)/dataset.hpp \
                Makefile | $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) -I$(INCLUDE_DIR) \
		$(TEST_DIR)/test_dataset.cpp \
		$(SRC_DIR)/dataset.cpp \
		-o $(DATASET_TEST)

# Download MNIST
download:
	bash scripts/download_mnist.sh

# Compile dataset test
test-dataset: $(DATASET_TEST)

# Execute dataset test
run-dataset: $(DATASET_TEST)
	./$(DATASET_TEST)

.PHONY: download test-dataset run-dataset
