param(
  [string]$SiteBase = 'https://bmyp389.github.io/CoboltStream'
)

Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$tracksDir = Join-Path $root 'tracks'
$coversDir = Join-Path $root 'covers'
New-Item -ItemType Directory -Force -Path $tracksDir | Out-Null
New-Item -ItemType Directory -Force -Path $coversDir | Out-Null

$codec = [System.Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' }
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Html([string]$text) {
  return [System.Net.WebUtility]::HtmlEncode($text)
}

function JsonEscape([string]$text) {
  return $text.Replace('\', '\\').Replace('"', '\"')
}

function XmlEscape([string]$text) {
  return [System.Security.SecurityElement]::Escape($text)
}

function Format-Length($seconds) {
  $s = 0
  if ($seconds -and [int]::TryParse([string]$seconds, [ref]$s) -and $s -gt 0) { }
  if ($s -le 0) { return '' }
  return ('{0}:{1:00}' -f [math]::Floor($s / 60), ($s % 60))
}

function Iso-Length($seconds) {
  $s = [int]$seconds
  if ($s -le 0) { return '' }
  return ('PT{0}M{1}S' -f [math]::Floor($s / 60), ($s % 60))
}

function Wrap-Text($g, [string]$text, $font, [single]$maxWidth, [int]$maxLines) {
  $words = $text -split '\s+'
  $lines = New-Object System.Collections.ArrayList
  $cur = ''
  foreach ($w in $words) {
    $try = if ($cur) { "$cur $w" } else { $w }
    if ($g.MeasureString($try, $font).Width -le $maxWidth) { $cur = $try }
    else {
      if ($cur) { [void]$lines.Add($cur) }
      $cur = $w
    }
  }
  if ($cur) { [void]$lines.Add($cur) }
  if ($lines.Count -gt $maxLines) {
    $kept = @($lines[0..($maxLines - 1)])
    $kept[$maxLines - 1] = $kept[$maxLines - 1] + [char]0x2026
    return ,$kept
  }
  return ,@($lines)
}

function Make-Card([string]$coverSrc, [string]$title, [string]$artist, [string]$album, [string]$outPath) {
  # The cover is a file path, a 'preset:N' value, or (older data) a base64 data URL.
  if ($coverSrc -like 'preset:*') {
    $coverSrc = 'covers/presets/preset-{0:D2}.jpg' -f ([int]$coverSrc.Split(':')[1] + 1)
  }
  if ([string]::IsNullOrWhiteSpace($coverSrc)) { $coverSrc = 'covers/default-cover.jpg' }

  if ($coverSrc.StartsWith('data:')) {
    $bytes = [Convert]::FromBase64String($coverSrc.Split(',')[1])
    $ms = New-Object System.IO.MemoryStream(, $bytes)
  } else {
    $coverFile = Join-Path $root ($coverSrc -replace '^[.][/\\]', '')
    if (-not (Test-Path $coverFile)) { $coverFile = Join-Path $root 'covers/default-cover.jpg' }
    $ms = New-Object System.IO.MemoryStream(, [System.IO.File]::ReadAllBytes($coverFile))
  }
  $cover = [System.Drawing.Image]::FromStream($ms)

  $w = 1200; $h = 630
  $bmp = New-Object System.Drawing.Bitmap($w, $h)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit

  $bgRect = New-Object System.Drawing.Rectangle(0, 0, $w, $h)
  $bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush($bgRect, [System.Drawing.Color]::FromArgb(6, 20, 38), [System.Drawing.Color]::FromArgb(11, 44, 88), 35)
  $g.FillRectangle($bg, $bgRect)

  $glow = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(38, 29, 78, 216))
  $g.FillEllipse($glow, -160, 80, 900, 900)

  $size = 520; $x = 64; $y = 55; $r = 26
  $path = New-Object System.Drawing.Drawing2D.GraphicsPath
  $d = $r * 2
  $path.AddArc($x, $y, $d, $d, 180, 90)
  $path.AddArc($x + $size - $d, $y, $d, $d, 270, 90)
  $path.AddArc($x + $size - $d, $y + $size - $d, $d, $d, 0, 90)
  $path.AddArc($x, $y + $size - $d, $d, $d, 90, 90)
  $path.CloseFigure()
  $g.SetClip($path)
  $g.DrawImage($cover, $x, $y, $size, $size)
  $g.ResetClip()
  $border = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(90, 147, 197, 253), 2)
  $g.DrawPath($border, $path)

  $labelFont = New-Object System.Drawing.Font('Segoe UI Semibold', 22)
  $titleFont = New-Object System.Drawing.Font('Segoe UI', 46, [System.Drawing.FontStyle]::Bold)
  $artistFont = New-Object System.Drawing.Font('Segoe UI', 30)
  $albumFont = New-Object System.Drawing.Font('Segoe UI', 22)
  $footFont = New-Object System.Drawing.Font('Segoe UI', 22)

  $labelBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(125, 211, 252))
  $titleBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
  $artistBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(203, 213, 225))
  $albumBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(100, 116, 139))
  $footBrush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(148, 163, 184))

  $textX = 650
  $maxTextW = 530
  $lines = Wrap-Text $g $title $titleFont $maxTextW 3
  $lineH = 56
  $blockH = $lines.Count * $lineH + 26 + 40 + 22 + 30
  $startY = [int](315 - $blockH / 2)

  $g.DrawString('COBOLTSTREAM', $labelFont, $labelBrush, $textX, $startY - 62)
  $ty = $startY
  foreach ($line in $lines) {
    $g.DrawString($line, $titleFont, $titleBrush, $textX, $ty)
    $ty += $lineH
  }
  $ty += 16
  $g.DrawString($artist, $artistFont, $artistBrush, $textX, $ty)
  $ty += 46
  $g.DrawString($album, $albumFont, $albumBrush, $textX, $ty)

  $g.DrawString('Listen free on CoboltStream', $footFont, $footBrush, $textX, 540)

  $ms2 = New-Object System.IO.MemoryStream
  $p = New-Object System.Drawing.Imaging.EncoderParameters(1)
  $p.Param[0] = New-Object System.Drawing.Imaging.EncoderParameter([System.Drawing.Imaging.Encoder]::Quality, [int64]88)
  $bmp.Save($ms2, $codec, $p)
  [System.IO.File]::WriteAllBytes($outPath, $ms2.ToArray())

  $g.Dispose(); $bmp.Dispose(); $cover.Dispose(); $ms.Dispose(); $ms2.Dispose()
}

function Make-Page($track, [string]$artist, [string]$base) {
  $id = $track.id
  $title = $track.title
  $album = if ($track.album) { $track.album } else { 'Single' }
  $pageUrl = "$base/tracks/$id.html"
  $imgUrl = "$base/covers/$id.jpg"
  $listenUrl = "../?track=$id"
  $desc = "Listen to $title by $artist on CoboltStream."
  $len = Format-Length $track.duration
  $isoLen = Iso-Length $track.duration
  if ($len) { $desc = "$desc Length $len." }
  $lenJson = if ($isoLen) { ',"duration":"' + $isoLen + '"' } else { '' }
  $lenLine = if ($len) { "  <p>Length $len</p>`n" } else { '' }

  $jsonLd = '{"@context":"https://schema.org","@type":"MusicRecording","name":"' + (JsonEscape $title) + '","byArtist":{"@type":"MusicGroup","name":"' + (JsonEscape $artist) + '"},"image":"' + (JsonEscape $imgUrl) + '"' + $lenJson + ',"url":"' + (JsonEscape $pageUrl) + '"}'

  $html = @"
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>$(Html $title) &mdash; $(Html $artist) &middot; CoboltStream</title>
<meta name="description" content="$(Html $desc)">
<link rel="canonical" href="$(Html $pageUrl)">
<meta property="og:site_name" content="CoboltStream">
<meta property="og:type" content="music.song">
<meta property="og:title" content="$(Html $title)">
<meta property="og:description" content="$(Html $desc)">
<meta property="og:url" content="$(Html $pageUrl)">
<meta property="og:image" content="$(Html $imgUrl)">
<meta property="og:image:type" content="image/jpeg">
<meta property="og:image:width" content="1200">
<meta property="og:image:height" content="630">
<meta property="og:image:alt" content="$(Html $title) cover art">
<meta name="twitter:card" content="summary_large_image">
<meta name="twitter:title" content="$(Html $title)">
<meta name="twitter:description" content="$(Html $desc)">
<meta name="twitter:image" content="$(Html $imgUrl)">
<meta name="twitter:image:alt" content="$(Html $title) cover art">
<link rel="icon" href="../favicon.png" type="image/png">
<script type="application/ld+json">$jsonLd</script>
<style>
  body { margin: 0; min-height: 100vh; display: flex; align-items: center; justify-content: center; background: #061426; color: #e2e8f0; font-family: "Segoe UI", system-ui, sans-serif; }
  main { text-align: center; padding: 24px; max-width: 480px; }
  img { width: 160px; height: 160px; border-radius: 16px; display: block; margin: 0 auto 20px; }
  h1 { font-size: 1.4rem; margin: 0 0 6px; }
  p { margin: 0 0 6px; color: #94a3b8; }
  a { display: inline-block; margin-top: 16px; padding: 12px 22px; border-radius: 999px; background: #2563eb; color: #fff; text-decoration: none; font-weight: 600; }
</style>
</head>
<body>
<main>
  <img src="../covers/$id.jpg" alt="$(Html $title) cover art">
  <h1>$(Html $title)</h1>
  <p>$(Html $artist) &middot; $(Html $album)</p>
$lenLine  <p>Open the player to listen.</p>
  <a href="$listenUrl">Open the player</a>
</main>
</body>
</html>
"@
  [System.IO.File]::WriteAllText((Join-Path $tracksDir "$id.html"), $html, $utf8)
}

$catalog = Get-Content (Join-Path $root 'catalog.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$various = Get-Content (Join-Path $root 'various-artists.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$defaultArtist = $catalog.profile.name
$tracks = @()
if ($catalog.tracks) { $tracks += $catalog.tracks }
if ($various.tracks) { $tracks += $various.tracks }

$count = 0
foreach ($t in $tracks) {
  $artist = if ($t.artist) { $t.artist } else { $defaultArtist }
  $album = if ($t.album) { $t.album } else { 'Single' }
  Make-Card $t.cover $t.title $artist $album (Join-Path $coversDir "$($t.id).jpg")
  Make-Page $t $artist $SiteBase
  $count++
}

$today = (Get-Date).ToUniversalTime().ToString('yyyy-MM-dd')
$ids = @($tracks | ForEach-Object { $_.id })
$index = [ordered]@{ generated = $today; ids = $ids } | ConvertTo-Json -Compress
[System.IO.File]::WriteAllText((Join-Path $tracksDir 'share-pages.json'), $index, $utf8)

$sb = New-Object System.Text.StringBuilder
[void]$sb.AppendLine('<?xml version="1.0" encoding="UTF-8"?>')
[void]$sb.AppendLine('<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">')
$homeUrl = "$SiteBase/"
[void]$sb.AppendLine("  <url><loc>$(XmlEscape $homeUrl)</loc><lastmod>$today</lastmod></url>")
foreach ($t in $tracks) {
  $pageUrl = "$SiteBase/tracks/$($t.id).html"
  [void]$sb.AppendLine("  <url><loc>$(XmlEscape $pageUrl)</loc><lastmod>$today</lastmod></url>")
}
[void]$sb.AppendLine('</urlset>')
[System.IO.File]::WriteAllText((Join-Path $root 'sitemap.xml'), $sb.ToString(), $utf8)

$robots = "User-agent: *`nAllow: /`nDisallow: /studio.html`n`nSitemap: $SiteBase/sitemap.xml`n"
[System.IO.File]::WriteAllText((Join-Path $root 'robots.txt'), $robots, $utf8)

Write-Host ("Built $count share pages, cards, sitemap.xml and robots.txt.")
