# Picture House, part 16 of 20: the Stats charts.
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.

# =====================================================================================
#  Stats charts (donuts, rings, columns, growth line, histograms) — drawn as WPF shapes
# =====================================================================================
$Inv = [Globalization.CultureInfo]::InvariantCulture
function N([double]$d) { return $d.ToString('0.##', $Inv) }
function X([string]$s) { return [Security.SecurityElement]::Escape([string]$s) }
$XNS = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"'

$ChartStyles = @'
<Style TargetType="Path"><Setter Property="Cursor" Value="Hand"/><Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Opacity" Value="0.78"/></Trigger></Style.Triggers></Style>
<Style TargetType="Rectangle"><Style.Triggers><Trigger Property="IsMouseOver" Value="True"><Setter Property="Opacity" Value="0.78"/></Trigger></Style.Triggers></Style>
<Style TargetType="ToolTip"><Setter Property="Background" Value="#1F1B17"/><Setter Property="Foreground" Value="#F6EBD9"/><Setter Property="BorderThickness" Value="0"/><Setter Property="Padding" Value="9,5"/></Style>
'@

function New-ChartCard([string]$title, [string]$sub, [string]$body, [int]$span = 1) {
    $subXml = ''; if ($sub) { $subXml = "<TextBlock Text=""$(X $sub)"" Foreground=""#7B7266"" FontSize=""12"" Margin=""0,0,0,10"" TextWrapping=""Wrap""/>" }
    $x = "<Border $XNS Background=""#FFFCF6"" BorderBrush=""#E2D9C9"" BorderThickness=""1"" CornerRadius=""10"" Padding=""18,16"" Margin=""0,0,14,14"">" +
         "<Border.Resources>$ChartStyles</Border.Resources><StackPanel>" +
         "<TextBlock Text=""$(X $title)"" FontFamily=""Georgia"" FontSize=""19"" Margin=""0,0,0,2""/>$subXml$body</StackPanel></Border>"
    try { return [Windows.Markup.XamlReader]::Parse((Convert-PHColour $x)) }
    catch { Write-Log "Chart '$title' failed: $($_.Exception.Message)"; return $null }
}

function Get-ArcPoint([double]$cx, [double]$cy, [double]$r, [double]$deg) {
    $a = ($deg - 90) * [math]::PI / 180
    return (N ($cx + $r * [math]::Cos($a))) + ',' + (N ($cy + $r * [math]::Sin($a)))
}

# Donut with legend. $items = @(@{ Label; Value; Color; Tag })
function New-DonutBody($items, [string]$centreBig, [string]$centreSmall, [string]$unit = 'films', [int]$maxLegend = 11) {
    $items = @($items | Where-Object { [double]$_.Value -gt 0 })
    $total = 0.0; foreach ($i in $items) { $total += [double]$i.Value }
    if ($total -le 0) { return '<TextBlock Text="Nothing to show yet." Foreground="#7B7266" FontStyle="Italic"/>' }
    if ($items.Count -gt $maxLegend + 1) {
        $keep = @($items | Select-Object -First $maxLegend); $rest = 0.0
        foreach ($i in ($items | Select-Object -Skip $maxLegend)) { $rest += [double]$i.Value }
        $items = $keep + @(@{ Label = 'Everything else'; Value = $rest; Color = '#C9BEA9'; Tag = '' })
    }
    $cx = 110; $cy = 110; $outerR = 100; $innerR = 62
    $paths = New-Object Text.StringBuilder
    $start = 0.0
    foreach ($i in $items) {
        $v = [double]$i.Value; $sweep = 360 * $v / $total
        if ($sweep -ge 359.9) { $sweep = 359.9 }
        $end = $start + $sweep
        $large = $(if ($sweep -gt 180) { 1 } else { 0 })
        $gap = $(if ($items.Count -gt 1) { 0.6 } else { 0 })
        $s0 = $start + $gap / 2; $e0 = $end - $gap / 2; if ($e0 -le $s0) { $e0 = $s0 + 0.01 }
        $d = "M $(Get-ArcPoint $cx $cy $outerR $s0) A $outerR,$outerR 0 $large 1 $(Get-ArcPoint $cx $cy $outerR $e0) L $(Get-ArcPoint $cx $cy $innerR $e0) A $innerR,$innerR 0 $large 0 $(Get-ArcPoint $cx $cy $innerR $s0) Z"
        $pct = 100 * $v / $total
        $tip = X ("{0}: {1:N0} {2} ({3:0.#}%)" -f $i.Label, $v, $unit, $pct)
        [void]$paths.Append("<Path Data=""$d"" Fill=""$($i.Color)"" ToolTip=""$tip"" Tag=""$(X $i.Tag)""/>")
        $start = $end
    }
    $legend = New-Object Text.StringBuilder
    foreach ($i in $items) {
        $pct = 100 * [double]$i.Value / $total
        [void]$legend.Append("<Grid Margin=""0,2""><Grid.ColumnDefinitions><ColumnDefinition Width=""16""/><ColumnDefinition Width=""*""/><ColumnDefinition Width=""Auto""/></Grid.ColumnDefinitions>" +
            "<Border Width=""10"" Height=""10"" CornerRadius=""2"" Background=""$($i.Color)"" HorizontalAlignment=""Left""/>" +
            "<TextBlock Grid.Column=""1"" Text=""$(X $i.Label)"" TextTrimming=""CharacterEllipsis"" FontSize=""12.5""/>" +
            "<TextBlock Grid.Column=""2"" Text=""$(X ('{0:N0}  ·  {1:0}%' -f [double]$i.Value, $pct))"" Foreground=""#7B7266"" FontSize=""12"" Margin=""8,0,0,0""/></Grid>")
    }
    return "<Grid><Grid.ColumnDefinitions><ColumnDefinition Width=""220""/><ColumnDefinition Width=""*""/></Grid.ColumnDefinitions>" +
           "<Viewbox Width=""200"" Height=""200"" HorizontalAlignment=""Left""><Canvas Width=""220"" Height=""220"">$paths" +
           "<TextBlock Canvas.Left=""40"" Canvas.Top=""82"" Width=""140"" TextAlignment=""Center"" Text=""$(X $centreBig)"" FontFamily=""Georgia"" FontSize=""$(if ($centreBig.Length -gt 6) { 23 } else { 32 })"" Foreground=""#1F1B16""/>" +
           "<TextBlock Canvas.Left=""40"" Canvas.Top=""124"" Width=""140"" TextAlignment=""Center"" Text=""$(X $centreSmall)"" FontSize=""12"" Foreground=""#7B7266""/></Canvas></Viewbox>" +
           "<StackPanel Grid.Column=""1"" VerticalAlignment=""Center"" Margin=""14,0,0,0"">$legend</StackPanel></Grid>"
}

# One ring gauge (0..1)
function New-RingXml([double]$frac, [string]$color, [string]$big, [string]$label, [string]$sub, [string]$tag = '') {
    $frac = [math]::Max(0.0, [math]::Min(1.0, $frac))
    $cx = 70; $cy = 70; $ringR = 58
    $arc = ''
    if ($frac -ge 0.999) { $arc = "<Ellipse Canvas.Left=""12"" Canvas.Top=""12"" Width=""116"" Height=""116"" Stroke=""$color"" StrokeThickness=""14""/>" }
    elseif ($frac -gt 0.002) {
        $sweep = 360 * $frac; $large = $(if ($sweep -gt 180) { 1 } else { 0 })
        $arc = "<Path Data=""M $(Get-ArcPoint $cx $cy $ringR 0) A $ringR,$ringR 0 $large 1 $(Get-ArcPoint $cx $cy $ringR $sweep)"" Stroke=""$color"" StrokeThickness=""14"" StrokeStartLineCap=""Round"" StrokeEndLineCap=""Round"" Tag=""$(X $tag)"" ToolTip=""$(X $sub)""/>"
    }
    return "<StackPanel Margin=""0,0,10,0"" Width=""150""><Viewbox Width=""130"" Height=""130"" HorizontalAlignment=""Center""><Canvas Width=""140"" Height=""140"">" +
           "<Ellipse Canvas.Left=""12"" Canvas.Top=""12"" Width=""116"" Height=""116"" Stroke=""#EFE6D6"" StrokeThickness=""14""/>$arc" +
           "<TextBlock Canvas.Left=""20"" Canvas.Top=""52"" Width=""100"" TextAlignment=""Center"" Text=""$(X $big)"" FontFamily=""Georgia"" FontSize=""28"" Foreground=""#1F1B16""/></Canvas></Viewbox>" +
           "<TextBlock Text=""$(X $label)"" HorizontalAlignment=""Center"" FontWeight=""SemiBold"" Margin=""0,6,0,0""/>" +
           "<TextBlock Text=""$(X $sub)"" HorizontalAlignment=""Center"" Foreground=""#7B7266"" FontSize=""11.5"" TextAlignment=""Center"" TextWrapping=""Wrap""/></StackPanel>"
}

# Vertical columns. $items = @(@{ Label; Value; Color; Tag; Tip })
function New-ColumnsBody($items, [string]$color, [int]$height = 190, [string]$unit = 'films') {
    $items = @($items)
    if ($items.Count -eq 0) { return '<TextBlock Text="Nothing to show yet." Foreground="#7B7266" FontStyle="Italic"/>' }
    $W = 560; $canvasH = $height; $top = 18; $bottom = 26; $plotH = $canvasH - $top - $bottom
    $max = 1.0; foreach ($i in $items) { if ([double]$i.Value -gt $max) { $max = [double]$i.Value } }
    $slot = $W / $items.Count; $bw = [math]::Max(4.0, [math]::Min(48.0, $slot * 0.68))
    $sb = New-Object Text.StringBuilder
    foreach ($g in 0.5, 1) { $y = $top + $plotH * (1 - $g); [void]$sb.Append("<Line X1=""0"" X2=""$W"" Y1=""$(N $y)"" Y2=""$(N $y)"" Stroke=""#EFE6D6"" StrokeThickness=""1""/>") }
    [void]$sb.Append("<Line X1=""0"" X2=""$W"" Y1=""$(N ($top + $plotH))"" Y2=""$(N ($top + $plotH))"" Stroke=""#D8CCB7"" StrokeThickness=""1""/>")
    $labelEvery = [math]::Max(1, [math]::Ceiling($items.Count / 14))
    for ($k = 0; $k -lt $items.Count; $k++) {
        $i = $items[$k]; $v = [double]$i.Value
        $barH = [math]::Max($(if ($v -gt 0) { 2.0 } else { 0.0 }), $plotH * $v / $max)
        $x = $slot * $k + ($slot - $bw) / 2; $y = $top + $plotH - $barH
        $c = $color; if ($i.Color) { $c = $i.Color }
        $tip = $i.Tip; if (-not $tip) { $tip = '{0}: {1:N0} {2}' -f $i.Label, $v, $unit }
        $cursor = $(if ($i.Tag) { ' Cursor="Hand"' } else { '' })
        [void]$sb.Append("<Rectangle Canvas.Left=""$(N $x)"" Canvas.Top=""$(N $y)"" Width=""$(N $bw)"" Height=""$(N $barH)"" RadiusX=""3"" RadiusY=""3"" Fill=""$c"" ToolTip=""$(X $tip)"" Tag=""$(X $i.Tag)""$cursor/>")
        if ($v -gt 0 -and $bw -ge 16) { [void]$sb.Append("<TextBlock Canvas.Left=""$(N ($x - 10))"" Canvas.Top=""$(N ($y - 16))"" Width=""$(N ($bw + 20))"" TextAlignment=""Center"" FontSize=""10.5"" Foreground=""#7B7266"" Text=""$('{0:N0}' -f $v)"" IsHitTestVisible=""False""/>") }
        if ($k % $labelEvery -eq 0) { [void]$sb.Append("<TextBlock Canvas.Left=""$(N ($slot * $k - 10))"" Canvas.Top=""$(N ($top + $plotH + 6))"" Width=""$(N ($slot + 20))"" TextAlignment=""Center"" FontSize=""11"" Foreground=""#5B5348"" Text=""$(X $i.Label)"" IsHitTestVisible=""False""/>") }
    }
    return "<Viewbox Stretch=""Uniform"" StretchDirection=""Both"" MaxHeight=""260""><Canvas Width=""$W"" Height=""$canvasH"">$sb</Canvas></Viewbox>"
}

# Cumulative growth line with monthly additions as faint columns
function New-GrowthBody($months) {
    $months = @($months)
    if ($months.Count -lt 2) { return '<TextBlock Text="Not enough history yet." Foreground="#7B7266" FontStyle="Italic"/>' }
    $W = 560; $H = 200; $top = 14; $bottom = 26; $left = 14; $plotH = $H - $top - $bottom; $plotW = $W - $left * 2
    $maxC = 1.0; $maxA = 1.0
    foreach ($m in $months) { if ($m.Total -gt $maxC) { $maxC = $m.Total }; if ($m.Added -gt $maxA) { $maxA = $m.Added } }
    $minC = [double]$months[0].Total; if ($minC -gt $maxC * 0.6) { $minC = [math]::Floor($minC * 0.9) } else { $minC = 0 }
    $span = [math]::Max(1.0, $maxC - $minC)
    $step = $plotW / ($months.Count - 1)
    $sb = New-Object Text.StringBuilder
    [void]$sb.Append("<Line X1=""0"" X2=""$W"" Y1=""$(N ($top + $plotH))"" Y2=""$(N ($top + $plotH))"" Stroke=""#D8CCB7""/>")
    $pts = New-Object Collections.ArrayList
    for ($k = 0; $k -lt $months.Count; $k++) {
        $m = $months[$k]; $x = $left + $step * $k
        $ah = ($plotH * 0.45) * $m.Added / $maxA
        if ($m.Added -gt 0) { [void]$sb.Append("<Rectangle Canvas.Left=""$(N ($x - [math]::Min(9.0, $step * 0.35)))"" Canvas.Top=""$(N ($top + $plotH - $ah))"" Width=""$(N ([math]::Min(18.0, $step * 0.7)))"" Height=""$(N $ah)"" Fill=""#E3D7C2"" RadiusX=""2"" RadiusY=""2"" ToolTip=""$(X ('{0}: {1:N0} added · {2:N0} in total' -f $m.Label, $m.Added, $m.Total))""/>") }
        $y = $top + $plotH * (1 - ($m.Total - $minC) / $span)
        [void]$pts.Add((N $x) + ',' + (N $y))
        if ((($months.Count - 1 - $k) % 3) -eq 0) { [void]$sb.Append("<TextBlock Canvas.Left=""$(N ([math]::Max(0.0, [math]::Min($W - 60.0, $x - 30))))"" Canvas.Top=""$(N ($top + $plotH + 6))"" Width=""60"" TextAlignment=""Center"" FontSize=""10.5"" Foreground=""#5B5348"" Text=""$(X $m.Short)""/>") }
    }
    $line = $pts -join ' '
    $area = "$(N $left),$(N ($top + $plotH)) $line $(N ($left + $step * ($months.Count - 1))),$(N ($top + $plotH))"
    [void]$sb.Append("<Polygon Points=""$area"" Fill=""#262A7F7A"" IsHitTestVisible=""False""/>")
    [void]$sb.Append("<Polyline Points=""$line"" Stroke=""#2A7F7A"" StrokeThickness=""2.5"" StrokeLineJoin=""Round"" IsHitTestVisible=""False""/>")
    $last = $pts[$pts.Count - 1] -split ','
    [void]$sb.Append("<Ellipse Canvas.Left=""$(N ([double]$last[0] - 5))"" Canvas.Top=""$(N ([double]$last[1] - 5))"" Width=""10"" Height=""10"" Fill=""#2A7F7A"" Stroke=""#FFFCF6"" StrokeThickness=""2""/>")
    [void]$sb.Append("<TextBlock Canvas.Left=""$(N ([double]$last[0] - 120))"" Canvas.Top=""$(N ([math]::Max(0.0, [double]$last[1] - 22)))"" Width=""114"" TextAlignment=""Right"" FontFamily=""Georgia"" FontSize=""15"" Foreground=""#173F3E"" Text=""$('{0:N0}' -f $months[-1].Total)""/>")
    return "<Viewbox Stretch=""Uniform"" MaxHeight=""260""><Canvas Width=""$W"" Height=""$H"">$sb</Canvas></Viewbox>"
}

# Horizontal "watched per shelf" progress bars
function New-ProgressBody($rows) {
    $rows = @($rows)
    if ($rows.Count -eq 0) { return '<TextBlock Text="Nothing to show yet." Foreground="#7B7266" FontStyle="Italic"/>' }
    $sb = New-Object Text.StringBuilder
    foreach ($r in $rows) {
        $frac = $(if ($r.Total) { $r.Seen / $r.Total } else { 0 })
        $tip = X ('{0}: watched {1:N0} of {2:N0} ({3:0}%)' -f $r.Label, $r.Seen, $r.Total, 100 * $frac)
        [void]$sb.Append("<Grid Margin=""0,3"" ToolTip=""$tip"" Tag=""$(X $r.Tag)"" Background=""Transparent"" Cursor=""Hand""><Grid.ColumnDefinitions><ColumnDefinition Width=""120""/><ColumnDefinition Width=""*""/><ColumnDefinition Width=""92""/></Grid.ColumnDefinitions>" +
            "<TextBlock Text=""$(X $r.Label)"" TextTrimming=""CharacterEllipsis"" VerticalAlignment=""Center""/>" +
            "<Grid Grid.Column=""1"" Height=""12"" VerticalAlignment=""Center""><Grid.ColumnDefinitions><ColumnDefinition Width=""$(([math]::Max(0.0001, $frac)).ToString('0.####', $Inv))*""/><ColumnDefinition Width=""$(([math]::Max(0.0001, 1 - $frac)).ToString('0.####', $Inv))*""/></Grid.ColumnDefinitions>" +
            "<Border Grid.ColumnSpan=""2"" Background=""#EFE6D6"" CornerRadius=""6""/><Border Background=""$($r.Color)"" CornerRadius=""6""/></Grid>" +
            "<TextBlock Grid.Column=""2"" Text=""$('{0:N0} / {1:N0}' -f $r.Seen, $r.Total)"" Foreground=""#7B7266"" FontSize=""12"" HorizontalAlignment=""Right"" VerticalAlignment=""Center""/></Grid>")
    }
    return "<StackPanel>$sb</StackPanel>"
}

function Write-ChartError([string]$name, $err) {
    $pos = ''; try { $pos = $err.InvocationInfo.PositionMessage } catch { Write-Verbose ('probing: no position' + ': ' + $_.Exception.Message) }
    $st = ''; try { $st = $err.ScriptStackTrace } catch { Write-Verbose ('probing: no stack trace' + ': ' + $_.Exception.Message) }
    Write-Log ("Chart '$name' failed: " + $err.Exception.Message + "`n" + $pos + "`n" + $st)
    $note = "<Border $XNS Background=""#FFFCF6"" BorderBrush=""#E2D9C9"" BorderThickness=""1"" CornerRadius=""10"" Padding=""18,16"" Margin=""0,0,14,14""><StackPanel>" +
            "<TextBlock Text=""$(X $name)"" FontFamily=""Georgia"" FontSize=""19""/>" +
            "<TextBlock Text=""Couldn't draw this chart — details are in the log (Utilities → Open the log)"" Foreground=""#7B7266"" FontStyle=""Italic"" Margin=""0,6,0,0""/></StackPanel></Border>"
    try { [void]$UI.ugCharts.Children.Add([Windows.Markup.XamlReader]::Parse((Convert-PHColour $note))) } catch { Write-Verbose ('the failure is already logged above' + ': ' + $_.Exception.Message) }
}

function Build-StatCharts($vis) {
    $panel = $UI.ugCharts
    $panel.Children.Clear()
    # Windows PowerShell 5.1 can't wrap a .NET List in @( ) ('Argument types do not match'), so use a plain array
    if ($vis -is [Collections.IList] -and $vis -isnot [array]) { $arr = New-Object object[] $vis.Count; $vis.CopyTo($arr, 0); $vis = $arr }
    $n = $vis.Count
    $add = { param($el) if ($el) { [void]$panel.Children.Add($el) } }

    # 1. Shelves donut
    try {
    $shelfGroups = @($vis | Group-Object { ($_.Shelf -split ' › ')[0] } | Sort-Object Count -Descending)
    $items = @($shelfGroups | ForEach-Object { @{ Label = $_.Name; Value = $_.Count; Color = (Get-ShelfColor $_.Name); Tag = 'shelf|' + $_.Name } })
    & $add (New-ChartCard 'Your shelves' 'Share of the library on each shelf — click a slice to open it' (New-DonutBody $items ('{0:N0}' -f $n) 'films'))

    } catch { Write-ChartError 'Shelves donut' $_ }
    # 2. Rings: watched / has info / HD or better
    try {
    $seen = 0; $info = 0; $hd = 0; $poster = 0
    foreach ($v in $vis) { if ($v.Watched) { $seen++ }; if ($v.HasInfo) { $info++ }; if ($v.Res -eq '4K' -or $v.Res -eq '1080p') { $hd++ }; if ($v.Poster) { $poster++ } }
    $pc = { param($a) if ($n) { '{0:0}%' -f (100 * $a / $n) } else { '0%' } }
    $fr = { param($a) if ($n) { $a / $n } else { 0 } }
    $rings = (New-RingXml (& $fr $seen) '#3E8E4F' (& $pc $seen) 'Watched' ('{0:N0} of {1:N0} films' -f $seen, $n) 'smart|unseen') +
             (New-RingXml (& $fr $info) '#3F6FB0' (& $pc $info) 'Have film info' ('{0:N0} of {1:N0} · {2:N0} without' -f $info, $n, ($n - $info)) 'smart|nomatch') +
             (New-RingXml (& $fr $hd) '#C8432B' (& $pc $hd) 'HD or 4K' ('{0:N0} films at 1080p or better' -f $hd) '') +
             (New-RingXml (& $fr $poster) '#D9902F' (& $pc $poster) 'Have a poster' ('{0:N0} of {1:N0} films' -f $poster, $n) '')
    & $add (New-ChartCard 'How complete is it?' 'Progress across the whole library' "<WrapPanel HorizontalAlignment=""Center"">$rings</WrapPanel>")

    } catch { Write-ChartError 'Rings: watched / has info / HD or better' $_ }
    # 3. Decades
    try {
    $dec = @($vis | Where-Object { $_.Decade } | Group-Object Decade | Sort-Object { [int]$_.Name })
    if ($dec.Count) {
        $first = [int]$dec[0].Name; $last = [int]$dec[-1].Name
        $map = @{}; foreach ($g in $dec) { $map[[int]$g.Name] = $g.Count }
        $items = for ($d = $first; $d -le $last; $d += 10) { @{ Label = "$($d)s"; Short = "'" + ([string]$d).Substring(2); Value = [int]$map[$d]; Tag = "decade|$d" } }
        $items = @($items | ForEach-Object { $_.Label = $(if (@($items).Count -gt 8) { $_.Short } else { $_.Label }); $_ })
    } else { $items = @() }
    & $add (New-ChartCard 'Films by decade' 'When your films were made — click a column to see that decade' (New-ColumnsBody $items '#D9902F'))

    } catch { Write-ChartError 'Decades' $_ }
    # 4. Growth over 24 months (by date added to the NAS)
    try {
    $now = Get-Date; $startM = (Get-Date -Year $now.Year -Month $now.Month -Day 1).Date.AddMonths(-23)
    $before = 0; $perMonth = @{}
    foreach ($v in $vis) {
        if ($v.Added -le [datetime]::MinValue) { continue }
        if ($v.Added -lt $startM) { $before++ } else { $k = $v.Added.ToString('yyyy-MM'); $perMonth[$k] = 1 + [int]$perMonth[$k] }
    }
    $run = $before
    $months = for ($k = 0; $k -lt 24; $k++) {
        $m = $startM.AddMonths($k); $a = [int]$perMonth[$m.ToString('yyyy-MM')]; $run += $a
        [pscustomobject]@{ Label = $m.ToString('MMMM yyyy'); Short = $m.ToString('MMM yy'); Added = $a; Total = $run }
    }
    $last12 = 0; foreach ($m in ($months | Select-Object -Last 12)) { $last12 += $m.Added }
    & $add (New-ChartCard 'Library growth' ("Films on the NAS over the last two years · {0:N0} added in the last 12 months" -f $last12) (New-GrowthBody $months))

    } catch { Write-ChartError 'Growth over 24 months (by date added to the NAS)' $_ }
    # 5. TMDb ratings histogram
    try {
    $rated = @($vis | Where-Object { $_.Rating -gt 0 })
    $buckets = @(@{ L = 'under 5'; Lo = 0; Hi = 5 }, @{ L = '5'; Lo = 5; Hi = 6 }, @{ L = '6'; Lo = 6; Hi = 7 }, @{ L = '7'; Lo = 7; Hi = 8 }, @{ L = '8'; Lo = 8; Hi = 9 }, @{ L = '9+'; Lo = 9; Hi = 11 })
    $cols = @('#B5576B', '#D06A3A', '#D9902F', '#7A8B2E', '#3E8E4F', '#2A7F7A')
    $items = for ($b = 0; $b -lt $buckets.Count; $b++) {
        $bk = $buckets[$b]; $c = @($rated | Where-Object { $_.Rating -ge $bk.Lo -and $_.Rating -lt $bk.Hi }).Count
        @{ Label = $bk.L; Value = $c; Color = $cols[$b]; Tip = ('Rated {0}: {1:N0} films' -f $bk.L, $c) }
    }
    $avg = 0.0; if ($rated.Count) { foreach ($r in $rated) { $avg += $r.Rating }; $avg = $avg / $rated.Count }
    & $add (New-ChartCard 'TMDb ratings' $(if ($rated.Count) { 'Average {0:0.0} across {1:N0} rated films' -f $avg, $rated.Count } else { 'Fetch film info to see ratings' }) (New-ColumnsBody @($items) '#3E8E4F' 170))

    } catch { Write-ChartError 'TMDb ratings histogram' $_ }
    # 6. Running times histogram
    try {
    $timed = @($vis | Where-Object { $_.Runtime -gt 0 })
    $rb = @(@{ L = 'under 80'; Lo = 0; Hi = 80 }, @{ L = '80–99'; Lo = 80; Hi = 100 }, @{ L = '100–119'; Lo = 100; Hi = 120 }, @{ L = '120–139'; Lo = 120; Hi = 140 }, @{ L = '140–159'; Lo = 140; Hi = 160 }, @{ L = '160+'; Lo = 160; Hi = 9999 })
    $items = foreach ($bk in $rb) { $c = @($timed | Where-Object { $_.Runtime -ge $bk.Lo -and $_.Runtime -lt $bk.Hi }).Count; @{ Label = $bk.L; Value = $c; Tip = ('{0} minutes: {1:N0} films' -f $bk.L, $c) } }
    $avgRt = 0.0; if ($timed.Count) { foreach ($t in $timed) { $avgRt += $t.Runtime }; $avgRt = $avgRt / $timed.Count }
    & $add (New-ChartCard 'Running times (minutes)' $(if ($timed.Count) { 'Average ' + (Format-Runtime ([int]$avgRt)) } else { 'Fetch film info to see running times' }) (New-ColumnsBody @($items) '#5B6FB0' 170))

    } catch { Write-ChartError 'Running times histogram' $_ }
    # 7. Watched per shelf
    try {
    $rows = foreach ($g in $shelfGroups) { $s = @($g.Group | Where-Object { $_.Watched }).Count; [pscustomobject]@{ Label = $g.Name; Seen = $s; Total = $g.Count; Color = (Get-ShelfColor $g.Name); Tag = 'shelf|' + $g.Name } }
    & $add (New-ChartCard 'Watched, shelf by shelf' 'How far through each shelf you are' (New-ProgressBody $rows))

    } catch { Write-ChartError 'Watched per shelf' $_ }
    # 8. Picture quality donut
    try {
    $qc = @{ '4K' = '#7B4FA6'; '1080p' = '#2A7F7A'; '720p' = '#D9902F'; 'SD' = '#B5576B'; 'Unknown' = '#C9BEA9' }
    $items = foreach ($q in '4K', '1080p', '720p', 'SD', 'Unknown') {
        $c = @($vis | Where-Object { ($(if ($_.Res) { $_.Res } else { 'Unknown' })) -eq $q }).Count
        @{ Label = $q; Value = $c; Color = $qc[$q]; Tag = "res|$q" }
    }
    $gb = 0.0; foreach ($v in $vis) { $gb += $v.Size }
    & $add (New-ChartCard 'Picture quality' 'Click a slice to list those films' (New-DonutBody @($items) (Format-Size $gb) 'on the NAS'))
    } catch { Write-ChartError 'Picture quality donut' $_ }
}

# Clicking a slice, column or bar jumps to those films in the Library
function Invoke-ChartTag([string]$tag) {
    if (-not $tag) { return }
    $kind, $val = $tag -split '\|', 2
    $Script:Loading = $true
    try {
        foreach ($c in @('tgUnwatched', 'tgFavs', 'tgList', 'tgNoInfo')) { $UI[$c].IsChecked = $false }
        foreach ($c in @('cbGenre', 'cbDecade', 'cbRes')) { $UI[$c].SelectedIndex = 0 }
        $UI.txtSearch.Text = ''
        switch ($kind) {
            'shelf'  { $Script:CurShelf = @{ Kind = 'shelf'; Id = $val } }
            'smart'  { $Script:CurShelf = @{ Kind = 'smart'; Id = $val } }
            'decade' { $Script:CurShelf = @{ Kind = 'smart'; Id = 'all' }; $UI.cbDecade.SelectedItem = "$($val)s" }
            'res'    { $Script:CurShelf = @{ Kind = 'smart'; Id = 'all' }; $UI.cbRes.SelectedItem = $val }
        }
    } finally { $Script:Loading = $false }
    Refresh-Rail
    Select-Tab 'Library'
    Apply-Filter
}

$UI.ugCharts.Add_PreviewMouseLeftButtonUp({
    param($s, $e)
    $el = $e.OriginalSource; $guard = 0
    while ($el -and $guard -lt 12) {
        $guard++
        if ($el -is [Windows.FrameworkElement] -and $el.Tag -and ([string]$el.Tag) -match '^(shelf|smart|decade|res)\|') { Invoke-ChartTag ([string]$el.Tag); $e.Handled = $true; return }
        if ($el -is [Windows.Media.Visual]) { $el = [Windows.Media.VisualTreeHelper]::GetParent($el) } else { $el = $null }
    }
})

