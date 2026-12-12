param([Parameter(Mandatory=$true)][string]$Version, [switch]$IncludeSource)
$ErrorActionPreference="Stop"
$base=Split-Path -Parent $PSScriptRoot
if ($Version -notmatch '^\d{3}$') { throw 'Use a three-digit web version.' }
Add-Type -AssemblyName System.IO.Compression.FileSystem
function New-VerifiedArchive([string]$zipPath, [string]$folder, [object[]]$entries) {
    $hashes=@{}
    $zip=[IO.Compression.ZipFile]::Open($zipPath,[IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($f in $entries) {
            $rel=$f.FullName.Substring($folder.Length+1).Replace('\','/')
            $hashes[$rel]=(Get-FileHash -Algorithm SHA256 -LiteralPath $f.FullName).Hash
            $speed=if ($f.Extension -in @('.bin','.png','.ogg')) {[IO.Compression.CompressionLevel]::NoCompression} else {[IO.Compression.CompressionLevel]::Optimal}
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,$f.FullName,$rel,$speed) | Out-Null
        }
    } finally { $zip.Dispose() }
    $archive=[IO.Compression.ZipFile]::OpenRead($zipPath)
    $sha=[Security.Cryptography.SHA256]::Create()
    try {
        if ($archive.Entries.Count -ne $hashes.Count) { throw 'Archive count mismatch.' }
        foreach($entry in $archive.Entries){
            $stream=$entry.Open()
            try { $hash=[BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-','') }
            finally { $stream.Dispose() }
            if ($hash -ne $hashes[$entry.FullName]) { throw "Mismatched file $($entry.FullName)" }
        }
    } finally { $archive.Dispose(); $sha.Dispose() }
    Write-Host "Verified $($hashes.Count) files in $zipPath"
    Get-Item -LiteralPath $zipPath
}
Push-Location -LiteralPath $base
try {
    $versionRoot=Join-Path $base "build\Web-$Version"
    if (Test-Path -LiteralPath $versionRoot) {throw "Build $Version exists. Supply a fresh number."}
    $target=New-Item -ItemType Directory -Path $versionRoot -Force
    $live=New-Item -ItemType Directory -Path 'site' -Force
    $document=Get-Content -Raw -Encoding utf8 -LiteralPath 'qa\preview\index.html'
    $manifest=([regex]::Match($document,'(?m)^const files = (.*);').Groups[1].Value | ConvertFrom-Json)
    if (!$manifest.core -or !$manifest.engine) {throw 'Run tools\build.ps1 first.'}
    $runtime=[regex]::Match($document,'<script src="(engine-[0-9a-f]+\.js)"').Groups[1].Value
    $names=@($runtime,'index.icon.png','index.apple-touch-icon.png','index.audio.position.worklet.js','index.audio.worklet.js','seal.svg','notices.txt','Cinzel.ttf','Spectral-Italic.ttf')
    foreach ($entry in $manifest.PSObject.Properties) {
        $file=$entry.Value[0]
        if ($file -notmatch '^[a-z0-9_-]+\.bin$') { throw "Unexpected asset name $file" }
        $path=Join-Path 'qa\preview' $file
        if ((Get-FileHash -Algorithm SHA256 -LiteralPath $path).Hash -ne $entry.Value[2]) { throw "Corrupt $file" }
        $names+=$file
    }
    $names+='index.html'
    foreach($name in $names) {
        Copy-Item -LiteralPath (Join-Path 'qa\preview' $name) -Destination $target.FullName
    }
    $files=Get-ChildItem -LiteralPath $versionRoot -File
    $archives=@(New-VerifiedArchive (Join-Path $base "build\Mournwick-Web-$Version.zip") $versionRoot $files)
    if ($IncludeSource) {
        $source=@(Get-Item -LiteralPath README.md,Play.cmd,.gitignore)
        $source+=Get-ChildItem -LiteralPath 'game' -File
        $source+=Get-ChildItem -LiteralPath 'game\art','game\code','game\audio','game\shaders','game\music','game\type','game\test','shell','tools' -Recurse -File
        $archives+=New-VerifiedArchive (Join-Path $base "build\Mournwick-Web-Source-$Version.zip") $base $source
    }
    $shaLines=foreach($archive in $archives) {
        (Get-FileHash -Algorithm SHA256 -LiteralPath $archive.FullName).Hash.ToLowerInvariant()+'  '+$archive.Name
    }
    Set-Content -LiteralPath "build\SHA256-$Version.txt" -Encoding ascii -Value $shaLines
    # Existing sessions can finish with their original hashed resources.
    # Switch the entry point only after the new files have all been copied.
    foreach($name in $names) {
        $dest=Join-Path $live.FullName $name
        if ($name -match '\.bin$' -and (Test-Path -LiteralPath $dest) -and (Get-FileHash -LiteralPath $dest).Hash -eq (Get-FileHash -LiteralPath (Join-Path $versionRoot $name)).Hash) {continue}
        Copy-Item -LiteralPath (Join-Path $versionRoot $name) -Destination $live.FullName
    }
    $shaLines
} finally {Pop-Location}

