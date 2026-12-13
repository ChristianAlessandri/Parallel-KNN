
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

# Distance module
DISTANCE_TEST = $(BUILD_DIR)/test_distance

# Disable automatic vectorization
SCALARFLAGS = -fno-tree-vectorize

$(DISTANCE_TEST): $(TEST_DIR)/test_distance.cpp \
                 $(SRC_DIR)/distance.cpp \
                 $(INCLUDE_DIR)/distance.hpp \
                 Makefile | $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) $(SCALARFLAGS) -I$(INCLUDE_DIR) \
		$(TEST_DIR)/test_distance.cpp \
		$(SRC_DIR)/distance.cpp \
		-o $(DISTANCE_TEST)

# Compile distance tests
test-distance: $(DISTANCE_TEST)

# Execute distance tests
run-distance: $(DISTANCE_TEST)
	./$(DISTANCE_TEST)

# Execute all tests
test: run run-dataset run-distance

.PHONY: test-distance run-distance test


# k-NN module
KNN_TARGET = $(BUILD_DIR)/knn_sequential
KNN_TEST = $(BUILD_DIR)/test_knn

KNN_SOURCES = $(SRC_DIR)/knn.cpp \
              $(SRC_DIR)/distance.cpp

KNN_HEADERS = $(INCLUDE_DIR)/knn.hpp \
              $(INCLUDE_DIR)/distance.hpp \
              $(INCLUDE_DIR)/dataset.hpp

# Runtime parameters
K ?= 5
METRIC ?= euclidean
COUNT ?= 100

# Build sequential classifier
$(KNN_TARGET): $(SRC_DIR)/main.cpp \
               $(SRC_DIR)/dataset.cpp \
               $(KNN_SOURCES) \
               $(KNN_HEADERS) \
               Makefile | $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) $(SCALARFLAGS) -I$(INCLUDE_DIR) \
		$(SRC_DIR)/main.cpp \
		$(SRC_DIR)/dataset.cpp \
		$(KNN_SOURCES) \
		-o $(KNN_TARGET)

# Build k-NN unit tests
$(KNN_TEST): $(TEST_DIR)/test_knn.cpp \
             $(KNN_SOURCES) \
             $(KNN_HEADERS) \
             Makefile | $(BUILD_DIR)
	$(CXX) $(CXXFLAGS) $(SCALARFLAGS) -I$(INCLUDE_DIR) \
		$(TEST_DIR)/test_knn.cpp \
		$(KNN_SOURCES) \
		-o $(KNN_TEST)

# Sequential version
sequential: $(KNN_TARGET)

# Build and execute classifier
run-sequential: $(KNN_TARGET)
	./$(KNN_TARGET) $(K) $(METRIC) $(COUNT)

# Build unit tests
test-knn: $(KNN_TEST)

# Execute unit tests
run-knn-tests: $(KNN_TEST)
	./$(KNN_TEST)

# Extend existing targets
all: $(KNN_TARGET)
test: run-knn-tests

.PHONY: sequential run-sequential test-knn run-knn-tests
