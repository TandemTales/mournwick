param([Parameter(Mandatory=$true)][string]$Version, [switch]$IncludeSource)
$ErrorActionPreference="Stop"
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
$base=(Get-Location).Path
if ($Version -notmatch '^[0-9]{3}$') { throw "Expected a three-digit build" }
$tag=(Select-String -Path 'game/code/main.gd' -Pattern '^const BUILD = "(\d+)"').Matches[0].Groups[1].Value
if ($Version -ne $tag) { throw "Source and build numbers disagree." }
$binary=Get-Item -LiteralPath "build/Mournwick-$Version.exe"
if ($binary.VersionInfo.ProductName -ne 'Mournwick' -or $binary.VersionInfo.FilePrivatePart -ne [int]$Version) { throw 'Incorrect executable metadata' }
$target=New-Item -ItemType Directory -Path "build/Windows-$Version" -Force
Copy-Item -LiteralPath $binary.FullName -Destination (Join-Path $target 'Mournwick.exe')
foreach ($name in @('Start here.txt','Notices.txt')) {
    Copy-Item -LiteralPath "build/$name" -Destination $target.FullName
}

Add-Type -AssemblyName System.IO.Compression.FileSystem
function New-MournwickPackage([string]$Name, [string]$Root, [object[]]$Entries) {
    $path=Join-Path $base "build/$Name-$Version.zip"
    if (Test-Path -LiteralPath $path) {throw "Package already exists at $path"}
    $zip=[IO.Compression.ZipFile]::Open($path,[IO.Compression.ZipArchiveMode]::Create)
    $digests=@{}
    try {
        foreach ($file in $Entries) {
            $relative=$file.FullName.Substring($Root.Length+1).Replace('\','/')
            $digest=(Get-FileHash -Algorithm SHA256 -LiteralPath $file.FullName).Hash
            $digests[$relative]=$digest
            $speed=[IO.Compression.CompressionLevel]::Fastest
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,$file.FullName,$relative,$speed) | Out-Null
        }
    } finally { $zip.Dispose() }
    $archive=[IO.Compression.ZipFile]::OpenRead($path)
    $hasher=[Security.Cryptography.SHA256]::Create()
    try {
        if ($archive.Entries.Count -ne $digests.Count) {throw 'Unexpected archive length'}
        foreach ($entry in $archive.Entries) {
            $stream=$entry.Open()
            try { $digest=[BitConverter]::ToString($hasher.ComputeHash($stream)).Replace('-','') }
            finally { $stream.Dispose() }
            if ($digest -ne $digests[$entry.FullName]) {throw "Mismatch in $($entry.FullName)"}
        }
        Write-Host "Verified $($archive.Entries.Count) entries in $path"
    } finally { $archive.Dispose(); $hasher.Dispose() }
    return (Get-Item -LiteralPath $path)
}

$play=Get-ChildItem -LiteralPath $target.FullName -File | Where-Object { $_.Name -in @('Mournwick.exe','Start here.txt','Notices.txt') }
if ($play.Count -ne 3) {throw 'Missing game or notes'}
$exe=Get-Item -LiteralPath (Join-Path $target 'Mournwick.exe')
if ((Get-FileHash -LiteralPath $exe.FullName).Hash -ne (Get-FileHash -LiteralPath $binary.FullName).Hash) {throw 'Export copy mismatch'}
$files=@($exe)
$files+=New-MournwickPackage 'Mournwick-Windows-x64' $target.FullName $play
if ($IncludeSource) {
    $tree=@(Get-Item -LiteralPath README.md,.gitignore,'build/Notices.txt','build/Start here.txt')
    if (Test-Path -LiteralPath 'build/Great-Flue-Heart.mp4') {$tree+=Get-Item -LiteralPath 'build/Great-Flue-Heart.mp4'}
    $tree+=Get-ChildItem -LiteralPath 'game' -File
    $tree+=Get-ChildItem -LiteralPath 'game/art','game/audio','game/code','game/music','game/shaders','game/test','game/type','source/prompts','tools' -File -Recurse
    $tree+=Get-ChildItem -LiteralPath 'source' -File | Where-Object {$_.Extension -in @('.py','.png')}
    $files+=New-MournwickPackage 'Mournwick-Source' $base $tree
}
$lines=foreach ($f in $files) {
    $sha=(Get-FileHash -Algorithm SHA256 -LiteralPath $f.FullName).Hash.ToLowerInvariant()
    "$sha  " + $f.FullName.Substring($base.Length+7).Replace('\','/')
}
Set-Content -LiteralPath "build/SHA256-$Version.txt" -Value $lines -Encoding ascii
$lines
