param([string]$Godot="C:\dev\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe")
$ErrorActionPreference='Stop'
$base=Split-Path -Parent $PSScriptRoot
Push-Location -LiteralPath $base
$roaming=$env:APPDATA
$local=$env:LOCALAPPDATA
try {
    $template='Godot\export_templates\4.7.2.stable'
    $target=New-Item -ItemType Directory -Path "qa\profile\$template" -Force
    New-Item -ItemType Directory -Path 'qa\raw','qa\preview' -Force | Out-Null
    $original=Join-Path $roaming "$template\web_nothreads_release.zip"
    if (Test-Path -LiteralPath $original) {Copy-Item -LiteralPath $original -Destination $target.FullName}
    if (!(Test-Path -LiteralPath (Join-Path $target.FullName 'web_nothreads_release.zip'))) {
        throw 'Install the Godot 4.7.2 export templates for this user.'
    }
    $env:APPDATA=(Resolve-Path 'qa\profile').Path
    $env:LOCALAPPDATA=$env:APPDATA
    $log=Join-Path $base 'qa\import.log'
    & $Godot --headless --path game --log-file $log --import --quit | Out-Null
    if ($LASTEXITCODE -or (Select-String -Path $log -Pattern 'SCRIPT ERROR|^ERROR:')) { throw "Import failed. See $log" }
    $log=Join-Path $base 'qa\export.log'
    & $Godot --headless --path game --log-file $log --export-release 'Web' '../qa/raw/index.html' | Out-Null
    if ($LASTEXITCODE -or (Select-String -Path $log -Pattern 'SCRIPT ERROR|^ERROR:')) { throw "Export failed. See $log" }
    & node.exe 'tools\pack.mjs'
    if ($LASTEXITCODE) { throw 'Packaging failed.' }
    Write-Output 'Staged browser files in qa\preview. Use tools\release.ps1 for a numbered site and portable zip.'
} finally {
    $env:APPDATA=$roaming
    $env:LOCALAPPDATA=$local
    Pop-Location
}

