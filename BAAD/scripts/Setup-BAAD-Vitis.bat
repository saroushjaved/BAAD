@echo off
setlocal
set "BAAD_SETUP_HOME=%~dp0"
set "BAAD_ZIP_SHA256="
set "PSModulePath="
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; try { $here=$env:BAAD_SETUP_HOME; $folder=Join-Path $here 'BAAD-ZCU102-26091301-FPGA-Vitis'; $script=Join-Path $folder 'Setup-ZCU102.ps1'; if (![IO.File]::Exists($script)) { if ([IO.Directory]::Exists($folder)) { throw 'An incomplete extraction exists. Use a new download folder.' }; $zip=Join-Path $here 'BAAD-ZCU102-26091301-FPGA-Vitis.zip'; if (![IO.File]::Exists($zip)) { throw 'Put this batch file beside BAAD-ZCU102-26091301-FPGA-Vitis.zip.' }; if ($env:BAAD_ZIP_SHA256) { $stream=[IO.File]::OpenRead($zip); $sha=[Security.Cryptography.SHA256]::Create(); try { $hash=[BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-','') } finally { $sha.Dispose(); $stream.Dispose() }; if ($hash -ne $env:BAAD_ZIP_SHA256) { throw 'FPGA ZIP checksum mismatch. Download the ZIP again.' } }; [void][Reflection.Assembly]::LoadWithPartialName('System.IO.Compression.FileSystem'); [IO.Compression.ZipFile]::ExtractToDirectory($zip,$folder) }; & $script } catch { [Console]::Error.WriteLine($_); exit 1 }"
if errorlevel 1 (
    pause
    exit /b 1
)
