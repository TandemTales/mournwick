param(
    [string]$Godot="C:\dev\Godot\4.7.2\Godot_v4.7.2-stable_win64_console.exe",
    [int]$Stages=0
)
$ErrorActionPreference="Stop"
$roaming=$env:APPDATA
$local=$env:LOCALAPPDATA
Push-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
try {
if ($Stages -eq 0) {
    $match=Select-String -Path 'game/code/main.gd' -Pattern '^const LIMIT = (\d+)'
    $Stages=[int]$match.Matches[0].Groups[1].Value
}
if ($Stages -lt 4 -or $Stages -gt 32 -or ($Stages % 4)) {throw "Bad stage count $Stages"}
New-Item -ItemType Directory -Path qa/profile,qa/logs -Force | Out-Null
$env:APPDATA=(Resolve-Path 'qa/profile').Path
$env:LOCALAPPDATA=$env:APPDATA
function Invoke-MournwickCheck([string]$Name,[string[]]$Params) {
    $log=Join-Path (Get-Location) "qa\logs\$Name.log"
    Write-Host "Testing $Name"
    & $Godot --headless --path game --log-file $log --script "res://test/$Name.gd" -- @Params
    if ($LASTEXITCODE -ne 0 -or (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|^ERROR:|^FAIL')) {
        throw "$Name failed. See $log."
    }
}
$chapters=($Stages/4)
Invoke-MournwickCheck 'traverse' @("$Stages")
Invoke-MournwickCheck 'letters' @("$chapters")
if ($Stages -eq 32) { Invoke-MournwickCheck 'ledges' @('1') }
if ($Stages -eq 32) { Invoke-MournwickCheck 'pickups' @() }
Invoke-MournwickCheck 'combat' @("$chapters")
Invoke-MournwickCheck 'campaign' @("$Stages","1")
Invoke-MournwickCheck 'front_end' @()
Invoke-MournwickCheck 'recovery' @()
Invoke-MournwickCheck 'foley' @()
Invoke-MournwickCheck 'inputs' @()
Invoke-MournwickCheck 'spells' @()
if ($Stages -eq 32) { Invoke-MournwickCheck 'hollows' @() }
Invoke-MournwickCheck 'layout' @()
if ($Stages -eq 32) { Invoke-MournwickCheck 'checkpoints' @("1") }
if ($Stages -eq 32) { Invoke-MournwickCheck 'playthrough' @("1") }
if ($Stages -eq 32) { Invoke-MournwickCheck 'guides' @() }
if ($Stages -eq 32) { Invoke-MournwickCheck 'rehearsal' @() }
if ($Stages -eq 32) { Invoke-MournwickCheck 'post' @('1') }
} finally {
    $env:APPDATA=$roaming
    $env:LOCALAPPDATA=$local
    Pop-Location
}

