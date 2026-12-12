param([Parameter(Mandatory=$true)][string]$Name,[Parameter(Mandatory=$true)][string]$Out)
$ErrorActionPreference="Stop"
Set-Location -LiteralPath (Split-Path -Parent $PSScriptRoot)
if ($Name -notmatch '^[A-Za-z0-9_-]+$' -or $Out -notmatch '^[A-Za-z0-9_-]+$') { throw 'Invalid video name.' }
$source=(Resolve-Path -LiteralPath "qa/$Name.avi").Path
$video="build/$Out.mp4"
& ffmpeg -nostdin -loglevel error -i $source -c:v libx264 -preset veryfast -pix_fmt yuv420p -crf 17 -threads 5 -c:a aac -b:a 224k -movflags +faststart -metadata "title=Mournwick" -n $video
if ($LASTEXITCODE -ne 0) { throw "Encoding failed" }
& ffprobe -v error -show_entries stream=codec_name,width,height,channels,duration,r_frame_rate -of csv $video
if ($LASTEXITCODE -ne 0) { throw "Video verification failed" }
Get-Item -LiteralPath $video | Format-Table FullName,Length
