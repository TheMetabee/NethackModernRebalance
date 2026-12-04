# Build the Windows x64 playtest package of this fork.
# Run from the top of a checkout:  .\packaging\package-windows.ps1
# Needs Visual Studio 2022 with C++.  Output goes to packaging\out\.
$ErrorActionPreference = 'Stop'

$top = Split-Path -Parent $PSScriptRoot
$out = Join-Path $PSScriptRoot 'out'
$name = 'nethack-rebalance-windows-x64'
$game = Join-Path $out $name

# the build unpacks a zip with 'tar', which must be the one Windows provides
$env:Path = "$env:SystemRoot\System32;$env:Path"

$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$msbuild = & $vswhere -latest -requires Microsoft.Component.MSBuild `
    -find 'MSBuild\**\Bin\MSBuild.exe' | Select-Object -First 1
if (-not $msbuild) { throw 'MSBuild was not found' }

& $msbuild "$top\sys\windows\vs\NetHack.sln" /m /nologo /v:minimal `
    /p:Configuration=Release /p:Platform=x64
if ($LASTEXITCODE -ne 0) { throw "build failed ($LASTEXITCODE)" }

$built = Get-Item "$top\vspackage\nethack-*-win-x64.zip" |
    Sort-Object LastWriteTime | Select-Object -Last 1
if (Test-Path $out) { Remove-Item $out -Recurse -Force }
New-Item -ItemType Directory $game | Out-Null
Expand-Archive $built.FullName $game

# Keep saves, bones and scores in the game's own folder, so that playtests
# do not share files with an installed NetHack.
$template = [IO.File]::ReadAllText("$game\sysconf.template").TrimEnd([char]26)
# the template's Linux program paths are reported as errors on Windows
$template = $template -replace '(?m)^(GDBPATH|GREPPATH)=', '#$1='
[IO.File]::WriteAllText("$game\sysconf",
    "$template`r`nPORTABLE_DEVICE_PATHS=1`r`n")
Copy-Item "$top\README" "$game\README.txt"

Compress-Archive -Path $game -DestinationPath "$out\$name.zip"
Write-Host "Created $out\$name.zip"
