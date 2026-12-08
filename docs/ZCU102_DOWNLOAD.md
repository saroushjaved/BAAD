# BAAD ZCU102 build 26091301

On Windows, put the FPGA/Vitis ZIP and `Setup-BAAD-Vitis.bat` in the same directory and run the batch file. Vitis 2025.2 must be installed. For a custom installation, set `BAAD_VITIS` to the full path to `vitis.bat` before running setup. The first setup builds a workspace under `%LOCALAPPDATA%\BAAD` and gives it a drive letter between `T:` and `Z:` to keep Vitis build paths short. Keep that drive available while using the workspace. Set `BAAD_WORKSPACE_ROOT` to choose a different workspace location. Setup uses the packaged programming files for the JTAG launch.

Power the ZCU102 in its JTAG boot configuration and connect JTAG and PS UART. Select **BAAD ZCU102 JTAG** and click **Run** when ready. The Qt application uses PS UART at 115200 baud, 8N1. The HELLO response should report hardware and firmware build **26091301**, protocol **2**. The `.ltx` file matches the packaged bitstream for ILA use in Vivado Hardware Manager.

To recreate the editable Vivado project, run this from the extracted directory using your Vivado 2025.2 installation.

~~~powershell
& 'C:/Xilinx/2025.2/Vivado/bin/vivado.bat' -mode batch -notrace -source source/BAAD/scripts/build_release_hw.tcl -tclargs project_only
~~~

The generated project is `source/BAAD/build/hardware_release/project/baad_release.xpr`. For a full implementation in a separate extracted copy, run the same command without `-tclargs project_only`, then pass the new XSA to `source/BAAD/scripts/build_firmware.ps1` with a new output directory. Use that build's matched programming files together.

For verification only after extraction, run `powershell.exe -NoProfile -File Setup-ZCU102.ps1 -VerifyOnly`. If setup fails, the error identifies the directory containing the first-run build log.

Use the hardware handoff and boot artifacts with licensed AMD Vivado/Vitis tools for the AMD ZCU102. The included MIT license covers BAAD source. AMD-generated components retain their [applicable AMD terms](https://www.amd.com/en/products/adaptive-socs-and-fpgas/intellectual-property/license.html). Source for the standard FSBL and PMU firmware is available in [AMD Embedded Software](https://github.com/Xilinx/embeddedsw/tree/xilinx_v2025.2/lib/sw_apps).
