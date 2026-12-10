[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [ValidatePattern('^v[0-9]+\.[0-9]+\.[0-9]+$')]
    [string]$Tag,

    [Parameter(Mandatory)]
    [string]$OutputDirectory
)

$ErrorActionPreference = 'Stop'
$repository = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$bundle = Join-Path $repository 'app/build/windows/x64/runner/Release'
$mcp = Join-Path $repository 'src-tauri/target/release/zeppbridge-mcp.exe'
$data = Join-Path $bundle 'data'
$assets = Get-Item -LiteralPath (Join-Path $data 'flutter_assets')

$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio/Installer/vswhere.exe'
$visualStudio = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if ($LASTEXITCODE -ne 0 -or !$visualStudio) {
    throw 'Visual Studio C++ build tools are required to locate the redistributable runtime.'
}

$redist = Join-Path $visualStudio 'VC/Redist/MSVC'
$crt = Get-ChildItem -LiteralPath $redist -Directory |
    Where-Object { $_.Name -match '^[0-9]+(\.[0-9]+)+$' } |
    Sort-Object { [version]$_.Name } -Descending |
    ForEach-Object {
        $x64 = Join-Path $_.FullName 'x64'
        if (Test-Path -LiteralPath $x64 -PathType Container) {
            Get-ChildItem -LiteralPath $x64 -Directory -Filter 'Microsoft.VC*.CRT'
        }
    } |
    Select-Object -First 1
if (!$crt) {
    throw 'The x64 Visual C++ redistributable runtime was not found.'
}

$files = [ordered]@{
    'pacebridge.exe' = Join-Path $bundle 'pacebridge.exe'
    'zeppbridge-mcp.exe' = $mcp
    'data/app.so' = Join-Path $data 'app.so'
    'data/icudtl.dat' = Join-Path $data 'icudtl.dat'
    'LICENSE' = Join-Path $repository 'LICENSE'
    'NOTICE' = Join-Path $repository 'NOTICE'
}
foreach ($name in @('flutter_windows.dll', 'pacebridge_bridge.dll', 'WebView2Loader.dll')) {
    if (!(Test-Path -LiteralPath (Join-Path $bundle $name) -PathType Leaf)) {
        throw "Missing Flutter runtime library: $name"
    }
}
foreach ($file in (Get-ChildItem -LiteralPath $bundle -Filter '*.dll' -File)) {
    $files[$file.Name] = $file.FullName
}
foreach ($name in @('msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll')) {
    if (!(Test-Path -LiteralPath (Join-Path $crt.FullName $name) -PathType Leaf)) {
        throw "Missing Visual C++ runtime library: $name"
    }
}
foreach ($file in (Get-ChildItem -LiteralPath $crt.FullName -Filter '*.dll' -File)) {
    $files[$file.Name] = $file.FullName
}
$nativeManifest = Join-Path $bundle 'native_assets.json'
if (Test-Path -LiteralPath $nativeManifest -PathType Leaf) {
    $files['native_assets.json'] = $nativeManifest
}
foreach ($file in (Get-ChildItem -LiteralPath $assets.FullName -Recurse -File)) {
    $relative = [IO.Path]::GetRelativePath($assets.FullName, $file.FullName).Replace('\', '/')
    $files["data/flutter_assets/$relative"] = $file.FullName
}
foreach ($file in $files.Values) {
    if (!(Test-Path -LiteralPath $file -PathType Leaf)) {
        throw "Missing release file: $(Split-Path -Leaf $file)"
    }
}

$directory = [IO.Directory]::CreateDirectory($OutputDirectory).FullName
$destination = Join-Path $directory "PaceWise-$Tag-windows-x64.zip"
$staging = Join-Path $directory (".pacewise-" + [guid]::NewGuid() + ".zip")
try {
    $archive = [IO.Compression.ZipFile]::Open($staging, [IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($entry in $files.GetEnumerator()) {
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile(
                $archive, $entry.Value, "PaceWise/$($entry.Key)", [IO.Compression.CompressionLevel]::Optimal
            ) | Out-Null
        }
    } finally {
        $archive.Dispose()
    }
    [IO.File]::Move($staging, $destination, $true)
} finally {
    if (Test-Path -LiteralPath $staging -PathType Leaf) {
        Remove-Item -LiteralPath $staging
    }
}
Write-Output $destination
