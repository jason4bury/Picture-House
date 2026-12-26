# Picture House, part 11 of 20: Tonight's Pick and the dice.
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.

# =====================================================================================
#  Tonight's Pick
# =====================================================================================
function Get-ChipTag($panel) {
    foreach ($c in $panel.Children) { if ($c -is [Windows.Controls.RadioButton] -and $c.IsChecked) { return [string]$c.Tag } }
    return ''
}
function Get-ChipRange($panel) {
    $t = Get-ChipTag $panel
    if ($t -match '^(\d+)-(\d+)$') { return @([int]$Matches[1], [int]$Matches[2]) }
    return $null
}

function Get-PickPool {
    $shelf = Get-ChipTag $UI.wpPickShelf
    $len = Get-ChipRange $UI.wpPickLen
    $era = Get-ChipRange $UI.wpPickEra
    $from = Get-ChipTag $UI.wpPickFrom
    $pool = New-Object Collections.Generic.List[object]
    foreach ($v in (Get-VisibleViews)) {
        if ($shelf -and -not ($v.Shelf -eq $shelf -or $v.Shelf.StartsWith($shelf + ' › '))) { continue }
        if ($len -and ($v.Runtime -le 0 -or $v.Runtime -lt $len[0] -or $v.Runtime -gt $len[1])) { continue }
        if ($era -and ($v.Year -le 0 -or $v.Year -lt $era[0] -or $v.Year -gt $era[1])) { continue }
        if ($from -eq 'unw' -and $v.Watched) { continue }
        if ($from -eq 'list' -and -not $v.Watchlist) { continue }
        if ($from -eq 'fav' -and -not $v.Fav) { continue }
        if ($Script:PickSkip -contains $v.Key) { continue }
        $pool.Add($v)
    }
    return , $pool
}
$Script:PickSkip = @()
$Script:PickAlts = @()
$Script:Rng = New-Object Random

function Update-PickPoolText {
    $pool = Get-PickPool
    $n = $pool.Count + @($Script:PickSkip).Count
    $UI.txtPickPoolNum.Text = '{0:N0}' -f $n
    $words = $(if ($n -eq 1) { 'FILM IN THE HAT' } else { 'FILMS IN THE HAT' })
    $UI.txtPickPool.Text = (($words -split ' ') | ForEach-Object { $_.ToCharArray() -join ' ' }) -join '     '   # spaced-out capitals
}

function Reset-PickChoices {
    $Script:Loading = $true
    try {
        foreach ($wp in @($UI.wpPickShelf, $UI.wpPickLen, $UI.wpPickEra)) { if ($wp.Children.Count) { $wp.Children[0].IsChecked = $true } }
        $UI.rbFromUnw.IsChecked = $true
    } finally { $Script:Loading = $false }
    $Script:PickSkip = @()
    Update-PickPoolText
}

function On-PickFilterChanged { if ($Script:Loading) { return }; $Script:PickSkip = @(); Update-PickPoolText }

function Fill-PickShelves([string]$want) {
    if (-not $want) { $want = Get-ChipTag $UI.wpPickShelf }
    $names = @(Get-ShelfList | ForEach-Object { [string]$_['Name'] } | Where-Object { $_ -and $_ -notmatch ' › ' -and -not (Test-Hidden $_ (Get-HiddenSet)) })
    if ($want -and $names -notcontains $want) { $names += $want }   # a sub-shelf picked from the rail
    $Script:Loading = $true
    try {
        $UI.wpPickShelf.Children.Clear()
        foreach ($n in @('') + $names) {
            $rb = New-Object Windows.Controls.RadioButton
            $rb.GroupName = 'pshelf'; $rb.Style = $Window.FindResource('PickChip'); $rb.Tag = $n
            $rb.Content = $(if ($n) { $n } else { 'Any' })
            $rb.IsChecked = ($n -eq $want)
            $rb.Add_Checked({ On-PickFilterChanged })
            [void]$UI.wpPickShelf.Children.Add($rb)
        }
    } finally { $Script:Loading = $false }
}

function Get-PickWeighted($pool, [int]$count) {
    # watchlist, favourite and well-rated films get a few more tickets
    $left = New-Object Collections.Generic.List[object]; foreach ($v in $pool) { $left.Add($v) }
    $out = @()
    while ($out.Count -lt $count -and $left.Count -gt 0) {
        $total = 0.0; $w = New-Object 'Collections.Generic.List[double]'
        foreach ($v in $left) { $x = 1.0; if ($v.Watchlist) { $x += 2.0 }; if ($v.Fav) { $x += 0.5 }; $x += [math]::Max([double]0, [double]$v.Rating - 5.0) / 2.0; $w.Add($x); $total += $x }
        $r = $Script:Rng.NextDouble() * $total; $acc = 0.0; $idx = $left.Count - 1
        for ($i = 0; $i -lt $left.Count; $i++) { $acc += $w[$i]; if ($acc -ge $r) { $idx = $i; break } }
        $out += $left[$idx]; $left.RemoveAt($idx)
    }
    return , $out
}

function Show-PickCard($v) {
    $UI.bdPickPoster.Visibility = 'Visible'
    $UI.ibPickPoster.ImageSource = Load-Bitmap $v.Poster 450
    $UI.txtPickPosterTitle.Text = $v.Title
    $UI.txtPickTitle.Text = $v.Title; $UI.txtPickTitle.FontStyle = [Windows.FontStyles]::Normal; $UI.txtPickTitle.Foreground = $Window.FindResource('Cream')
    $bits = @(); if ($v.Year) { $bits += [string]$v.Year }; if ($v.RuntimeText) { $bits += $v.RuntimeText }; if ($v.GenreText) { $bits += $v.GenreText }; if ($v.Rating -gt 0) { $bits += ('★ {0:0.0}' -f $v.Rating) }; $bits += $v.Shelf
    $UI.txtPickMeta.Text = ($bits -join '   ·   ')
    $UI.txtPickPlot.Text = $v.Overview
    $m = $Script:Meta[$v.Key]; $back = $null
    if ($m -and $m['Backdrop']) { $back = Load-Bitmap ([string]$m['Backdrop']) 1200 }
    $UI.imgPickBack.Source = $back
    $UI.wpPickButtons.Visibility = 'Visible'
    $UI.btnPickList.Content = $(if ($v.Watchlist) { '⌚  On your watchlist' } else { '⌚  Save to watchlist' })
    $Script:PickKey = $v.Key
    $UI.icPickAlt.ItemsSource = @($Script:PickAlts)
    $UI.spPickAlt.Visibility = $(if (@($Script:PickAlts).Count) { 'Visible' } else { 'Collapsed' })
}

function Reset-PickCard([string]$msg = 'Roll the dice and let fate choose.') {
    $UI.bdPickPoster.Visibility = 'Collapsed'; $UI.ibPickPoster.ImageSource = $null; $UI.imgPickBack.Source = $null
    $UI.txtPickRolled.Text = "T O N I G H T ' S    P I C T U R E"
    $UI.txtPickTitle.Text = $msg; $UI.txtPickTitle.FontStyle = [Windows.FontStyles]::Italic; $UI.txtPickTitle.Foreground = (New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromArgb(0xC9, 0xF6, 0xEB, 0xD9)))
    $UI.txtPickMeta.Text = ''; $UI.txtPickPlot.Text = ''; $UI.wpPickButtons.Visibility = 'Collapsed'
    $UI.icPickAlt.ItemsSource = $null; $UI.spPickAlt.Visibility = 'Collapsed'
    $UI.txtDiceHint.Text = 'Click the dice to roll'
    $Script:PickKey = $null; $Script:PickAlts = @()
}

function Swap-PickAlt([string]$key) {
    $alt = @($Script:PickAlts | Where-Object { $_.Key -eq $key }); if (-not $alt.Count) { return }
    $cur = $Script:ViewByKey[$Script:PickKey]
    $Script:PickAlts = @($Script:PickAlts | ForEach-Object { if ($_.Key -eq $key) { if ($cur) { $cur } } else { $_ } })
    Show-PickCard $alt[0]
    $UI.txtPickRolled.Text = "T O N I G H T ' S    P I C T U R E"
}

# ---------- the dice: a real 3D cube (Viewport3D) that tumbles and lands on a face ----------
function New-DiceFace([int]$n) {
    $sz = 256
    $dv = New-Object Windows.Media.DrawingVisual
    $dc = $dv.RenderOpen()
    $edge = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(0xD9, 0xC8, 0xA8))
    $face = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(0xF8, 0xEF, 0xDF))
    $pip = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(0xC8, 0x43, 0x2B))
    $dc.DrawRectangle($edge, $null, (New-Object Windows.Rect 0, 0, $sz, $sz))
    $dc.DrawRoundedRectangle($face, $null, (New-Object Windows.Rect 7, 7, ($sz - 14), ($sz - 14)), 38, 38)
    $g = @(66.0, 128.0, 190.0)
    $pat = @{ 1 = '11'; 2 = '00 22'; 3 = '00 11 22'; 4 = '00 20 02 22'; 5 = '00 20 11 02 22'; 6 = '00 01 02 20 21 22' }
    foreach ($p in ($pat[$n] -split ' ')) {
        $cx = $g[[int]::Parse($p.Substring(0, 1))]; $cy = $g[[int]::Parse($p.Substring(1, 1))]
        $dc.DrawEllipse($pip, $null, (New-Object Windows.Point $cx, $cy), 23.0, 23.0)
    }
    $dc.Close()
    $bmp = New-Object Windows.Media.Imaging.RenderTargetBitmap $sz, $sz, 96, 96, ([Windows.Media.PixelFormats]::Pbgra32)
    $bmp.Render($dv); $bmp.Freeze()
    $br = New-Object Windows.Media.ImageBrush $bmp; $br.Freeze()
    return $br
}

function New-V3([double]$x, [double]$y, [double]$z) { return (New-Object Windows.Media.Media3D.Vector3D $x, $y, $z) }
function Get-UnitV3($v) {
    $l = [math]::Sqrt($v.X * $v.X + $v.Y * $v.Y + $v.Z * $v.Z)
    if ($l -lt 0.0001) { return (New-V3 0.6 0.8 0) }
    return (New-V3 ($v.X / $l) ($v.Y / $l) ($v.Z / $l))
}
function New-Fade([double]$from, [double]$to, [int]$ms) {
    $a = New-Object Windows.Media.Animation.DoubleAnimation
    if ($from -ge 0) { $a.From = $from }
    $a.To = $to; $a.Duration = New-Object Windows.Duration ([TimeSpan]::FromMilliseconds($ms))
    return $a
}

function Init-Dice {
    $vp = New-Object Windows.Controls.Viewport3D
    $cam = New-Object Windows.Media.Media3D.PerspectiveCamera
    $cam.Position = New-Object Windows.Media.Media3D.Point3D 0, 0, 8.6
    $cam.LookDirection = New-V3 0 0 -1; $cam.UpDirection = New-V3 0 1 0; $cam.FieldOfView = 26
    $vp.Camera = $cam
    $grp = New-Object Windows.Media.Media3D.Model3DGroup
    [void]$grp.Children.Add((New-Object Windows.Media.Media3D.AmbientLight ([Windows.Media.Color]::FromRgb(0x9A, 0x9A, 0x9A))))
    [void]$grp.Children.Add((New-Object Windows.Media.Media3D.DirectionalLight ([Windows.Media.Color]::FromRgb(0x80, 0x80, 0x80)), (New-V3 -0.4 -0.6 -1)))
    # face number -> normal, right, up (right x up = normal); opposite faces add up to 7
    $faces = @(
        @(1, (New-V3 0 0 1), (New-V3 1 0 0), (New-V3 0 1 0)),
        @(6, (New-V3 0 0 -1), (New-V3 -1 0 0), (New-V3 0 1 0)),
        @(2, (New-V3 1 0 0), (New-V3 0 0 -1), (New-V3 0 1 0)),
        @(5, (New-V3 -1 0 0), (New-V3 0 0 1), (New-V3 0 1 0)),
        @(3, (New-V3 0 1 0), (New-V3 1 0 0), (New-V3 0 0 -1)),
        @(4, (New-V3 0 -1 0), (New-V3 1 0 0), (New-V3 0 0 1)))
    foreach ($f in $faces) {
        $nrm = $f[1]; $r = $f[2]; $u = $f[3]
        $m = New-Object Windows.Media.Media3D.MeshGeometry3D
        foreach ($c in @(@(-1, -1), @(1, -1), @(1, 1), @(-1, 1))) {
            $v = $nrm + ($r * [double]$c[0]) + ($u * [double]$c[1])
            [void]$m.Positions.Add((New-Object Windows.Media.Media3D.Point3D $v.X, $v.Y, $v.Z))
        }
        foreach ($t in @(@(0, 1), @(1, 1), @(1, 0), @(0, 0))) { [void]$m.TextureCoordinates.Add((New-Object Windows.Point $t[0], $t[1])) }
        foreach ($i in 0, 1, 2, 0, 2, 3) { [void]$m.TriangleIndices.Add($i) }
        $mat = New-Object Windows.Media.Media3D.DiffuseMaterial (New-DiceFace $f[0])
        [void]$grp.Children.Add((New-Object Windows.Media.Media3D.GeometryModel3D $m, $mat))
    }
    $Script:DiceRot = New-Object Windows.Media.Media3D.QuaternionRotation3D ([Windows.Media.Media3D.Quaternion]::Identity)
    $Script:DiceLift = New-Object Windows.Media.Media3D.TranslateTransform3D 0, 0, 0
    $tg = New-Object Windows.Media.Media3D.Transform3DGroup
    [void]$tg.Children.Add((New-Object Windows.Media.Media3D.RotateTransform3D $Script:DiceRot))
    [void]$tg.Children.Add((New-Object Windows.Media.Media3D.RotateTransform3D (New-Object Windows.Media.Media3D.AxisAngleRotation3D (New-V3 1 0 0), 22)))
    [void]$tg.Children.Add((New-Object Windows.Media.Media3D.RotateTransform3D (New-Object Windows.Media.Media3D.AxisAngleRotation3D (New-V3 0 1 0), -28)))
    [void]$tg.Children.Add($Script:DiceLift)
    $grp.Transform = $tg
    $mv = New-Object Windows.Media.Media3D.ModelVisual3D; $mv.Content = $grp
    [void]$vp.Children.Add($mv)
    $UI.bdDice.Child = $vp
    # which way to turn the cube so a face ends up at the front
    $Q = { param($ax, $deg) New-Object Windows.Media.Media3D.Quaternion $ax, ([double]$deg) }
    $Script:DiceTargets = @{
        1 = [Windows.Media.Media3D.Quaternion]::Identity
        6 = (& $Q (New-V3 0 1 0) 180); 2 = (& $Q (New-V3 0 1 0) -90); 5 = (& $Q (New-V3 0 1 0) 90)
        3 = (& $Q (New-V3 1 0 0) 90); 4 = (& $Q (New-V3 1 0 0) -90)
    }
    $Script:DiceRot.Quaternion = $Script:DiceTargets[5]
}

$Script:DiceTimer = New-Object Windows.Threading.DispatcherTimer
$Script:DiceTimer.Interval = [TimeSpan]::FromMilliseconds(15)
$Script:Dice = $null
$Script:DiceTimer.Add_Tick({
    $d = $Script:Dice; if (-not $d) { $Script:DiceTimer.Stop(); return }
    $t = $d.Clock.Elapsed.TotalSeconds
    $dt = $t - $d.Last; $d.Last = $t
    $spinEnd = 1.0; $total = 1.6
    if ($t -lt $spinEnd) {
        $speed = 1150.0 * (1.0 - $t / 1.25)
        $d.Axis = Get-UnitV3 (New-V3 ($d.Axis.X + ($Script:Rng.NextDouble() - 0.5) * 0.08) ($d.Axis.Y + ($Script:Rng.NextDouble() - 0.5) * 0.08) $d.Axis.Z)
        $step = New-Object Windows.Media.Media3D.Quaternion $d.Axis, ($speed * $dt)
        $Script:DiceRot.Quaternion = [Windows.Media.Media3D.Quaternion]::Multiply($step, $Script:DiceRot.Quaternion)
        $d.From = $Script:DiceRot.Quaternion
    } elseif ($t -lt $total) {
        $s = ($t - $spinEnd) / ($total - $spinEnd); $e = 1.0 - [math]::Pow(1.0 - $s, 3.0)
        $Script:DiceRot.Quaternion = [Windows.Media.Media3D.Quaternion]::Slerp($d.From, $d.Target, $e)
    }
    # a little hop off the table and back down
    $hop = [math]::Max([double]0, [math]::Sin([math]::PI * [math]::Min([double]1, $t / 1.25)))
    $Script:DiceLift.OffsetZ = 0.9 * $hop
    if ($t -ge $total) {
        $Script:DiceTimer.Stop()
        $Script:DiceRot.Quaternion = $d.Target; $Script:DiceLift.OffsetZ = 0
        $Script:Dice = $null
        Finish-Roll $d
    }
})

function Start-Spin {
    if ($Script:DiceTimer.IsEnabled) { return }
    if (-not $Script:DiceRot) { Init-Dice }
    if ($Script:PickKey) { $Script:PickSkip += $Script:PickKey }   # rolling again means "not that one tonight"
    $pool = Get-PickPool
    if ($pool.Count -eq 0 -and @($Script:PickSkip).Count) { $Script:PickSkip = @(); $pool = Get-PickPool }
    if ($pool.Count -eq 0) { Reset-PickCard 'Nothing fits — loosen the filters a little.'; return }
    $picks = Get-PickWeighted $pool 4
    $n = $Script:Rng.Next(1, 7)
    $ax = Get-UnitV3 (New-V3 ($Script:Rng.NextDouble() - 0.5) ($Script:Rng.NextDouble() - 0.5) ($Script:Rng.NextDouble() - 0.5))
    $Script:Dice = @{ Clock = [Diagnostics.Stopwatch]::StartNew(); Last = 0.0; Axis = $ax; From = $Script:DiceRot.Quaternion; Target = $Script:DiceTargets[$n]; Number = $n; Picks = $picks }
    $UI.txtDiceHint.Text = 'Rolling…'
    $UI.gdPickResult.BeginAnimation([Windows.UIElement]::OpacityProperty, (New-Fade -1 0.15 250))
    $Script:DiceTimer.Start()
}

function Finish-Roll($d) {
    $picks = @($d.Picks)
    $Script:PickAlts = @($picks | Select-Object -Skip 1)
    Show-PickCard $picks[0]
    $UI.txtPickRolled.Text = "YOU ROLLED A $($d.Number)   ·   TONIGHT'S PICTURE"
    $UI.txtDiceHint.Text = 'Not tonight? Roll again'
    $UI.gdPickResult.BeginAnimation([Windows.UIElement]::OpacityProperty, (New-Fade 0.15 1.0 380))
}

