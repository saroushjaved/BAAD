# Fresh-clone setup

Run commands from the repository root. Supply paths matching your tool installation. Build dependencies are not vendored.

## Qt build

```powershell
./BAAD/scripts/build_host.ps1 -Qt 'C:/Qt/6.11.1/llvm-mingw_64' -Compiler 'C:/Qt/Tools/llvm-mingw1706_64' -CMake 'C:/Qt/Tools/CMake_64/bin/cmake.exe' -Ninja 'C:/Qt/Tools/Ninja/ninja.exe'
```

The host build compiles the app, executes tests, deploys dependencies, and checks startup with an offscreen smoke test.

## Hardware and firmware

```powershell
$vivado = 'D:/Xilinx_2025.2/2025.2/Vivado/bin/vivado.bat'
& $vivado -mode batch -notrace -source BAAD/scripts/build_release_hw.tcl
./BAAD/scripts/build_firmware.ps1 -Vitis 'D:/Xilinx_2025.2/2025.2/Vitis/bin/vitis.bat'
```

The hardware flow generates the block design from `main_bd.tcl`, applies `integrate_release.tcl`, and builds under `BAAD/build/hardware_release`. Build the firmware against that output XSA and check the timing, CDC, and DRC reports before programming.

To generate the editable Vivado project, append `-tclargs project_only` to the hardware build command. Use `resume_release_hw.tcl` to continue implementation in that project.

## Release artifacts

Workstation-only packaging helpers and private provenance records are excluded. Distribute independently reviewed release artifacts with a manifest containing file hashes, tool versions, source revision, and validation status. Do not include personal paths, internal notes, or raw sessions without reviewing them first.

To reproduce the Windows downloads for board build 26091301, supply its validated board package and the exact [Qt Base 6.11.1 source archive](https://download.qt.io/official_releases/qt/6.11/6.11.1/submodules/qtbase-everywhere-src-6.11.1.tar.xz). The output directory must be new.

~~~powershell
python BAAD/scripts/make_downloads.py --board-package path/to/BAAD_26091301_board_test --qt-source path/to/qtbase-everywhere-src-6.11.1.tar.xz --output release/downloads
~~~

See the [ZCU102 package instructions](ZCU102_DOWNLOAD.md) for JTAG programming.
