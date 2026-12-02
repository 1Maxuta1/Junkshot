# Boost icons in three tiers, richer each step, into assets/icons.
#   clock: a stopwatch with a lightning bolt (machine x2)    boot: a winged running shoe (run x1.5)
#   tier 1 steel, tier 2 gold with flames, tier 3 diamond with a rainbow halo, a crown and sparkles
# Run:  powershell -File tools/icons/make-boost-icons.ps1
Add-Type -AssemblyName System.Drawing

$out = Join-Path $PSScriptRoot "..\..\assets\icons"
New-Item -ItemType Directory -Force $out | Out-Null

function P($x, $y) { New-Object System.Drawing.PointF $x, $y }
function Hex($text) { [System.Drawing.ColorTranslator]::FromHtml($text) }
function Grad($x, $y, $w, $h, $a, $b, $angle) {
    New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.Rectangle $x, $y, $w, $h), (Hex $a), (Hex $b), $angle
}

function New-BoostIcon($file, $kind, $tier, $label) {
    $bmp = New-Object System.Drawing.Bitmap 512, 512
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $g.TextRenderingHint = 'AntiAliasGridFit'
    $ink = [System.Drawing.Color]::FromArgb(255, 18, 22, 56)

    $backs = if ($kind -ne "boot") { @(@("#7B5CFF", "#22106A"), @("#FF9A2E", "#6A1060"), @("#FF4FC8", "#120838")) } else { @(@("#3EE08A", "#0B4A3A"), @("#2EC8FF", "#0B2F6A"), @("#FFD23C", "#0B5A44")) }
    $c = $backs[$tier - 1]
    $g.FillRectangle((Grad 0 0 512 512 $c[0] $c[1] 90.0), 0, 0, 512, 512)
    $rays = 8 + $tier * 4
    $ray = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb((14 + $tier * 10), 255, 255, 255))
    for ($i = 0; $i -lt $rays; $i++) { $g.FillPie($ray, -150, -150, 812, 812, ($i * 360 / $rays), 11) }

    $cx = 256; $cy = 230
    if ($tier -eq 3) {
        $hues = @("#FF4D4D", "#FFA22E", "#FFE83A", "#47E06A", "#3EC6FF", "#6A6BFF", "#D45CFF")
        for ($i = 0; $i -lt 7; $i++) {
            $g.DrawArc((New-Object System.Drawing.Pen (Hex $hues[$i]), 12), (66 + $i * 10), (40 + $i * 10), (380 - $i * 20), (380 - $i * 20), 180, 180)
        }
    }
    if ($tier -ge 2) {
        $flame = Grad 0 120 512 260 "#FFE14A" "#FF3A1A" 90.0
        for ($i = 0; $i -lt 7; $i++) {
            $x = 130 + $i * 42
            $h = 150 + (($i * 37) % 60)
            $g.FillPolygon($flame, [System.Drawing.PointF[]]@((P ($x - 26) 380), (P ($x + 6) (380 - $h)), (P ($x + 30) 380)))
        }
    }

    $metal = @(@("#F4F8FF", "#8E9BB8"), @("#FFE680", "#D9830E"), @("#E8FBFF", "#7FD8FF"))[$tier - 1]
    $body = Grad 80 60 352 340 $metal[0] $metal[1] 60.0
    $thick = New-Object System.Drawing.Pen $ink, 12
    $thick.LineJoin = 'Round'
    if ($kind -eq "hourglass") {
        # glossy hourglass: frame plates and pillars, two glass bulbs, glowing sand running down
        $sand = @(@("#7FE3FF", "#2E8BFF"), @("#FFE36A", "#FF7A1A"), @("#FF7AD9", "#7A5CFF"))[$tier - 1]
        $glow = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(70, (Hex $sand[0])))
        $g.FillEllipse($glow, 96, 40, 320, 340)
        $top = 62; $bottom = 368; $mid = 215; $w = 118
        # glass
        $glass = New-Object System.Drawing.Drawing2D.GraphicsPath
        $glass.AddBezier((256 - $w), ($top + 22), (256 - $w), ($mid - 40), (256 - 14), ($mid - 26), (256 - 14), $mid)
        $glass.AddBezier((256 - 14), $mid, (256 - 14), ($mid + 26), (256 - $w), ($bottom - 62), (256 - $w), ($bottom - 22))
        $glass.AddLine((256 - $w), ($bottom - 22), (256 + $w), ($bottom - 22))
        $glass.AddBezier((256 + $w), ($bottom - 22), (256 + $w), ($bottom - 62), (256 + 14), ($mid + 26), (256 + 14), $mid)
        $glass.AddBezier((256 + 14), $mid, (256 + 14), ($mid - 26), (256 + $w), ($mid - 40), (256 + $w), ($top + 22))
        $glass.CloseFigure()
        $g.FillPath((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(245, 232, 246, 255))), $glass)
        # sand: a little left on top, a heap below, a thin falling stream
        $sandBrush = Grad 100 100 312 260 $sand[0] $sand[1] 90.0
        $upper = New-Object System.Drawing.Drawing2D.GraphicsPath
        $upper.AddBezier((256 - 70), ($mid - 58), (256 - 40), ($mid - 30), (256 - 10), ($mid - 12), 256, ($mid - 4))
        $upper.AddBezier(256, ($mid - 4), (256 + 10), ($mid - 12), (256 + 40), ($mid - 30), (256 + 70), ($mid - 58))
        $upper.CloseFigure()
        $g.FillPath($sandBrush, $upper)
        $g.FillRectangle($sandBrush, 250, $mid, 12, 110)
        $heap = New-Object System.Drawing.Drawing2D.GraphicsPath
        $heap.AddBezier((256 - $w + 8), ($bottom - 24), (256 - 70), ($bottom - 60), (256 - 30), ($bottom - 96), 256, ($bottom - 100))
        $heap.AddBezier(256, ($bottom - 100), (256 + 30), ($bottom - 96), (256 + 70), ($bottom - 60), (256 + $w - 8), ($bottom - 24))
        $heap.CloseFigure()
        $g.FillPath($sandBrush, $heap)
        # shine on the glass
        $shine = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(200, 255, 255, 255)), 10
        $shine.StartCap = 'Round'; $shine.EndCap = 'Round'
        $g.DrawBezier($shine, (256 - $w + 26), ($top + 40), (256 - $w + 22), ($mid - 60), (256 - 50), ($mid - 40), (256 - 38), ($mid - 26))
        $g.DrawPath((New-Object System.Drawing.Pen $ink, 9), $glass)
        # frame: plates top and bottom, two pillars
        foreach ($y in @(($top - 6), ($bottom - 26))) {
            $g.FillRectangle($body, 110, $y, 292, 34)
            $g.DrawRectangle($thick, 110, $y, 292, 34)
        }
        foreach ($x in @(122, 374)) {
            $g.FillRectangle($body, $x, ($top + 28), 16, ($bottom - $top - 54))
            $g.DrawRectangle((New-Object System.Drawing.Pen $ink, 7), $x, ($top + 28), 16, ($bottom - $top - 54))
        }
        # x2 badge with a lightning bolt
        $g.FillEllipse((Grad 300 250 110 110 "#FFFBD0" "#FFC21A" 90.0), 330, 250, 104, 104)
        $g.DrawEllipse((New-Object System.Drawing.Pen $ink, 8), 330, 250, 104, 104)
        $mark = New-Object System.Drawing.Drawing2D.GraphicsPath
        $center = New-Object System.Drawing.StringFormat
        $center.Alignment = 'Center'; $center.LineAlignment = 'Center'
        $mark.AddString("x2", (New-Object System.Drawing.FontFamily "Segoe UI Black"), 1, 50, (New-Object System.Drawing.RectangleF 330, 252, 104, 104), $center)
        $g.DrawPath((New-Object System.Drawing.Pen $ink, 8), $mark)
        $g.FillPath([System.Drawing.Brushes]::White, $mark)
    } elseif ($kind -eq "clock") {
        $r = 128
        $g.FillRectangle($body, ($cx - 20), ($cy - $r - 40), 40, 30)
        $g.FillEllipse($body, ($cx - 38), ($cy - $r - 64), 76, 30)
        $g.DrawEllipse($thick, ($cx - 38), ($cy - $r - 64), 76, 30)
        $g.FillEllipse($body, ($cx - $r - 14), ($cy - $r - 14), (2 * $r + 28), (2 * $r + 28))
        $g.DrawEllipse($thick, ($cx - $r - 14), ($cy - $r - 14), (2 * $r + 28), (2 * $r + 28))
        $g.FillEllipse((New-Object System.Drawing.SolidBrush (Hex "#16204A")), ($cx - $r + 4), ($cy - $r + 4), (2 * $r - 8), (2 * $r - 8))
        $tick = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(200, 180, 220, 255)), 6
        for ($i = 0; $i -lt 12; $i++) {
            $a = $i * [Math]::PI / 6
            $g.DrawLine($tick, ($cx + [Math]::Sin($a) * ($r - 14)), ($cy - [Math]::Cos($a) * ($r - 14)), ($cx + [Math]::Sin($a) * ($r - 30)), ($cy - [Math]::Cos($a) * ($r - 30)))
        }
        $bolt = [System.Drawing.PointF[]]@((P ($cx + 22) ($cy - 96)), (P ($cx - 46) ($cy + 10)), (P ($cx - 4) ($cy + 10)),
            (P ($cx - 26) ($cy + 100)), (P ($cx + 50) ($cy - 14)), (P ($cx + 6) ($cy - 14)))
        $g.FillPolygon((Grad 180 130 140 200 "#FFFBD0" "#FFC21A" 90.0), $bolt)
        $g.DrawPolygon((New-Object System.Drawing.Pen $ink, 7), $bolt)
    } else {
        # a wing of feathers fanning up and back from the heel
        $wingPen = New-Object System.Drawing.Pen $ink, 6
        $feathers = 3 + $tier
        for ($i = $feathers - 1; $i -ge 0; $i--) {
            $state = $g.Save()
            $g.TranslateTransform(160, 215)
            $g.RotateTransform(-150 + $i * (70 / $feathers))
            $length = 170 - $i * (60 / $feathers)
            $g.FillEllipse([System.Drawing.Brushes]::White, 0, -20, $length, 40)
            $g.DrawEllipse($wingPen, 0, -20, $length, 40)
            $g.Restore($state)
        }
        $shoe = New-Object System.Drawing.Drawing2D.GraphicsPath
        $shoe.AddBezier(100, 300, 110, 200, 180, 170, 240, 190)
        $shoe.AddBezier(240, 190, 290, 210, 300, 250, 400, 270)
        $shoe.AddBezier(400, 270, 450, 280, 450, 330, 410, 340)
        $shoe.AddLine(410, 340, 110, 340)
        $shoe.CloseFigure()
        $g.FillPath($body, $shoe)
        $g.DrawPath($thick, $shoe)
        $g.FillRectangle((New-Object System.Drawing.SolidBrush $ink), 104, 330, 310, 22)
        $lace = New-Object System.Drawing.Pen $ink, 6
        for ($i = 0; $i -lt 3; $i++) { $g.DrawLine($lace, (200 + $i * 24), (212 + $i * 8), (226 + $i * 24), (236 + $i * 8)) }
        for ($i = 0; $i -lt 3; $i++) {
            $speed = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(200, 255, 255, 255)), (16 - $i * 4)
            $speed.StartCap = 'Round'; $speed.EndCap = 'Round'
            $g.DrawLine($speed, (30 + $i * 10), (250 + $i * 34), (80 + $i * 6), (250 + $i * 34))
        }
    }

    if ($tier -eq 3) {
        $crown = [System.Drawing.PointF[]]@((P 196 70), (P 210 22), (P 234 54), (P 256 10), (P 278 54), (P 302 22), (P 316 70))
        $g.FillPolygon((New-Object System.Drawing.SolidBrush (Hex "#FFD23C")), $crown)
        $g.DrawPolygon((New-Object System.Drawing.Pen $ink, 6), $crown)
        $random = New-Object System.Random 3
        for ($i = 0; $i -lt 14; $i++) {
            $s = 8 + $random.Next(12); $x = 40 + $random.Next(430); $y = 30 + $random.Next(330)
            $g.FillPolygon([System.Drawing.Brushes]::White, [System.Drawing.PointF[]]@((P $x ($y - $s)), (P ($x + $s / 4) $y), (P $x ($y + $s)), (P ($x - $s / 4) $y)))
            $g.FillPolygon([System.Drawing.Brushes]::White, [System.Drawing.PointF[]]@((P ($x - $s) $y), (P $x ($y - $s / 4)), (P ($x + $s) $y), (P $x ($y + $s / 4))))
        }
    }

    $ribbon = @(@("#5A6CFF", "#2A2E9A"), @("#FF5A6E", "#B8152C"), @("#FFD23C", "#C8780A"))[$tier - 1]
    $g.FillRectangle((Grad 50 386 412 96 $ribbon[0] $ribbon[1] 90.0), 56, 390, 400, 90)
    $g.DrawRectangle((New-Object System.Drawing.Pen $ink, 8), 56, 390, 400, 90)
    $format = New-Object System.Drawing.StringFormat
    $format.Alignment = 'Center'; $format.LineAlignment = 'Center'
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddString($label, (New-Object System.Drawing.FontFamily "Segoe UI Black"), 1, 58, (New-Object System.Drawing.RectangleF 56, 388, 400, 94), $format)
    $edge = New-Object System.Drawing.Pen $ink, 13
    $edge.LineJoin = 'Round'
    $g.DrawPath($edge, $path)
    $g.FillPath([System.Drawing.Brushes]::White, $path)
    $g.Dispose()
    $bmp.Save((Join-Path $out "$file.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
}

New-BoostIcon "speed_boost" "hourglass" 1 "30 MIN"
New-BoostIcon "speed_boost_3h" "hourglass" 2 "3 HOURS"
New-BoostIcon "speed_boost_12h" "hourglass" 3 "12 HOURS"
New-BoostIcon "walk_boost_30m" "boot" 1 "RUN 30 MIN"
New-BoostIcon "walk_boost_3h" "boot" 2 "RUN  3 H"
New-BoostIcon "walk_boost_12h" "boot" 3 "RUN  12 H"
Get-ChildItem $out -Filter "*boost*" | Select-Object Name, Length
