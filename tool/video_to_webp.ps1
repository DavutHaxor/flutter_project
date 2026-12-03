<#
.SYNOPSIS
  Turns an owl video (owl on a plain background) into a transparent,
  looping animated WebP that Flutter plays with Image.asset.

.EXAMPLE
  .\tool\video_to_webp.ps1 -Video C:\Users\me\Downloads\byte_knock.mp4

.NOTES
  Steps: ffmpeg extracts square frames -> Flutter removes the background
  from each frame (tool/cutout_frames_test.dart) -> ffmpeg encodes an
  animated WebP with alpha. Temporary frames go to %TEMP% and are removed.
#>
param(
  [Parameter(Mandatory = $true)] [string] $Video,
  [double] $Start = 0,      # seconds to skip at the beginning
  [double] $Duration = 0,   # seconds to keep (0 = until the end)
  [string] $Output = "assets/branding/byte_knock.webp",
  [int] $Fps = 24,
  [int] $Size = 512,        # output is Size x Size pixels
  [int] $Quality = 80,      # 0-100, lossy WebP quality
  [int] $Loop = 1,          # 0 = loop forever, 1 = play once
  [double] $Solid = 18,     # background thresholds; raise for noisy video
  [double] $Edge = 46
)
$ErrorActionPreference = 'Stop'

# ffmpeg: PATH first, then the winget install location.
$ffmpeg = (Get-Command ffmpeg -ErrorAction SilentlyContinue).Source
if (-not $ffmpeg) {
  $ffmpeg = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Recurse -Filter ffmpeg.exe -ErrorAction SilentlyContinue |
    Select-Object -First 1 -ExpandProperty FullName
}
if (-not $ffmpeg) { throw "ffmpeg not found. Install with: winget install --id Gyan.FFmpeg -e" }
if (-not (Test-Path -LiteralPath $Video)) { throw "Video not found: $Video" }

$work = Join-Path $env:TEMP ("techblog_webp_" + [guid]::NewGuid().ToString("N"))
$frames = Join-Path $work "frames"
$cut = Join-Path $work "cut"
New-Item -ItemType Directory -Path $frames, $cut | Out-Null

try {
  Write-Host "1/3 Extracting frames ($Fps fps, ${Size}px square)..."
  # Center-crop to a square, then scale.
  $trim = @('-ss', "$Start")
  if ($Duration -gt 0) { $trim += @('-t', "$Duration") }
  & $ffmpeg -hide_banner -loglevel error @trim -i $Video `
    -vf "fps=$Fps,crop='min(iw,ih)':'min(iw,ih)',scale=${Size}:${Size}:flags=lanczos" `
    (Join-Path $frames "%04d.png")
  if ($LASTEXITCODE -ne 0) { throw "ffmpeg frame extraction failed" }
  $count = (Get-ChildItem $frames -Filter *.png).Count
  Write-Host "    $count frames"

  Write-Host "2/3 Removing background..."
  $env:IN_DIR = $frames; $env:OUT_DIR = $cut; $env:SOLID = "$Solid"; $env:EDGE = "$Edge"
  Push-Location (Split-Path $PSScriptRoot -Parent)
  try {
    flutter test --no-pub tool/cutout_frames_test.dart | Select-String "cut |All tests|failed"
    if ($LASTEXITCODE -ne 0) { throw "background removal failed" }
  } finally { Pop-Location }

  Write-Host "3/3 Encoding animated WebP..."
  $outPath = if ([IO.Path]::IsPathRooted($Output)) { $Output } else { Join-Path (Split-Path $PSScriptRoot -Parent) $Output }
  & $ffmpeg -hide_banner -loglevel error -y -framerate $Fps -i (Join-Path $cut "%04d.png") `
    -c:v libwebp_anim -pix_fmt yuva420p -q:v $Quality -loop $Loop -an $outPath
  if ($LASTEXITCODE -ne 0) { throw "WebP encoding failed" }

  $kb = [math]::Round((Get-Item $outPath).Length / 1KB)
  Write-Host "Done: $outPath ($count frames, $kb KB, $([math]::Round($count / $Fps, 2)) s)"
} finally {
  Remove-Item -LiteralPath $work -Recurse -ErrorAction SilentlyContinue
  Remove-Item Env:IN_DIR, Env:OUT_DIR, Env:SOLID, Env:EDGE -ErrorAction SilentlyContinue
}
