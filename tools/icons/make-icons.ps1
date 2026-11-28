# Draws the 512x512 icons of the game passes and developer products into assets/icons.
# Run from anywhere:  powershell -File tools/icons/make-icons.ps1
Add-Type -AssemblyName System.Drawing

$out = Join-Path $PSScriptRoot "..\..\assets\icons"
New-Item -ItemType Directory -Force $out | Out-Null

function New-Icon($file, $top, $bottom, $big, $small, $bigSize) {
    $bmp = New-Object System.Drawing.Bitmap 512, 512
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $g.TextRenderingHint = 'AntiAliasGridFit'
    $rect = New-Object System.Drawing.Rectangle 0, 0, 512, 512
    $a = [System.Drawing.ColorTranslator]::FromHtml($top)
    $b = [System.Drawing.ColorTranslator]::FromHtml($bottom)
    $fill = New-Object System.Drawing.Drawing2D.LinearGradientBrush $rect, $a, $b, 90.0
    $g.FillRectangle($fill, $rect)
    # soft light rays and rings (Roblox shows pass icons as circles: keep the content centered)
    $ray = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(28, 255, 255, 255))
    for ($i = 0; $i -lt 12; $i++) { $g.FillPie($ray, -150, -150, 812, 812, ($i * 30), 13) }
    $ring = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(235, 255, 255, 255)), 14
    $g.DrawEllipse($ring, 34, 34, 444, 444)
    $thin = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(120, 24, 44, 86)), 6
    $g.DrawEllipse($thin, 50, 50, 412, 412)

    $format = New-Object System.Drawing.StringFormat
    $format.Alignment = 'Center'
    $format.LineAlignment = 'Center'
    $family = New-Object System.Drawing.FontFamily "Segoe UI Black"
    foreach ($line in @(@($big, $bigSize, 218), @($small, 54, 370))) {
        $path = New-Object System.Drawing.Drawing2D.GraphicsPath
        $box = New-Object System.Drawing.RectangleF 20, ($line[2] - 110), 472, 220
        $path.AddString($line[0], $family, 1, $line[1], $box, $format)
        $edge = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255, 24, 44, 86)), 16
        $edge.LineJoin = 'Round'
        $g.DrawPath($edge, $path)
        $g.FillPath([System.Drawing.Brushes]::White, $path)
        $path.Dispose()
    }
    $g.Dispose()
    $bmp.Save((Join-Path $out "$file.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

$star = [string][char]0x2605
$bolt = [string][char]0x26A1
$snow = [string][char]0x2744
New-Icon "starter_pack" "#FFB43C" "#E0631A" $star "STARTER" 220
New-Icon "fast_machine" "#52C8FF" "#1F5FD6" $bolt "FASTER" 220
New-Icon "aurora_pass" "#6EF2C8" "#6A3FD0" $snow "AURORA" 230
foreach ($h in 1..6) { New-Icon "skip_${h}h" "#40D8C0" "#136E80" "${h}H" "FINISH" 190 }
New-Icon "klunks_5k" "#FFE069" "#D08A10" "5K" "KLUNKS" 180
New-Icon "klunks_25k" "#FFD24A" "#C4700C" "25K" "KLUNKS" 170
New-Icon "klunks_100k" "#FFC52E" "#A8520A" "100K" "KLUNKS" 140
New-Icon "speed_boost" "#C58CFF" "#5B2BB5" "x2" "30 MIN" 200
Get-ChildItem $out | Select-Object Name, Length
