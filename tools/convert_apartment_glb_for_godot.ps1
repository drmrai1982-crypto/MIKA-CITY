param(
    [string]$InputPath = (Join-Path $PSScriptRoot "..\assets\source\lod0.glb"),
    [string]$GltfpackPath = (Join-Path $PSScriptRoot "gltfpack.exe"),
    [string]$OutputPath = (Join-Path $PSScriptRoot "..\assets\environment\apartment_block_godot.glb")
)

$ErrorActionPreference = "Stop"

if (-not (Test-Path -LiteralPath $GltfpackPath)) {
    throw "gltfpack.exe not found. Download the Windows x64 gltfpack release and place gltfpack.exe beside this script."
}
if (-not (Test-Path -LiteralPath $InputPath)) {
    throw "Input GLB not found: $InputPath"
}

$outputDirectory = Split-Path -Parent $OutputPath
New-Item -ItemType Directory -Force -Path $outputDirectory | Out-Null

Write-Host "Converting GLB for Godot 4.x..."
# -noq disables KHR_mesh_quantization in the output.
# We deliberately do not pass -c or -cc, so meshopt compression is not re-added.
# -kn/-km preserve the model's node and material names.
& $GltfpackPath -i $InputPath -o $OutputPath -noq -kn -km
if ($LASTEXITCODE -ne 0) {
    throw "gltfpack conversion failed with exit code $LASTEXITCODE"
}
if (-not (Test-Path -LiteralPath $OutputPath)) {
    throw "Conversion did not produce the expected output file."
}

$bytes = [System.IO.File]::ReadAllBytes($OutputPath)
if ($bytes.Length -lt 20 -or [System.Text.Encoding]::ASCII.GetString($bytes, 0, 4) -ne "glTF") {
    throw "Output is not a valid GLB file."
}
$jsonLength = [BitConverter]::ToUInt32($bytes, 12)
if ($jsonLength -gt ($bytes.Length - 20)) {
    throw "GLB JSON chunk length is invalid."
}
$jsonText = [System.Text.Encoding]::UTF8.GetString($bytes, 20, [int]$jsonLength).TrimEnd([char]0, [char]32, [char]9, [char]10, [char]13)
$document = $jsonText | ConvertFrom-Json
$required = @($document.extensionsRequired)
$unsupported = @($required | Where-Object { $_ -in @("EXT_meshopt_compression", "KHR_mesh_quantization") })
if ($unsupported.Count -gt 0) {
    throw "Output still requires unsupported extensions: $($unsupported -join ', ')"
}

Write-Host "Conversion complete: $OutputPath"
Write-Host ("Output size: {0:N0} KB" -f ($bytes.Length / 1KB))
Write-Host "Required extensions remaining: $($required -join ', ')"
Write-Host "Next: open scenes/apartment_asset_preview.tscn in Godot and run it."
