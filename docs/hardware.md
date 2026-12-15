# Experimental Hardware

## CPU

- Model: AMD Ryzen 5 7600X
- Architecture: Zen 4 (x86_64)
- Physical cores: 6
- Logical threads: 12
- SMT: Enabled
- NUMA nodes: 1

## Cache

- L1 Data: 32 KiB per core
- L1 Instruction: 32 KiB per core
- L2: 1 MiB per core
- L3: 32 MiB shared

## Instruction Sets

- SSE / SSE2
- AVX / AVX2 / AVX-512
- FMA

## Memory

- WSL-visible RAM: approximately 15 GiB
- WSL swap: 4 GiB

## Software

- Host OS: Windows 11
- Guest OS: Ubuntu 24.04.5 LTS (Noble Numbat)
- Environment: Windows Subsystem for Linux 2
- Hypervisor: Microsoft Hyper-V
- Kernel: 6.18.58.1-microsoft-standard-WSL2
- Compiler: GCC 13.3.0 (Ubuntu 13.3.0-6ubuntu2~24.04.2)
- GNU Make: 4.3
- Python: 3.12.3
- Clang-Format: 18.1.3
- Git: 2.43.0
- GCC native architecture and tuning: znver4
- Language standard: C++20

## Experimental Environment

All official performance benchmarks are performed
on the same physical machine using WSL2.

The Linux guest exposes 6 cores and 12 logical
processors, including AVX2, AVX-512 and FMA.

Results obtained under native Linux are not mixed
with results obtained under WSL2.

Virtualization and host operating system activity
may influence performance measurements.
