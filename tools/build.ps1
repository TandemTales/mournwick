param([Parameter(Mandatory=$true)][string]$Version,
    [string]$Godot="C:\dev\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe")
$ErrorActionPreference="Stop"
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
if ($Version -notmatch '^[A-Za-z0-9_-]+$') { throw 'Invalid version name.' }
$dir=New-Item -ItemType Directory -Path qa\profile\Godot\export_templates\4.7.2.stable -Force
$source="$env:APPDATA\Godot\export_templates\4.7.2.stable\windows_release_x86_64.exe"
if (-not (Test-Path -LiteralPath "$dir\windows_release_x86_64.exe")) {
    Copy-Item -LiteralPath $source -Destination $dir
}
New-Item -ItemType Directory -Path build,qa\captures,qa\logs -Force | Out-Null
$env:APPDATA=(Resolve-Path 'qa\profile').Path
$env:LOCALAPPDATA=$env:APPDATA
$target="Mournwick-$Version.exe"
$log=Join-Path (Get-Location) "qa\logs\export-$Version.log"
& $Godot --headless --path game --log-file $log --export-release "Windows Desktop" "../build/$target" | Out-Null
if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath "build\$target")) { throw 'Export failed' }
if (Select-String -Path "qa\logs\export-$Version.log" -Pattern 'SCRIPT ERROR|^ERROR:') {
    Get-Content "qa\logs\export-$Version.log" | Select-String 'ERROR|[.]gd:'
    throw 'Errors in export log'
}
Get-Item -LiteralPath "build\$target" | Format-Table FullName,Length,LastWriteTime

