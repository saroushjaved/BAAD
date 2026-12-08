param(
    [string]$Vitis = $env:BAAD_VITIS,
    [switch]$VerifyOnly,
    [switch]$NoGui
)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$manifestPath = Join-Path $root 'package-manifest.json'
$manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
foreach ($file in $manifest.files.PSObject.Properties) {
    $path = Join-Path $root $file.Name
    if (!(Test-Path -LiteralPath $path -PathType Leaf) -or
        (Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $file.Value) {
        throw "Release file missing or changed: $($file.Name). Extract a fresh copy."
    }
}
Write-Output "Verified SHA-256 for build $($manifest.build_id)."
if ($VerifyOnly) { return }

if (!$Vitis) {
    $onPath = Get-Command vitis.bat -ErrorAction SilentlyContinue
    $candidates = @()
    if ($env:XILINX_VITIS) { $candidates += Join-Path $env:XILINX_VITIS 'bin/vitis.bat' }
    if ($onPath) { $candidates += $onPath.Source }
    $candidates += 'C:/Xilinx/2025.2/Vitis/bin/vitis.bat', 'C:/AMDDesignTools/2025.2/Vitis/bin/vitis.bat',
        'D:/Xilinx_2025.2/2025.2/Vitis/bin/vitis.bat'
    $Vitis = $candidates | Where-Object { Test-Path -LiteralPath $_ -PathType Leaf } |
        Select-Object -First 1
}
if (!$Vitis -or !(Test-Path -LiteralPath $Vitis -PathType Leaf)) {
    throw 'Vitis 2025.2 was not found. Set BAAD_VITIS to the full path to vitis.bat and try again.'
}
$Vitis = (Resolve-Path -LiteralPath $Vitis).Path
$version = (& $Vitis -v | Out-String)
if ($version -notmatch '(?im)^\*+\s+Vitis v2025\.2\b') {
    throw "Vitis 2025.2 is required. Found: $($version.Trim())"
}

$identity = (Get-FileHash -LiteralPath $manifestPath -Algorithm SHA256).Hash
$workspaceHome = $env:BAAD_WORKSPACE_ROOT
if (!$workspaceHome) { $workspaceHome = Join-Path $env:LOCALAPPDATA 'BAAD' }
$workspaceHome = [IO.Path]::GetFullPath($workspaceHome)
$prepared = Join-Path $workspaceHome "$($manifest.build_id)-$($identity.Substring(0, 12))"
$encoding = New-Object System.Text.UTF8Encoding($false)
New-Item -ItemType Directory -Path $prepared -Force | Out-Null
# AMD's Windows build tools use paths that can exceed MAX_PATH under AppData.
# Keep the drive letter stable because Vitis stores it in the generated workspace.
$driveFile = Join-Path $prepared 'drive.txt'
$occupied = [IO.DriveInfo]::GetDrives() | ForEach-Object { $_.Name.Substring(0, 2) }
$drive = if (Test-Path -LiteralPath $driveFile) { (Get-Content -LiteralPath $driveFile -Raw).Trim() }
if (!$drive) {
    $drive = 'Z:','Y:','X:','W:','V:','U:','T:' | Where-Object { $_ -notin $occupied } | Select-Object -First 1
}
if (!$drive -or $drive -notmatch '^[T-Z]:$') {
    throw 'The Vitis workspace needs a free drive letter between T: and Z:.'
}
$mapping = (& subst.exe | Where-Object { $_.StartsWith($drive, [StringComparison]::OrdinalIgnoreCase) }) -split ' => ', 2
if ($drive -in $occupied -and $mapping[1] -ne $prepared) {
    throw "Workspace drive $drive is occupied. Free it or set BAAD_WORKSPACE_ROOT to a new directory."
}
if ($drive -notin $occupied) {
    & subst.exe $drive $prepared
    if ($LASTEXITCODE) { throw "Could not map the Vitis workspace to $drive." }
}
[IO.File]::WriteAllText($driveFile, $drive, $encoding)
$toolRoot = "$drive\"
$output = Join-Path $toolRoot 'build'
$workspace = Join-Path $output 'workspace'
$app = Join-Path $workspace 'baad_release_firmware'
$launchPath = Join-Path $app '_ide/launch.json'
$marker = Join-Path $prepared 'ready.json'
foreach ($file in $manifest.files.PSObject.Properties) {
    if ($file.Name -notmatch '^(hardware|firmware|source)/') { continue }
    $copy = Join-Path $prepared $file.Name
    if (!(Test-Path -LiteralPath $copy -PathType Leaf) -or
        (Get-FileHash -LiteralPath $copy -Algorithm SHA256).Hash -ne $file.Value) {
        New-Item -ItemType Directory -Path (Split-Path $copy -Parent) -Force | Out-Null
        Copy-Item -LiteralPath (Join-Path $root $file.Name) -Destination $copy -Force
    }
}
if (Test-Path -LiteralPath $marker) {
    $ready = Get-Content -LiteralPath $marker -Raw | ConvertFrom-Json
    if ($ready.sha256 -ne $identity -or !(Test-Path -LiteralPath $launchPath)) {
        throw 'The existing workspace is incomplete. Set BAAD_WORKSPACE_ROOT to a new directory and rerun setup.'
    }
}
else {
    $build = Join-Path $toolRoot 'source/BAAD/scripts/build_firmware.ps1'
    $xsa = Join-Path $toolRoot 'hardware/BAAD_BD_wrapper.xsa'
    try {
        $resume = Test-Path -LiteralPath (Join-Path $output 'build_manifest.json')
        & $build -Xsa $xsa -OutputDirectory $output -Vitis $Vitis -Resume:$resume
    }
    catch { throw "Vitis setup failed. Check $output for the build log. $_" }
}

$launch = Get-Content -LiteralPath (Join-Path $root 'JTAG-launch.json') -Raw | ConvertFrom-Json
$target = $launch.configurations[0].targetSetup
$target.bitstreamFile = Join-Path $toolRoot 'hardware/BAAD_BD_wrapper.bit'
$target.zuInitialization.usingFSBL.fsblFile = Join-Path $toolRoot 'firmware/zynqmp_fsbl.elf'
$target.downloadElf[0].elfFile = Join-Path $toolRoot 'firmware/baad_serial_firmware.elf'
New-Item -ItemType Directory -Path (Split-Path $launchPath -Parent) -Force | Out-Null
[IO.File]::WriteAllText($launchPath, ($launch | ConvertTo-Json -Depth 16), $encoding)
[IO.File]::WriteAllText($marker, (@{sha256=$identity} | ConvertTo-Json), $encoding)
Write-Output "Ready: $workspace. Select 'BAAD ZCU102 JTAG' in Vitis and click Run."
if (!$NoGui) {
    Push-Location $output
    try { & $Vitis -w workspace }
    finally { Pop-Location }
}
