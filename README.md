# BAAD — Bandwidth-Aware Adaptive Decimation

An FPGA and software research implementation of real-time bandwidth-aware adaptive decimation on the AMD Zynq UltraScale+ ZCU102. The system estimates occupied bandwidth and selects a CIC decimation rate, with firmware and a Qt desktop application for control, telemetry, and bounded sample capture.

## Windows downloads

1. Put the [ZCU102 FPGA/Vitis ZIP](https://github.com/soroushjaved/BAAD/releases/download/board-26091301/BAAD-ZCU102-26091301-FPGA-Vitis.zip) and [Setup-BAAD-Vitis.bat](https://github.com/soroushjaved/BAAD/releases/download/board-26091301/Setup-BAAD-Vitis.bat) in the same directory. Run the batch file with Vitis 2025.2 installed. It unpacks the files and opens the prepared workspace. Select **BAAD ZCU102 JTAG** and click **Run** to program the board. See the [setup and rebuild instructions](docs/ZCU102_DOWNLOAD.md).
2. Extract [BAAD Control for Windows x64](https://github.com/soroushjaved/BAAD/releases/download/board-26091301/BAAD-Control-Windows-x64.zip) and open `BAAD_Software_Control_UI.exe`. Select the ZCU102 PS UART COM port at **115200 baud, 8N1**. The expected hardware and firmware build is **26091301**, protocol **2**. See the [Qt application instructions](docs/QT_DOWNLOAD.md).

The [release page](https://github.com/soroushjaved/BAAD/releases/tag/board-26091301) includes SHA-256 checksums and the corresponding Qt Base source.

## System

The processing chain combines generated multitone input, a fixed 129-tap DDC FIR, an FFT-based bandwidth estimator, adaptive rate control, and a three-stage CIC decimator. The board configuration supports decimation factors **1, 2, 4, 8, and 16**, nominal processing at **62 MHz**, a **10 MHz** LO, and **115200-baud UART** control. Capture supports 256–8192 complex samples from the PSD input or CIC output.

The controller applies a strict guard when reducing decimation, hysteresis when increasing it, and a fallback when estimates become stale. MATLAB tools characterize response, numerical behavior, and captured data.

## Repository layout

| Path | Contents |
| --- | --- |
| `BAAD/BAAD_V1.srcs/sources_1/new/` | Authored RTL |
| `BAAD/BAAD_V1.srcs/sim_1/new/`, `BAAD/tests/` | Legacy and focused RTL testbenches |
| `BAAD/BAAD_V1.ip_user_files/mem_init_files/` | Required FIR coefficients and Hann ROM |
| `BAAD/scripts/` | Vivado/Vitis builds, regression, report review, artifact verification |
| `BAAD/baad_serial_firmware/` | Board firmware and host-based firmware tests |
| `BAAD/baad_software_v2/src/lscript.ld` | Linker configuration used by the firmware build |
| `BAAD/common/` | Shared firmware/host protocol |
| `BAAD_Software_Control_UI/` | Qt C++ control app and protocol/decoder tests |
| `BAAD/analysis/` | MATLAB analysis and capture decoders |
| `Filter_Designs/Low_Pass_DDC/` | FIR design scripts and coefficients |
| `MATLAB_Implementation/`, `MATLAB_Artifiacts/` | Reference simulation and ROM generator |
| `BAAD/docs/`, `docs/` | Build, protocol usage, test, and repository documentation |

The established source paths are retained because the build scripts depend on them. Generated Vivado projects are recreated from Tcl; historical project copies, caches, binaries, local release bundles, drivers, research drafts, and recorded ILA/session data are excluded.

## Prerequisites

- Windows with PowerShell for the supplied orchestration scripts.
- AMD Vivado and Vitis **2025.2**, ZCU102 board definitions, and required vendor IP access.
- Qt **6.11.1**, LLVM-MinGW, CMake, and Ninja for the host app.
- MATLAB **R2021a** for the core analysis. Original filter-design/reference scripts may require additional MATLAB toolboxes.
- ZCU102 with JTAG and UART access for physical acceptance tests.

Tool defaults reflect the original workstation. Override script parameters for your installation; see [fresh-clone setup](docs/GETTING_STARTED.md).

## Build and test

From the repository root in PowerShell:

```powershell
# Host-based firmware regression and Qt application build/tests
./BAAD/scripts/test_firmware.ps1
./BAAD/scripts/build_host.ps1

# RTL regression (choose a fresh output tag)
& 'D:/Xilinx_2025.2/2025.2/Vivado/bin/vivado.bat' -mode batch -notrace -source BAAD/scripts/run_unit_tests.tcl -tclargs github

# Recreate the integrated Vivado project without implementation
& 'D:/Xilinx_2025.2/2025.2/Vivado/bin/vivado.bat' -mode batch -notrace -source BAAD/scripts/build_release_hw.tcl -tclargs project_only
```

For a full hardware/firmware build, use [GETTING_STARTED.md](docs/GETTING_STARTED.md) and [build/resume instructions](BAAD/docs/BUILD_AND_RESUME.md). The build refuses to overwrite an existing release project: inspect and resume it before rerunning. Outputs belong in ignored build directories.

## ZCU102 validation results

Three physical-board test sessions used internally generated multitone inputs at a nominal 62 MHz. Of 2,868 logged summaries, all **2,661 eligible steady-state records** reported the expected decimation factor. Eligibility required a valid record at least one second after a positive DDS configuration acknowledgment and before the next acknowledgment.

| Configured span (MHz) | Mean estimated span (MHz) | Eligible records | Decimation factor | Output cadence (MS/s) |
| ---: | ---: | ---: | ---: | ---: |
| 2 | 1.9980 | 486 | 16 | 3.875 |
| 4 | 3.9992 | 693 | 8 | 7.750 |
| 8 | 8.0527 | 456 | 4 | 15.500 |
| 16 | 16.0449 | 621 | 2 | 31.000 |
| 20 | 20.0410 | 405 | 2 | 31.000 |

The maximum absolute mean span error was **0.659%**. Fifteen pre-CIC and fifteen post-CIC bursts gave **122,880 complex samples** and verified the cadence above from sample spacing. The control tests exercised bidirectional adaptation, hysteresis, fallback and recovery. ILA traces showed **one clock cycle (16.13 ns)** from the qualifying estimate to the controller command in the two observed switching directions. This interval excludes FFT acquisition, rate commitment and CIC settling.

| Post-route metric | Isolated BAAD chain | Complete board design |
| --- | ---: | ---: |
| LUTs | 7,384 | 20,876 |
| Flip-flops | 15,168 | 36,002 |
| DSP blocks | 153 | 152 |
| 62 MHz setup slack | +7.892 ns | +8.558 ns |
| Global worst setup slack | +7.892 ns | +1.567 ns |
| Estimated on-chip power | — | 3.714 W |

The full board includes the processing system interfaces, DMA, capture and debug logic. The power value is a Vivado estimate. Nine RTL testbenches passed, including **60,010** independent CIC convolution comparisons. A separate same-module synthesis comparison found **16.5–23.9%** more LUTs for the runtime CIC than for the fixed filtered modes. The measured scope is the on-chip multitone path and sample cadence. RF front-end performance, sustained UART throughput, and power consumption were outside those tests.

See the [board runbook](BAAD/docs/BOARD_TEST_RUNBOOK.md), [results matrix](BAAD/docs/RESULTS_TEST_MATRIX.md), [capture analysis](BAAD/analysis/README.md), and [fixed CIC synthesis comparison](BAAD/docs/FIXED_CIC_COMPARISON.md).

## Contributing and licensing

See [CONTRIBUTING.md](CONTRIBUTING.md) for source and validation conventions. The original BAAD project code is licensed under the [MIT License](LICENSE). See [third-party notices](docs/THIRD_PARTY_NOTICES.md) for the included AMD linker script; vendor tools, IP, Qt, and other third-party components retain their respective license terms.
