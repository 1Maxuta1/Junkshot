# Badge icons (Roblox shows badges as circles): a medal of the achievement's tier with a symbol.
# Run:  powershell -File tools/icons/make-badge-icons.ps1   -> assets/icons/badge_*.png
Add-Type -AssemblyName System.Drawing

$out = Join-Path $PSScriptRoot "..\..\assets\icons"
New-Item -ItemType Directory -Force $out | Out-Null
function Hex($text) { [System.Drawing.ColorTranslator]::FromHtml($text) }

function New-Badge($file, $tier, $symbol, $word) {
    $bmp = New-Object System.Drawing.Bitmap 512, 512
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $g.TextRenderingHint = 'AntiAliasGridFit'
    $ink = [System.Drawing.Color]::FromArgb(255, 18, 22, 56)
    $back = @(@("#3A7BD5", "#0E2A66"), @("#4AA7FF", "#143A86"), @("#8A4DFF", "#2A0E70"), @("#FF4FC8", "#20104A"))[$tier - 1]
    $square = New-Object System.Drawing.Rectangle 0, 0, 512, 512
    $fill = New-Object System.Drawing.Drawing2D.LinearGradientBrush $square, (Hex $back[0]), (Hex $back[1]), 90.0
    $g.FillRectangle($fill, $square)
    $ray = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(30, 255, 255, 255))
    for ($i = 0; $i -lt 16; $i++) { $g.FillPie($ray, -150, -150, 812, 812, ($i * 22.5), 10) }
    $metal = @(@("#FFD2A8", "#B8642E"), @("#FFFFFF", "#9AA8C0"), @("#FFF0A0", "#E0960E"), @("#E8FBFF", "#5CC8FF"))[$tier - 1]
    $rim = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.Rectangle 60, 60, 392, 392), (Hex $metal[0]), (Hex $metal[1]), 60.0
    $g.FillEllipse($rim, 66, 66, 380, 380)
    $g.DrawEllipse((New-Object System.Drawing.Pen $ink, 12), 66, 66, 380, 380)
    $inner = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.Rectangle 100, 100, 312, 312), (Hex $metal[1]), (Hex $metal[0]), 60.0
    $g.FillEllipse($inner, 106, 106, 300, 300)
    $g.DrawEllipse((New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(160, 255, 255, 255)), 6), 106, 106, 300, 300)
    for ($i = 0; $i -lt (4 + $tier * 2); $i++) {
        $a = $i * 2 * [Math]::PI / (4 + $tier * 2)
        $x = 256 + [Math]::Sin($a) * 170; $y = 256 - [Math]::Cos($a) * 170
        $g.FillEllipse([System.Drawing.Brushes]::White, ($x - 8), ($y - 8), 16, 16)
    }
    $format = New-Object System.Drawing.StringFormat
    $format.Alignment = 'Center'; $format.LineAlignment = 'Center'
    foreach ($line in @(@($symbol, 150, 216), @($word, 46, 340))) {
        $path = New-Object System.Drawing.Drawing2D.GraphicsPath
        $path.AddString($line[0], (New-Object System.Drawing.FontFamily "Segoe UI Black"), 1, $line[1], (New-Object System.Drawing.RectangleF 40, ($line[2] - 110), 432, 220), $format)
        $edge = New-Object System.Drawing.Pen $ink, 14
        $edge.LineJoin = 'Round'
        $g.DrawPath($edge, $path)
        $g.FillPath([System.Drawing.Brushes]::White, $path)
    }
    $g.Dispose()
    $bmp.Save((Join-Path $out "$file.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

New-Badge "badge_first_find" 1 ([string][char]0x2605) "FIRST FIND"
New-Badge "badge_first_craft" 1 ([string][char]0x2692) "INVENTOR"
New-Badge "badge_champion" 3 "1" "CHAMPION"
New-Badge "badge_mythic_hunter" 4 ([string][char]0x2666) "MYTHIC"
New-Badge "badge_level_10" 2 "10" "RISING STAR"
Get-ChildItem $out -Filter "badge_*" | Select-Object Name, Length
