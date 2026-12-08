"""Package the verified 26091301 board release for Windows."""

import argparse
from hashlib import sha256
import json
from pathlib import Path
from shutil import copyfile
from zipfile import ZIP_DEFLATED, ZipFile

ROOT = Path(__file__).resolve().parents[2]
BUILD = "26091301"
FPGA = f"BAAD-ZCU102-{BUILD}-FPGA-Vitis"
QT = "BAAD-Control-Windows-x64"
QT_SOURCE = "qtbase-everywhere-src-6.11.1.tar.xz"
QT_SOURCE_SHA256 = "d9594a31228aa23ad6b531719a29b45f0f3989fe6c136d45767ea179f233c1ac"
SCRIPTS = ROOT / "BAAD/scripts"
SOURCE_SCRIPTS = {
    "build_firmware.ps1", "build_firmware_vitis.py", "build_release_hw.tcl",
    "main_bd.tcl", "integrate_release.tcl", "resume_release_hw.tcl",
    "export_release_artifacts.tcl", "postroute_checks.tcl",
}
FPGA_FILES = {
    "hardware/BAAD_BD_wrapper.bit", "hardware/BAAD_BD_wrapper.ltx",
    "hardware/BAAD_BD_wrapper.xsa", "firmware/baad_serial_firmware.elf",
    "firmware/zynqmp_fsbl.elf", "firmware/pmufw.elf",
}
QT_FILES = {
    "host/BAAD_Software_Control_UI.exe", "host/baad_host_tests.exe",
    "host/Qt6Core.dll", "host/Qt6Gui.dll", "host/Qt6Widgets.dll",
    "host/libc++.dll", "host/libunwind.dll", "host/qt.conf",
    "host/platforms/qwindows.dll", "host/platforms/qoffscreen.dll",
}


def digest(path):
    with path.open("rb") as stream:
        checksum = sha256()
        for chunk in iter(lambda: stream.read(1024 * 1024), b""):
            checksum.update(chunk)
        return checksum.hexdigest()


def is_build_input(name):
    source = "source/BAAD/"
    if not name.startswith(source):
        return False
    relative = name.removeprefix(source)
    return (
        (relative.startswith("BAAD_V1.srcs/sources_1/new/") and relative.endswith(".v"))
        or relative in {
            "BAAD_V1.ip_user_files/mem_init_files/hann_2048_q15.mem",
            "BAAD_V1.ip_user_files/mem_init_files/ddc_lpf_order128_q15.coe",
            "baad_serial_firmware/src/firmware.c", "common/baad_serial_protocol.h",
            "baad_software_v2/src/lscript.ld",
        }
        or (relative.startswith("scripts/") and Path(relative).name in SOURCE_SCRIPTS)
    )


def checked_inputs(release, records, names):
    result = {}
    for name in sorted(names):
        path = release / name
        if name not in records or not path.is_file() or digest(path) != records[name]:
            raise ValueError(f"Missing file or SHA-256 mismatch in the board package: {name}")
        result[name] = path
    return result


def write_zip(path, files, tool_version):
    metadata = {
        "build_id": BUILD, "protocol_version": 2, "tool_version": tool_version,
        "files": {name: digest(source) for name, source in sorted(files.items())},
    }
    with ZipFile(path, "x", compression=ZIP_DEFLATED, compresslevel=6) as archive:
        for name, source in sorted(files.items()):
            archive.write(source, name)
        archive.writestr("package-manifest.json", json.dumps(metadata, indent=2) + "\n")
    with ZipFile(path) as archive:
        if archive.testzip() is not None:
            raise ValueError(f"Archive failed verification: {path}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--board-package", type=Path, required=True)
    parser.add_argument("--qt-source", type=Path, required=True, help=QT_SOURCE)
    parser.add_argument("--output", type=Path, required=True, help="New output directory")
    args = parser.parse_args()
    release = args.board_package.resolve()
    output = args.output.resolve()
    if digest(args.qt_source) != QT_SOURCE_SHA256:
        raise ValueError(f"Expected the official {QT_SOURCE} source archive")
    record = json.loads((release / "release_manifest.json").read_text(encoding="utf-8-sig"))
    if str(record["build_id"]) != BUILD or record["protocol_version"] != 2:
        raise ValueError("The board package does not match this release")
    records = {file["path"]: file["sha256"].lower() for file in record["files"]}
    inputs = {name for name in records if is_build_input(name)}
    if not all(f"source/BAAD/scripts/{name}" in inputs for name in SOURCE_SCRIPTS):
        raise ValueError("The board package is missing a required rebuild script")
    fpga = checked_inputs(release, records, FPGA_FILES | inputs)
    fpga.update({
        "source/BAAD/scripts/build_firmware.ps1": SCRIPTS / "build_firmware.ps1",
        "source/BAAD/scripts/build_firmware_vitis.py": SCRIPTS / "build_firmware_vitis.py",
        "Setup-ZCU102.ps1": SCRIPTS / "setup_zcu102.ps1",
        "JTAG-launch.json": SCRIPTS / "zcu102_launch.json",
        "LICENSE": ROOT / "LICENSE",
        "README.md": ROOT / "docs/ZCU102_DOWNLOAD.md",
    })
    qt_inputs = QT_FILES | {name for name in records if name.startswith("host/licenses/")}
    qt = {name.removeprefix("host/"): path for name, path in
          checked_inputs(release, records, qt_inputs).items()}
    qt.update({"LICENSE": ROOT / "LICENSE", "README.md": ROOT / "docs/QT_DOWNLOAD.md"})
    output.mkdir(parents=True, exist_ok=False)
    fpga_zip = output / f"{FPGA}.zip"
    write_zip(fpga_zip, fpga, "Vivado/Vitis 2025.2")
    write_zip(output / f"{QT}.zip", qt, "Qt 6.11.1 / LLVM-MinGW")
    copyfile(args.qt_source, output / QT_SOURCE)
    launcher = (SCRIPTS / "Setup-BAAD-Vitis.bat").read_text(encoding="ascii")
    launcher = launcher.replace('set "BAAD_ZIP_SHA256="', f'set "BAAD_ZIP_SHA256={digest(fpga_zip)}"')
    (output / "Setup-BAAD-Vitis.bat").write_bytes(launcher.replace("\n", "\r\n").encode("ascii"))
    (output / "SHA256SUMS.txt").write_text(
        "".join(f"{digest(path)}  {path.name}\n" for path in sorted(output.iterdir())),
        encoding="ascii",
    )


if __name__ == "__main__":
    main()
