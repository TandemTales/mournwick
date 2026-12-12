param([string]$Godot="C:\dev\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe")
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$test=Join-Path $root 'qa\tour'
$target=Join-Path $test 'game'
New-Item -ItemType Directory -Path $target,(Join-Path $test 'qa\raw') -Force | Out-Null
# Isolate all QA changes from the playable game. Share no saves or ports.
Get-ChildItem -LiteralPath (Join-Path $root 'game') -Force | Where-Object { $_.Name -notin @('.godot','test') } | Copy-Item -Destination $target -Recurse -Force
Copy-Item -LiteralPath (Join-Path $root 'game\test\journey_bot.gd') -Destination (Join-Path $target 'code\robot.gd')
Copy-Item -LiteralPath (Join-Path $root 'tools\tour.gd') -Destination (Join-Path $target 'code\tour.gd')
$scene=Join-Path $target 'main.tscn'
(Get-Content -Raw -LiteralPath $scene).Replace('code/browser.gd','code/tour.gd') | Set-Content -LiteralPath $scene -Encoding ascii
Copy-Item -LiteralPath (Join-Path $root 'shell') -Destination $test -Recurse -Force
New-Item -ItemType Directory -Path (Join-Path $test 'tools') -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $root 'tools\pack.mjs') -Destination (Join-Path $test 'tools')
$roaming=$env:APPDATA
$local=$env:LOCALAPPDATA
try {
$env:APPDATA=Join-Path $root 'qa\profile'
$env:LOCALAPPDATA=$env:APPDATA
$log=Join-Path $test 'import.log'
& $Godot --headless --path $target --log-file $log --import --quit | Out-Null
if ($LASTEXITCODE -or (Select-String -Path $log -Pattern 'SCRIPT ERROR|^ERROR:')) {throw "Import failed. See $log"}
$log=Join-Path $test 'export.log'
& $Godot --headless --path $target --log-file $log --export-release 'Web' '../qa/raw/index.html' | Out-Null
if ($LASTEXITCODE -or (Select-String -Path $log -Pattern 'SCRIPT ERROR|^ERROR:')) {throw "Export failed. See $log"}
& node.exe (Join-Path $test 'tools\pack.mjs')
if ($LASTEXITCODE) { throw 'QA packaging failed.' }
} finally {
    $env:APPDATA=$roaming
    $env:LOCALAPPDATA=$local
}

