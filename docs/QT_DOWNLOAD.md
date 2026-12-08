# BAAD Control for Windows x64

Extract the ZIP and open `BAAD_Software_Control_UI.exe`. Keep the DLLs and `platforms` directory next to the executable. Connect the ZCU102 PS UART, refresh the COM port list and select the board port at 115200 baud, 8N1. Choose a writable recording directory when prompted. The application pairs with hardware and firmware build `26091301`, protocol `2`.

The [BAAD application source](https://github.com/soroushjaved/BAAD/tree/main/BAAD_Software_Control_UI) is available under the included MIT license. The application dynamically links Qt Base 6.11.1. Qt and the LLVM-MinGW runtime retain their own terms in `licenses/`. Users may replace the Qt libraries and plugins with compatible builds.

The corresponding [Qt Base 6.11.1 source archive](https://download.qt.io/official_releases/qt/6.11/6.11.1/submodules/qtbase-everywhere-src-6.11.1.tar.xz) is available upstream and on the [GitHub release](https://github.com/soroushjaved/BAAD/releases/tag/board-26091301). The Qt libraries and runtime files came from the installed tool distributions. `package-manifest.json` records their hashes.
