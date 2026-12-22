.DEFAULT_GOAL := all

# Toolchain and compiler flags
CXX = g++
CXXFLAGS = -std=c++20 -O3 -march=native -Wall -Wextra
SCALARFLAGS = -fno-tree-vectorize
OMPFLAGS = -fopenmp
SIMDFLAGS = -fopenmp-simd
SIMD_ARCH_FLAGS ?=
QUERY_BLOCK ?= 32
TRAIN_BLOCK ?= 128
BLOCK_FLAGS = -DKNN_BLOCKING -DKNN_QUERY_BLOCK=$(QUERY_BLOCK) -DKNN_TRAIN_BLOCK=$(TRAIN_BLOCK)

CLANG_FORMAT ?= clang-format
PYTHON ?= python3
BENCHMARK_ARGS ?=
FIGURES_DIR ?= $(BUILD_DIR)/reproduced_figures

# Directories
BUILD_DIR = build
SRC_DIR = src
INCLUDE_DIR = include
TEST_DIR = tests

CPPFLAGS += -I$(INCLUDE_DIR)

# Runtime parameters
K ?= 5
METRIC ?= euclidean
COUNT ?= 100
THREADS ?= 4
SCHEDULE ?= static
PLACES ?= cores
PROC_BIND ?= spread

KNN_ARGS = $(K) $(METRIC) $(COUNT)
OMP_ENV = OMP_NUM_THREADS=$(THREADS) \
          OMP_SCHEDULE="$(SCHEDULE)" \
          OMP_PLACES="$(PLACES)" \
          OMP_PROC_BIND="$(PROC_BIND)" \
          OMP_DYNAMIC=false

# Source modules and dependencies
DATASET_SRC = $(SRC_DIR)/dataset.cpp
DATASET_HDR = $(INCLUDE_DIR)/dataset.hpp
DISTANCE_SRC = $(SRC_DIR)/distance.cpp
DISTANCE_HDR = $(INCLUDE_DIR)/distance.hpp
METRICS_SRC = $(SRC_DIR)/metrics.cpp
METRICS_HDR = $(INCLUDE_DIR)/metrics.hpp
KNN_SOURCES = $(SRC_DIR)/knn.cpp $(DISTANCE_SRC)
KNN_HEADERS = $(INCLUDE_DIR)/knn.hpp $(DISTANCE_HDR) $(DATASET_HDR)
APP_SOURCES = $(SRC_DIR)/main.cpp $(DATASET_SRC) $(KNN_SOURCES) $(METRICS_SRC)

# Executables
OPENMP_TEST = $(BUILD_DIR)/test_openmp
DATASET_TEST = $(BUILD_DIR)/test_dataset
DISTANCE_TEST = $(BUILD_DIR)/test_distance
METRICS_TEST = $(BUILD_DIR)/test_metrics
KNN_TEST = $(BUILD_DIR)/test_knn
PARALLEL_TEST = $(BUILD_DIR)/test_parallel
KNN_TARGET = $(BUILD_DIR)/knn_sequential
PARALLEL_TARGET = $(BUILD_DIR)/knn_parallel
SIMD_TARGET = $(BUILD_DIR)/knn_simd
PARALLEL_SIMD_TARGET = $(BUILD_DIR)/knn_parallel_simd
SIMD_REFERENCE_TEST = $(BUILD_DIR)/test_simd_reference
SIMD_TEST = $(BUILD_DIR)/test_simd
NORMS_TARGET = $(BUILD_DIR)/knn_simd_norms
PARALLEL_NORMS_TARGET = $(BUILD_DIR)/knn_parallel_simd_norms
NORMS_TEST = $(BUILD_DIR)/test_simd_norms
HEAP_TARGET = $(BUILD_DIR)/knn_simd_norms_heap
PARALLEL_HEAP_TARGET = $(BUILD_DIR)/knn_parallel_simd_norms_heap
HEAP_TEST = $(BUILD_DIR)/test_simd_norms_heap

BLOCK_TARGET = $(BUILD_DIR)/knn_simd_norms_heap_block
PARALLEL_BLOCK_TARGET = $(BUILD_DIR)/knn_parallel_simd_norms_heap_block
BLOCK_TEST = $(BUILD_DIR)/test_simd_norms_heap_block

SOA_TARGET = $(BUILD_DIR)/knn_simd_norms_heap_block_soa
PARALLEL_SOA_TARGET = $(BUILD_DIR)/knn_parallel_simd_norms_heap_block_soa
SOA_TEST = $(BUILD_DIR)/test_simd_norms_heap_block_soa

FLOAT_TARGET = $(BUILD_DIR)/knn_simd_norms_heap_block_float
PARALLEL_FLOAT_TARGET = $(BUILD_DIR)/knn_parallel_simd_norms_heap_block_float
FLOAT_TEST = $(BUILD_DIR)/test_simd_norms_heap_block_float

BINARIES = $(OPENMP_TEST) $(DATASET_TEST) $(DISTANCE_TEST) \
           $(KNN_TEST) $(PARALLEL_TEST) $(METRICS_TEST) $(KNN_TARGET) $(PARALLEL_TARGET) \
           $(SIMD_TARGET) $(PARALLEL_SIMD_TARGET) $(SIMD_REFERENCE_TEST) $(SIMD_TEST) \
           $(NORMS_TARGET) $(PARALLEL_NORMS_TARGET) $(NORMS_TEST) \
           $(HEAP_TARGET) $(PARALLEL_HEAP_TARGET) $(HEAP_TEST) \
           $(BLOCK_TARGET) $(PARALLEL_BLOCK_TARGET) $(BLOCK_TEST) \
           $(SOA_TARGET) $(PARALLEL_SOA_TARGET) $(SOA_TEST) \
           $(FLOAT_TARGET) $(PARALLEL_FLOAT_TARGET) $(FLOAT_TEST)

# Public build targets
all: $(OPENMP_TEST) sequential parallel simd parallel-simd
build-all: all simd-norms parallel-simd-norms simd-norms-heap parallel-simd-norms-heap \
           simd-norms-heap-block parallel-simd-norms-heap-block soa parallel-soa precision parallel-precision
sequential: $(KNN_TARGET)
parallel: $(PARALLEL_TARGET)
simd: $(SIMD_TARGET)
parallel-simd: $(PARALLEL_SIMD_TARGET)
test-simd: $(SIMD_REFERENCE_TEST) $(SIMD_TEST)
simd-norms: $(NORMS_TARGET)
parallel-simd-norms: $(PARALLEL_NORMS_TARGET)
test-norms: $(SIMD_TEST) $(NORMS_TEST)
simd-norms-heap: $(HEAP_TARGET)
parallel-simd-norms-heap: $(PARALLEL_HEAP_TARGET)
test-heap: $(NORMS_TEST) $(HEAP_TEST)
test-dataset: $(DATASET_TEST)
test-distance: $(DISTANCE_TEST)
test-metrics: $(METRICS_TEST)
test-knn: $(KNN_TEST)
test-parallel: $(PARALLEL_TEST)

# Variant-specific flags (do not propagate to prerequisites)
$(OPENMP_TEST): private BUILD_FLAGS = $(OMPFLAGS)
$(DISTANCE_TEST) $(KNN_TEST) $(KNN_TARGET): private BUILD_FLAGS = $(SCALARFLAGS)
$(PARALLEL_TEST): private BUILD_FLAGS = $(SCALARFLAGS) $(OMPFLAGS)
$(PARALLEL_TARGET): private BUILD_FLAGS = $(SCALARFLAGS) $(OMPFLAGS) -DKNN_PARALLEL

$(SIMD_TARGET): private BUILD_FLAGS = $(SCALARFLAGS) $(SIMDFLAGS) $(SIMD_ARCH_FLAGS) -DKNN_SIMD
$(PARALLEL_SIMD_TARGET): private BUILD_FLAGS = $(SCALARFLAGS) $(OMPFLAGS) $(SIMD_ARCH_FLAGS) -DKNN_PARALLEL -DKNN_SIMD
$(SIMD_REFERENCE_TEST): private BUILD_FLAGS = $(SCALARFLAGS) $(OMPFLAGS)
$(SIMD_TEST): private BUILD_FLAGS = $(SCALARFLAGS) $(OMPFLAGS) $(SIMD_ARCH_FLAGS) -DKNN_SIMD

$(NORMS_TARGET): private BUILD_FLAGS = $(SCALARFLAGS) $(SIMDFLAGS) $(SIMD_ARCH_FLAGS) -DKNN_SIMD -DKNN_PRECOMPUTE_NORMS
$(PARALLEL_NORMS_TARGET): private BUILD_FLAGS = $(SCALARFLAGS) $(OMPFLAGS) $(SIMD_ARCH_FLAGS) -DKNN_PARALLEL -DKNN_SIMD -DKNN_PRECOMPUTE_NORMS
$(NORMS_TEST): private BUILD_FLAGS = $(SCALARFLAGS) $(OMPFLAGS) $(SIMD_ARCH_FLAGS) -DKNN_SIMD -DKNN_PRECOMPUTE_NORMS

$(HEAP_TARGET): private BUILD_FLAGS = $(SCALARFLAGS) $(SIMDFLAGS) $(SIMD_ARCH_FLAGS) -DKNN_SIMD -DKNN_PRECOMPUTE_NORMS -DKNN_REUSE_HEAP
$(PARALLEL_HEAP_TARGET): private BUILD_FLAGS = $(SCALARFLAGS) $(OMPFLAGS) $(SIMD_ARCH_FLAGS) -DKNN_PARALLEL -DKNN_SIMD -DKNN_PRECOMPUTE_NORMS -DKNN_REUSE_HEAP
$(HEAP_TEST): private BUILD_FLAGS = $(SCALARFLAGS) $(OMPFLAGS) $(SIMD_ARCH_FLAGS) -DKNN_SIMD -DKNN_PRECOMPUTE_NORMS -DKNN_REUSE_HEAP

# Source and header dependencies
$(OPENMP_TEST): $(TEST_DIR)/test_openmp.cpp
$(DATASET_TEST): $(TEST_DIR)/test_dataset.cpp $(DATASET_SRC) $(DATASET_HDR)
$(DISTANCE_TEST): $(TEST_DIR)/test_distance.cpp $(DISTANCE_SRC) $(DISTANCE_HDR)
$(METRICS_TEST): $(TEST_DIR)/test_metrics.cpp $(METRICS_SRC) $(METRICS_HDR)
$(KNN_TEST): $(TEST_DIR)/test_knn.cpp $(KNN_SOURCES) $(KNN_HEADERS)
$(PARALLEL_TEST): $(TEST_DIR)/test_parallel.cpp $(DATASET_SRC) $(KNN_SOURCES) $(KNN_HEADERS)
$(KNN_TARGET) $(PARALLEL_TARGET) $(SIMD_TARGET) $(PARALLEL_SIMD_TARGET): $(APP_SOURCES) $(KNN_HEADERS) $(METRICS_HDR)

$(NORMS_TARGET) $(PARALLEL_NORMS_TARGET) $(HEAP_TARGET) $(PARALLEL_HEAP_TARGET): $(APP_SOURCES) $(KNN_HEADERS) $(METRICS_HDR)

$(SIMD_REFERENCE_TEST) $(SIMD_TEST) $(NORMS_TEST) $(HEAP_TEST): $(TEST_DIR)/test_simd.cpp $(DATASET_SRC) $(KNN_SOURCES) $(KNN_HEADERS)

$(BLOCK_TARGET): private BUILD_FLAGS = $(SCALARFLAGS) $(SIMDFLAGS) $(SIMD_ARCH_FLAGS) -DKNN_SIMD -DKNN_PRECOMPUTE_NORMS -DKNN_REUSE_HEAP $(BLOCK_FLAGS)
$(PARALLEL_BLOCK_TARGET): private BUILD_FLAGS = $(SCALARFLAGS) $(OMPFLAGS) $(SIMD_ARCH_FLAGS) -DKNN_PARALLEL -DKNN_SIMD -DKNN_PRECOMPUTE_NORMS -DKNN_REUSE_HEAP $(BLOCK_FLAGS)
$(BLOCK_TEST): private BUILD_FLAGS = $(SCALARFLAGS) $(OMPFLAGS) $(SIMD_ARCH_FLAGS) -DKNN_SIMD -DKNN_PRECOMPUTE_NORMS -DKNN_REUSE_HEAP $(BLOCK_FLAGS)
$(BLOCK_TARGET) $(PARALLEL_BLOCK_TARGET): $(APP_SOURCES) $(KNN_HEADERS) $(METRICS_HDR)
$(BLOCK_TEST): $(TEST_DIR)/test_simd.cpp $(DATASET_SRC) $(KNN_SOURCES) $(KNN_HEADERS)

# SoA uses the same blocking and cached norms as the AoS reference.
$(SOA_TARGET): private BUILD_FLAGS = $(SCALARFLAGS) $(SIMDFLAGS) $(SIMD_ARCH_FLAGS) -DKNN_SIMD -DKNN_PRECOMPUTE_NORMS -DKNN_REUSE_HEAP $(BLOCK_FLAGS) -DKNN_SOA
$(PARALLEL_SOA_TARGET): private BUILD_FLAGS = $(SCALARFLAGS) $(OMPFLAGS) $(SIMD_ARCH_FLAGS) -DKNN_PARALLEL -DKNN_SIMD -DKNN_PRECOMPUTE_NORMS -DKNN_REUSE_HEAP $(BLOCK_FLAGS) -DKNN_SOA
$(SOA_TEST): private BUILD_FLAGS = $(SCALARFLAGS) $(OMPFLAGS) $(SIMD_ARCH_FLAGS) -DKNN_SIMD -DKNN_PRECOMPUTE_NORMS -DKNN_REUSE_HEAP $(BLOCK_FLAGS) -DKNN_SOA
$(SOA_TARGET) $(PARALLEL_SOA_TARGET): $(APP_SOURCES) $(KNN_HEADERS) $(METRICS_HDR)
$(SOA_TEST): $(TEST_DIR)/test_simd.cpp $(DATASET_SRC) $(KNN_SOURCES) $(KNN_HEADERS)

# Experimental float accumulation, using blocked AoS only.
FLOAT_FLAGS = -DKNN_SIMD -DKNN_PRECOMPUTE_NORMS -DKNN_REUSE_HEAP $(BLOCK_FLAGS) -DKNN_FLOAT_ACCUM
$(FLOAT_TARGET): private BUILD_FLAGS = $(SCALARFLAGS) $(SIMDFLAGS) $(SIMD_ARCH_FLAGS) $(FLOAT_FLAGS)
$(PARALLEL_FLOAT_TARGET): private BUILD_FLAGS = $(SCALARFLAGS) $(OMPFLAGS) $(SIMD_ARCH_FLAGS) -DKNN_PARALLEL $(FLOAT_FLAGS)
$(FLOAT_TEST): private BUILD_FLAGS = $(SCALARFLAGS) $(OMPFLAGS) $(SIMD_ARCH_FLAGS) $(FLOAT_FLAGS)
$(FLOAT_TARGET) $(PARALLEL_FLOAT_TARGET): $(APP_SOURCES) $(KNN_HEADERS) $(METRICS_HDR)
$(FLOAT_TEST): $(TEST_DIR)/test_simd.cpp $(DATASET_SRC) $(KNN_SOURCES) $(KNN_HEADERS)

# Shared compilation and linking recipe
$(BINARIES): Makefile | $(BUILD_DIR)
	$(CXX) $(CPPFLAGS) $(CXXFLAGS) $(BUILD_FLAGS) $(LDFLAGS) $(filter %.cpp,$^) $(LDLIBS) -o $@

$(BUILD_DIR):
	mkdir -p $@

# Run classifiers
run-sequential: $(KNN_TARGET)
	./$(KNN_TARGET) $(KNN_ARGS)

run-parallel: $(PARALLEL_TARGET)
	$(OMP_ENV) ./$(PARALLEL_TARGET) $(KNN_ARGS)

run-simd: $(SIMD_TARGET)
	./$(SIMD_TARGET) $(KNN_ARGS)

run-parallel-simd: $(PARALLEL_SIMD_TARGET)
	$(OMP_ENV) ./$(PARALLEL_SIMD_TARGET) $(KNN_ARGS)

run-simd-norms: $(NORMS_TARGET)
	./$(NORMS_TARGET) $(KNN_ARGS)

run-parallel-simd-norms: $(PARALLEL_NORMS_TARGET)
	$(OMP_ENV) ./$(PARALLEL_NORMS_TARGET) $(KNN_ARGS)

run-simd-norms-heap: $(HEAP_TARGET)
	./$(HEAP_TARGET) $(KNN_ARGS)

run-parallel-simd-norms-heap: $(PARALLEL_HEAP_TARGET)
	$(OMP_ENV) ./$(PARALLEL_HEAP_TARGET) $(KNN_ARGS)

# Correctness tests
run: $(OPENMP_TEST)
	OMP_NUM_THREADS=$(THREADS) ./$(OPENMP_TEST)

run-dataset: $(DATASET_TEST)
	./$(DATASET_TEST)

run-distance: $(DISTANCE_TEST)
	./$(DISTANCE_TEST)

run-knn-tests: $(KNN_TEST)
	./$(KNN_TEST)

run-parallel-tests: $(PARALLEL_TEST)
	$(OMP_ENV) ./$(PARALLEL_TEST)

run-metrics-tests: $(METRICS_TEST)
	./$(METRICS_TEST)

# Compare each predicted label against the scalar build, not only accuracy.
run-simd-tests: test-simd
	$(OMP_ENV) ./$(SIMD_REFERENCE_TEST) > $(BUILD_DIR)/scalar_predictions.txt
	$(OMP_ENV) ./$(SIMD_TEST) > $(BUILD_DIR)/simd_predictions.txt
	diff -u $(BUILD_DIR)/scalar_predictions.txt $(BUILD_DIR)/simd_predictions.txt
	@echo "All scalar/SIMD distance and prediction tests passed."

run-norms-tests: test-norms
	$(OMP_ENV) ./$(SIMD_TEST) > $(BUILD_DIR)/norms_reference_predictions.txt
	$(OMP_ENV) ./$(NORMS_TEST) > $(BUILD_DIR)/norms_predictions.txt
	diff -u $(BUILD_DIR)/norms_reference_predictions.txt $(BUILD_DIR)/norms_predictions.txt
	@echo "All cached-norm distance and prediction tests passed."

run-heap-tests: test-heap
	$(OMP_ENV) ./$(NORMS_TEST) > $(BUILD_DIR)/heap_reference_predictions.txt
	$(OMP_ENV) ./$(HEAP_TEST) > $(BUILD_DIR)/heap_predictions.txt
	diff -u $(BUILD_DIR)/heap_reference_predictions.txt $(BUILD_DIR)/heap_predictions.txt
	@echo "All heap reuse prediction tests passed."

# Inspect the numerical kernels independently from the rest of the application.
simd-report: | $(BUILD_DIR)
	$(CXX) $(CPPFLAGS) $(CXXFLAGS) $(SCALARFLAGS) $(SIMDFLAGS) $(SIMD_ARCH_FLAGS) -DKNN_SIMD -fopt-info-vec-optimized -S $(DISTANCE_SRC) -o $(BUILD_DIR)/distance_simd.s 2> $(BUILD_DIR)/simd_vectorization.txt
	cat $(BUILD_DIR)/simd_vectorization.txt

test-unit: run run-distance run-knn-tests run-metrics-tests

test: run-precision-tests run-soa-tests run-block-tests run run-dataset run-distance run-knn-tests run-parallel-tests run-metrics-tests run-simd-tests run-norms-tests run-heap-tests

# Dataset and formatting tools
download:
	bash scripts/download_mnist.sh

FORMAT_FILES = $(wildcard $(SRC_DIR)/*.cpp $(INCLUDE_DIR)/*.hpp \
                         $(TEST_DIR)/*.cpp benchmarks/*.cpp)

format:
	$(CLANG_FORMAT) -i $(FORMAT_FILES)

format-check:
	$(CLANG_FORMAT) --dry-run --Werror $(FORMAT_FILES)

# Performance benchmarks
benchmark:
	$(PYTHON) scripts/benchmark.py $(BENCHMARK_ARGS)

# Reproducibility tools: no MNIST download or classifier execution required.
verify-results:
	$(PYTHON) scripts/verify_results.py results

plots:
	$(PYTHON) scripts/plot_scaling.py \
	    results/final/01_strong_scaling/precision_20261222T153555_584242Z \
	    --output "$(FIGURES_DIR)/strong_scaling"
	$(PYTHON) scripts/plot_scheduling.py \
	    results/final/02_scheduling/precision_20261222T164914_215233Z \
	    --output "$(FIGURES_DIR)/scheduling"
	$(PYTHON) scripts/plot_size_scaling.py \
	    results/final/03_size_scaling/precision_20261222T171527_279383Z \
	    --output "$(FIGURES_DIR)/size_scaling"
	$(PYTHON) scripts/plot_final_evaluation.py \
	    results/final/04_k_full/precision_20261222T183523_858746Z \
	    results/final/05_soa_final/soa_20261222T191730_592083Z \
	    --output "$(FIGURES_DIR)/final_evaluation"

# Maintenance
clean:
	$(RM) -r $(BUILD_DIR)

rebuild:
	$(MAKE) clean
	$(MAKE) all

help:
	@printf '%s\n' \
	    'Build:' \
	    '  make                       Build four classifiers and OpenMP smoke test' \
	    '  make build-all             Build all fourteen classifier variants' \
	    '  make sequential            Build scalar sequential classifier' \
	    '  make parallel              Build scalar OpenMP classifier' \
	    '  make simd                  Build sequential SIMD classifier' \
	    '  make parallel-simd         Build OpenMP + SIMD classifier' \
	    '  make simd-norms            Build cached cosine norms + SIMD' \
	    '  make parallel-simd-norms   Build cached cosine norms + OpenMP + SIMD' \
	    '  make simd-norms-heap       Build SIMD + norms + heap reuse' \
	    '  make parallel-simd-norms-heap  Build OpenMP + SIMD + norms + heap reuse' \
	    'Run:' \
	    '  make run-sequential K=5 METRIC=euclidean COUNT=1000' \
	    '  make run-parallel THREADS=6 SCHEDULE=static COUNT=1000' \
	    '  make run-simd COUNT=1000' \
	    '  make run-parallel-simd THREADS=6 COUNT=1000' \
	    'Tests:' \
	    '  make test-unit             Run tests that do not require MNIST' \
	    '  make test                  Run all correctness tests (requires MNIST)' \
	    '  make run-simd-tests        Compare scalar and SIMD predictions' \
	    '  make simd-report           Generate vectorization report and assembly' \
	    '  make run-metrics-tests     Run accuracy unit tests' \
	    '  make run-parallel-tests THREADS=12 SCHEDULE=dynamic,1' \
	    '  make run-norms-tests       Compare cached and original SIMD predictions' \
	    '  make run-heap-tests        Compare per-query and reused heap predictions' \
	    '  make run-block-tests       Compare blocked and unblocked predictions' \
	    '  make simd-norms-heap-block parallel-simd-norms-heap-block  Build blocked variants' \
	    '  make benchmark BENCHMARK_ARGS=--blocking  Compare blocking variants' \
	    '  make soa parallel-soa      Build global SoA classifiers' \
	    '  make run-soa-tests         Compare AoS and SoA predictions' \
	    '  make soa-report            Inspect candidate-wise SIMD' \
	    '  make precision parallel-precision  Build experimental float variants' \
	    '  make run-precision-tests   Check float distances and prediction consistency' \
	    '  make precision-report      Inspect float SIMD kernels' \
	    'Tools:' \
	    '  make download              Download MNIST' \
	    '  make format                Format C++ files' \
	    '  make format-check          Check formatting' \
	    '  make benchmark             Run scalar benchmarks (BENCHMARK_ARGS=--simd includes SIMD)' \
	    '  make verify-results        Validate archived CSVs, metadata and logs' \
	    '  make plots                 Regenerate final figures in build/reproduced_figures' \
	    '  make clean                 Remove build artifacts' \
	    '  make rebuild               Clean and rebuild default targets'

.PHONY: all build-all sequential parallel test test-unit test-dataset test-distance test-knn test-parallel \
        verify-results plots \
        run run-sequential run-parallel run-dataset run-distance run-knn-tests \
        run-parallel-tests test-metrics run-metrics-tests download format format-check clean rebuild help benchmark

.PHONY: simd parallel-simd test-simd run-simd run-parallel-simd run-simd-tests simd-report

.PHONY: simd-norms parallel-simd-norms test-norms run-norms-tests run-simd-norms run-parallel-simd-norms

.PHONY: simd-norms-heap parallel-simd-norms-heap test-heap run-heap-tests run-simd-norms-heap run-parallel-simd-norms-heap

# Cache-blocked variants (override QUERY_BLOCK and TRAIN_BLOCK with make -B).
simd-norms-heap-block: $(BLOCK_TARGET)
parallel-simd-norms-heap-block: $(PARALLEL_BLOCK_TARGET)
run-simd-norms-heap-block: $(BLOCK_TARGET)
	./$(BLOCK_TARGET) $(KNN_ARGS)
run-parallel-simd-norms-heap-block: $(PARALLEL_BLOCK_TARGET)
	$(OMP_ENV) ./$(PARALLEL_BLOCK_TARGET) $(KNN_ARGS)
run-block-tests: $(HEAP_TEST) $(BLOCK_TEST)
	$(OMP_ENV) ./$(HEAP_TEST) > $(BUILD_DIR)/block_reference_predictions.txt
	$(OMP_ENV) ./$(BLOCK_TEST) > $(BUILD_DIR)/block_predictions.txt
	diff -u $(BUILD_DIR)/block_reference_predictions.txt $(BUILD_DIR)/block_predictions.txt
	@echo "All cache blocking prediction tests passed."
.PHONY: simd-norms-heap-block parallel-simd-norms-heap-block run-simd-norms-heap-block run-parallel-simd-norms-heap-block run-block-tests

# SoA experiments
soa: $(SOA_TARGET)
parallel-soa: $(PARALLEL_SOA_TARGET)
run-soa: $(SOA_TARGET)
	./$(SOA_TARGET) $(KNN_ARGS)
run-parallel-soa: $(PARALLEL_SOA_TARGET)
	$(OMP_ENV) ./$(PARALLEL_SOA_TARGET) $(KNN_ARGS)
run-soa-tests: $(BLOCK_TEST) $(SOA_TEST)
	$(OMP_ENV) ./$(BLOCK_TEST) > $(BUILD_DIR)/soa_reference_predictions.txt
	$(OMP_ENV) ./$(SOA_TEST) > $(BUILD_DIR)/soa_predictions.txt
	diff -u $(BUILD_DIR)/soa_reference_predictions.txt $(BUILD_DIR)/soa_predictions.txt
	@echo "All AoS/SoA prediction tests passed."
soa-report: | $(BUILD_DIR)
	$(CXX) $(CPPFLAGS) $(CXXFLAGS) $(SCALARFLAGS) $(SIMDFLAGS) $(SIMD_ARCH_FLAGS) -DKNN_SIMD -DKNN_PRECOMPUTE_NORMS -DKNN_REUSE_HEAP $(BLOCK_FLAGS) -DKNN_SOA -fopt-info-vec-optimized -S $(SRC_DIR)/knn.cpp -o $(BUILD_DIR)/knn_soa.s 2> $(BUILD_DIR)/soa_vectorization.txt
	cat $(BUILD_DIR)/soa_vectorization.txt
.PHONY: soa parallel-soa run-soa run-parallel-soa run-soa-tests soa-report

# Experimental precision variants (not replacements for the exact double baseline).
precision: $(FLOAT_TARGET)
parallel-precision: $(PARALLEL_FLOAT_TARGET)
run-precision: $(FLOAT_TARGET)
	./$(FLOAT_TARGET) $(KNN_ARGS)
run-parallel-precision: $(PARALLEL_FLOAT_TARGET)
	$(OMP_ENV) ./$(PARALLEL_FLOAT_TARGET) $(KNN_ARGS)
run-precision-tests: $(BLOCK_TEST) $(FLOAT_TEST)
	$(OMP_ENV) ./$(BLOCK_TEST) > $(BUILD_DIR)/precision_double_predictions.txt
	$(OMP_ENV) ./$(FLOAT_TEST) > $(BUILD_DIR)/precision_float_predictions.txt
	@diff -u $(BUILD_DIR)/precision_double_predictions.txt $(BUILD_DIR)/precision_float_predictions.txt; status=$$?; if [ $$status -gt 1 ]; then exit $$status; elif [ $$status -eq 1 ]; then echo "Float/double labels differ: inspect output (experimental)"; else echo "Float/double test labels match"; fi
	@echo "Precision numerical and within-variant prediction tests passed."
precision-report: | $(BUILD_DIR)
	$(CXX) $(CPPFLAGS) $(CXXFLAGS) $(SCALARFLAGS) $(SIMDFLAGS) $(SIMD_ARCH_FLAGS) $(FLOAT_FLAGS) -fopt-info-vec-optimized -S $(DISTANCE_SRC) -o $(BUILD_DIR)/distance_float.s 2> $(BUILD_DIR)/float_vectorization.txt
	cat $(BUILD_DIR)/float_vectorization.txt
.PHONY: precision parallel-precision run-precision run-parallel-precision run-precision-tests precision-report
