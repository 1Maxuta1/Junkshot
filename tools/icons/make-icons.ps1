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
# skip_1h .. skip_6h: New-ClockIcon below
New-Icon "klunks_5k" "#FFE069" "#D08A10" "5K" "KLUNKS" 180
New-Icon "klunks_25k" "#FFD24A" "#C4700C" "25K" "KLUNKS" 170
New-Icon "klunks_100k" "#FFC52E" "#A8520A" "100K" "KLUNKS" 140
# speed_boost and the other boosts: make-boost-icons.ps1


# Trails: glowing ribbons sweeping to a bright orb, more of them for the dearer ones.
function New-TrailIcon($file, $top, $bottom, $colors, $word) {
    $bmp = New-Object System.Drawing.Bitmap 512, 512
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $g.TextRenderingHint = 'AntiAliasGridFit'
    $rect = New-Object System.Drawing.Rectangle 0, 0, 512, 512
    $fill = New-Object System.Drawing.Drawing2D.LinearGradientBrush $rect, ([System.Drawing.ColorTranslator]::FromHtml($top)), ([System.Drawing.ColorTranslator]::FromHtml($bottom)), 90.0
    $g.FillRectangle($fill, $rect)
    $n = $colors.Count
    for ($i = 0; $i -lt $n; $i++) {
        $c = [System.Drawing.ColorTranslator]::FromHtml($colors[$i])
        $y = 236 + ($i - ($n - 1) / 2.0) * (170.0 / $n)
        foreach ($layer in @(@(40, 70), @(22, 150), @(9, 255))) {
            $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb($layer[1], $c)), ($layer[0] * (4.0 / ($n + 2)) + 4)
            $pen.StartCap = 'Round'
            $pen.EndCap = 'Round'
            $g.DrawBezier($pen, 60, ($y + ($y - 236) * 0.8), 170, ($y + 95), 270, ($y - 100), 392, 236)
        }
    }
    $glow = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(90, 255, 255, 255))
    $g.FillEllipse($glow, 352, 196, 82, 82)
    $g.FillEllipse([System.Drawing.Brushes]::White, 368, 212, 50, 50)
    $random = New-Object System.Random 7
    for ($i = 0; $i -lt (10 + $n * 5); $i++) {
        $s = 4 + $random.Next(10)
        $g.FillEllipse([System.Drawing.Brushes]::White, (80 + $random.Next(340)), (90 + $random.Next(260)), $s, $s)
    }
    $ring = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(235, 255, 255, 255)), 14
    $g.DrawEllipse($ring, 34, 34, 444, 444)
    $format = New-Object System.Drawing.StringFormat
    $format.Alignment = 'Center'
    $format.LineAlignment = 'Center'
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddString($word, (New-Object System.Drawing.FontFamily "Segoe UI Black"), 1, 62, (New-Object System.Drawing.RectangleF 20, 320, 472, 110), $format)
    $edge = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(255, 20, 22, 50)), 16
    $edge.LineJoin = 'Round'
    $g.DrawPath($edge, $path)
    $g.FillPath([System.Drawing.Brushes]::White, $path)
    $g.Dispose()
    $bmp.Save((Join-Path $out "$file.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

New-TrailIcon "trail_frost" "#2D6FC4" "#0C1E4A" @("#BEF0FF", "#50A0FF") "FROST"
New-TrailIcon "trail_flame" "#9A2A12" "#2A0606" @("#FFE65A", "#FF8C1E", "#DC2814") "FLAME"
New-TrailIcon "trail_galaxy" "#4A2090" "#0C0424" @("#503CFF", "#78DCFF", "#D250FF", "#FF5AB4") "GALAXY"
New-TrailIcon "trail_rainbow" "#6A2080" "#140832" @("#FF3C3C", "#FF9628", "#FFE632", "#3CDC5A", "#32C8FF", "#5064FF", "#C850FF") "ROYAL"



# Finish Now: a shiny stopwatch whose hand sweeps forward, speed lines and the hours on a ribbon.
function New-ClockIcon($file, $hours) {
    $bmp = New-Object System.Drawing.Bitmap 512, 512
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $g.TextRenderingHint = 'AntiAliasGridFit'
    $rect = New-Object System.Drawing.Rectangle 0, 0, 512, 512
    $back = New-Object System.Drawing.Drawing2D.LinearGradientBrush $rect, ([System.Drawing.ColorTranslator]::FromHtml("#2BD6C4")), ([System.Drawing.ColorTranslator]::FromHtml("#0B3E7A")), 90.0
    $g.FillRectangle($back, $rect)
    $ray = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(24, 255, 255, 255))
    for ($i = 0; $i -lt 12; $i++) { $g.FillPie($ray, -150, -150, 812, 812, ($i * 30), 12) }
    # speed lines to the left
    for ($i = 0; $i -lt 4; $i++) {
        $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(150 - $i * 25, 255, 255, 255)), (18 - $i * 3)
        $pen.StartCap = 'Round'; $pen.EndCap = 'Round'
        $y = 170 + $i * 52
        $g.DrawLine($pen, (40 + $i * 12), $y, (120 + $i * 6), $y)
    }
    $cx = 270; $cy = 236; $r = 150
    $ink = [System.Drawing.Color]::FromArgb(255, 18, 32, 70)
    # crown button and side buttons
    $gold = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.Rectangle 0, 40, 512, 80), ([System.Drawing.ColorTranslator]::FromHtml("#FFE680")), ([System.Drawing.ColorTranslator]::FromHtml("#E39A12")), 90.0
    $g.FillRectangle($gold, ($cx - 22), ($cy - $r - 44), 44, 34)
    $g.FillEllipse($gold, ($cx - 42), ($cy - $r - 70), 84, 34)
    $g.DrawEllipse((New-Object System.Drawing.Pen $ink, 8), ($cx - 42), ($cy - $r - 70), 84, 34)
    # case
    $case = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.Rectangle ($cx - $r), ($cy - $r), (2 * $r), (2 * $r)), ([System.Drawing.ColorTranslator]::FromHtml("#FFE680")), ([System.Drawing.ColorTranslator]::FromHtml("#D9830E")), 60.0
    $g.FillEllipse($case, ($cx - $r - 14), ($cy - $r - 14), (2 * $r + 28), (2 * $r + 28))
    $g.DrawEllipse((New-Object System.Drawing.Pen $ink, 12), ($cx - $r - 14), ($cy - $r - 14), (2 * $r + 28), (2 * $r + 28))
    # face
    $face = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.Rectangle ($cx - $r), ($cy - $r), (2 * $r), (2 * $r)), ([System.Drawing.Color]::White), ([System.Drawing.ColorTranslator]::FromHtml("#CFEAFF")), 90.0
    $g.FillEllipse($face, ($cx - $r + 6), ($cy - $r + 6), (2 * $r - 12), (2 * $r - 12))
    # the swept part of the hour, glowing
    $sweep = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(110, 43, 214, 196))
    $g.FillPie($sweep, ($cx - $r + 26), ($cy - $r + 26), (2 * $r - 52), (2 * $r - 52), -90, ($hours * 60))
    # ticks
    for ($i = 0; $i -lt 12; $i++) {
        $a = $i * [Math]::PI / 6
        $len = if ($i % 3 -eq 0) { 26 } else { 14 }
        $w = if ($i % 3 -eq 0) { 9 } else { 5 }
        $p = New-Object System.Drawing.Pen $ink, $w
        $p.StartCap = 'Round'; $p.EndCap = 'Round'
        $g.DrawLine($p, ($cx + [Math]::Sin($a) * ($r - 22)), ($cy - [Math]::Cos($a) * ($r - 22)), ($cx + [Math]::Sin($a) * ($r - 22 - $len)), ($cy - [Math]::Cos($a) * ($r - 22 - $len)))
    }
    # the hand, pointing where the sweep ends, and a fast-forward arrow at its tip
    $end = ($hours * 60 - 90) * [Math]::PI / 180
    $hand = New-Object System.Drawing.Pen ([System.Drawing.ColorTranslator]::FromHtml("#E8344A")), 14
    $hand.StartCap = 'Round'; $hand.EndCap = 'ArrowAnchor'
    $g.DrawLine($hand, $cx, $cy, ($cx + [Math]::Cos($end) * ($r - 48)), ($cy + [Math]::Sin($end) * ($r - 48)))
    $g.FillEllipse((New-Object System.Drawing.SolidBrush $ink), ($cx - 16), ($cy - 16), 32, 32)
    $g.FillEllipse([System.Drawing.Brushes]::White, ($cx - 6), ($cy - 6), 12, 12)
    # shine
    $shine = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(90, 255, 255, 255))
    $g.FillPie($shine, ($cx - $r + 20), ($cy - $r + 20), (2 * $r - 40), (2 * $r - 40), 200, 70)
    # ribbon with the hours
    $ribbon = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.Rectangle 60, 378, 392, 96), ([System.Drawing.ColorTranslator]::FromHtml("#FF5A6E")), ([System.Drawing.ColorTranslator]::FromHtml("#B8152C")), 90.0
    $g.FillRectangle($ribbon, 70, 382, 372, 92)
    $g.DrawRectangle((New-Object System.Drawing.Pen $ink, 8), 70, 382, 372, 92)
    $format = New-Object System.Drawing.StringFormat
    $format.Alignment = 'Center'; $format.LineAlignment = 'Center'
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddString("-$hours H", (New-Object System.Drawing.FontFamily "Segoe UI Black"), 1, 72, (New-Object System.Drawing.RectangleF 70, 380, 372, 96), $format)
    $edge = New-Object System.Drawing.Pen $ink, 14
    $edge.LineJoin = 'Round'
    $g.DrawPath($edge, $path)
    $g.FillPath([System.Drawing.Brushes]::White, $path)
    $g.Dispose()
    $bmp.Save((Join-Path $out "$file.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}
foreach ($h in 1..6) { New-ClockIcon "skip_${h}h" $h }

Get-ChildItem $out | Select-Object Name, Length
