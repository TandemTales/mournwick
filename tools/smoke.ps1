param([Parameter(Mandatory=$true)][string]$Version)
$ErrorActionPreference="Stop"
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
if ($Version -notmatch '^[A-Za-z0-9_-]+$') { throw 'Invalid version name.' }
$exe=(Resolve-Path -LiteralPath "build/Mournwick.exe").Path
New-Item -ItemType Directory -Path qa/verify,qa/logs -Force | Out-Null
$env:APPDATA=(Resolve-Path 'qa/verify').Path
$env:LOCALAPPDATA=$env:APPDATA
$tests=@(
    @('title','title title','vespers',''),
    @('map','title chapters','vespers','--preview=map'),
    @('bindings','title bindings','vespers','--preview=bindings'),
    @('album','music title','escapement','--preview=music'),
    @('salt','play title','mere','--room=0'),
    @('spellbook','pause spellbook','orchard','--room=4 --preview=spellbook'),
    @('crypt','play title','mere','--room=0 --preview=crypt'),
    @('starfall','play title','mere','--room=0 --preview=stars'),
    @('orrery','play title','escapement','--room=23 --preview=second'),
    @('regent','play title','regent','--room=31 --preview=second'),
    @('watch','watch guides','forge','--preview=watch'),
    @('trial','trial guides','forge','--room=12 --preview=trial'),
    @('restore','pause pause','rosette','--room=19 --preview=trial_return'),
    @('token','passage title','undertow','--room=3 --preview=passage'),
    @('ferry','epilogue title','shore','--preview=ferry2'),
    @('ending','epilogue title','shore','--preview=ending3')
)
foreach ($test in $tests) {
    $name=$test[0]
    $log=Join-Path (Get-Location) "qa/logs/verify-$Version-$name.log"
    $proc=Start-Process -FilePath $exe -WindowStyle Hidden -ArgumentList "--headless --log-file `"$log`" -- --verify $($test[3])" -PassThru
    if (!$proc.WaitForExit(15000)) {
        Stop-Process -Id $proc.Id
        throw "Timeout on $name"
    }
    $expect="Verified $Version  $($test[1])  $($test[2])  playing=true"
    $status=Select-String -LiteralPath $log -SimpleMatch $expect
    if ($proc.ExitCode -ne 0 -or !$status -or (Select-String -LiteralPath $log -Pattern 'SCRIPT ERROR|^ERROR:')) {
        Get-Content -LiteralPath $log -Tail 20
        throw "Failed $name"
    }
    Write-Output $status.Line
}
