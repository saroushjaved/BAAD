# BAAD — Bandwidth-Aware Adaptive Decimation

An FPGA and software research implementation of real-time bandwidth-aware adaptive decimation on the AMD Zynq UltraScale+ ZCU102. The system estimates occupied bandwidth and selects a CIC decimation rate, with firmware and a Qt desktop application for control, telemetry, and bounded sample capture.

## Windows downloads

1. Put the [ZCU102 FPGA/Vitis ZIP](https://github.com/soroushjaved/BAAD/releases/download/board-26091301/BAAD-ZCU102-26091301-FPGA-Vitis.zip) and [Setup-BAAD-Vitis.bat](https://github.com/soroushjaved/BAAD/releases/download/board-26091301/Setup-BAAD-Vitis.bat) in the same directory. Run the batch file with Vitis 2025.2 installed. It unpacks the files and opens the prepared workspace. Select **BAAD ZCU102 JTAG** and click **Run** to program the board. See the [setup and rebuild instructions](docs/ZCU102_DOWNLOAD.md).
2. Extract [BAAD Control for Windows x64](https://github.com/soroushjaved/BAAD/releases/download/board-26091301/BAAD-Control-Windows-x64.zip) and open `BAAD_Software_Control_UI.exe`. Select the ZCU102 PS UART COM port at **115200 baud, 8N1**. The expected hardware and firmware build is **26091301**, protocol **2**. See the [Qt application instructions](docs/QT_DOWNLOAD.md).

The [release page](https://github.com/soroushjaved/BAAD/releases/tag/board-26091301) includes SHA-256 checksums and the corresponding Qt Base source.

## BAAD in operation

### Adaptive rate switching

The ZCU102 telemetry shows the decimation factor `M` stepping down as the input span widens and stepping back up as it narrows. The middle row shows hysteresis around the `M = 8` threshold. The bottom row shows fallback to unity when no active bins are detected and recovery when the signal returns. Time is measured at host receipt.

![Measured bandwidth and applied decimation factor over time during bidirectional switching, hysteresis, and fallback](docs/images/board_control.png)

### Input and output spectra

These spectra compare the full-rate I/Q signal entering the CIC with the decimated output at five input bandwidths. The selected factor is shown above each plot. Each trace averages three captured bursts.

![Five measured spectra comparing CIC input and output for 2, 4, 8, 16 and 20 MHz spans](docs/images/board_spectra.png)

### Clock-level controller timing

The on-chip logic analyzer shows the qualifying `estimate_valid` pulse one clock before `decision_valid` and the rate command in both switching directions. At 62 MHz, that interval is **16.13 ns**.

![ILA traces showing one clock cycle from qualifying bandwidth estimate to decimation command for both switching directions](docs/images/board_ila.png)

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

## Rebuild from source

[FPGA and Vitis source](BAAD/) includes the RTL, filter coefficients, firmware, and project-generation scripts for Vivado/Vitis 2025.2. [Qt application source](BAAD_Software_Control_UI/) builds with Qt 6.11.1 and CMake. See the [build instructions](docs/GETTING_STARTED.md).

BAAD is distributed under the [MIT License](LICENSE). See [third-party notices](docs/THIRD_PARTY_NOTICES.md) for the AMD linker script and vendor components.
