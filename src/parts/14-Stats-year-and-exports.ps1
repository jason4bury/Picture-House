# Picture House, part 14 of 20: Stats, Year in review and exports.
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.

# =====================================================================================
#  Stats
# =====================================================================================
function New-Bars($pairs, [string]$color, [int]$max = 12, [string]$fmt = '{0:N0}') {
    $arr = @($pairs | Select-Object -First $max)
    $top = 1.0; foreach ($p in $arr) { if ([double]$p.Value -gt $top) { $top = [double]$p.Value } }
    return @($arr | ForEach-Object {
        $c = $color; if ($_.Color) { $c = $_.Color }
        $frac = [math]::Max(0.01, [math]::Min(1.0, [double]$_.Value / $top))
        [pscustomobject]@{ Label = [string]$_.Label; Brush = $c; ValueText = ($fmt -f [double]$_.Value)
                           BarStar = ($frac.ToString('0.####', [Globalization.CultureInfo]::InvariantCulture) + '*')
                           RestStar = (([math]::Max(0.0001, 1.0 - $frac)).ToString('0.####', [Globalization.CultureInfo]::InvariantCulture) + '*') } })
}

function Refresh-Stats {
    $Script:Dirty.Stats = $false
    $vis = Get-VisibleViews
    $n = $vis.Count
    $size = 0.0; $mins = 0; $seen = 0; $seenYear = 0; $rated = 0; $rsum = 0.0
    $yr = (Get-Date).Year
    foreach ($v in $vis) {
        $size += $v.Size; $mins += $v.Runtime
        if ($v.Watched) { $seen++; $u = $Script:User[$v.Key]; if ($u -and (PH-Date $u['WatchedOn']).Year -eq $yr) { $seenYear++ } }
        if ($v.Rating -gt 0) { $rated++; $rsum += $v.Rating }
    }
    $colls = @(Get-CollectionRows | Where-Object { $_.Id -gt 0 })
    $complete = @($colls | Where-Object { $_.State -eq 'complete' }).Count
    $UI.txtStatsSub.Text = $(if ($Settings.LastScan) { 'As of the last scan, ' + (PH-Date $Settings.LastScan).ToString('d MMMM yyyy, HH:mm') } else { '' })
    $UI.icStatCards.ItemsSource = @(
        [pscustomobject]@{ Value = ('{0:N0}' -f $n); Label = 'films'; Sub = ('{0} shelves' -f @($UI.lbShelves.Items).Count); Brush = '#C8432B' },
        [pscustomobject]@{ Value = (Format-Size $size); Label = 'on the NAS'; Sub = $(if ($n) { 'avg ' + (Format-Size ($size / $n)) + ' a film' } else { '' }); Brush = $(if ($Script:PHDark) { '#8CC9C3' } else { '#173F3E' }) },
        [pscustomobject]@{ Value = ('{0:N0} h' -f ($mins / 60)); Label = 'of running time'; Sub = ('{0:N1} days back to back' -f ($mins / 1440)); Brush = '#D9902F' },
        [pscustomobject]@{ Value = $(if ($n) { '{0:0}%' -f (100 * $seen / $n) } else { '0%' }); Label = 'watched'; Sub = "$seen films · $seenYear this year"; Brush = '#3E8E4F' },
        [pscustomobject]@{ Value = $(if ($rated) { '{0:0.0}' -f ($rsum / $rated) } else { '–' }); Label = 'average TMDb rating'; Sub = "$rated rated films"; Brush = '#5B6FB0' },
        [pscustomobject]@{ Value = "$complete / $(@($colls).Count)"; Label = 'complete collections'; Sub = 'see the Collections tab'; Brush = '#8E4C8F' }
    )
    $genrePairs = @($vis | ForEach-Object { $_.Genres } | Where-Object { $_ } | Group-Object | Sort-Object Count -Descending | ForEach-Object { @{ Label = $_.Name; Value = $_.Count } })
    $dirPairs = @($vis | ForEach-Object { $_.DirectorNames } | Where-Object { $_ } | Group-Object | Where-Object { $_.Count -gt 1 } | Sort-Object Count -Descending | ForEach-Object { @{ Label = $_.Name; Value = $_.Count } })
    $actPairs = @($vis | ForEach-Object { @($_.CastNames | Select-Object -First 8) } | Where-Object { $_ } | Group-Object | Where-Object { $_.Count -gt 1 } | Sort-Object Count -Descending | ForEach-Object { @{ Label = $_.Name; Value = $_.Count } })
    $sizePairs = @($vis | Group-Object { ($_.Shelf -split ' › ')[0] } | ForEach-Object { $s = 0.0; foreach ($x in $_.Group) { $s += $x.Size }; @{ Label = $_.Name; Value = ($s / 1GB); Color = (Get-ShelfColor $_.Name) } } | Sort-Object { $_.Value } -Descending)
    try { Build-StatCharts $vis } catch { Write-Log ("Charts: " + $_.Exception.Message + "`n" + $_.InvocationInfo.PositionMessage + "`n" + $_.ScriptStackTrace) }
    $UI.icStatCharts.ItemsSource = @(
        [pscustomobject]@{ Title = 'Top genres'; Rows = (New-Bars $genrePairs '#5B6FB0' 12) },
        [pscustomobject]@{ Title = 'Space per shelf (GB)'; Rows = (New-Bars $sizePairs '#173F3E' 14 '{0:N0}') },
        [pscustomobject]@{ Title = 'Most collected directors'; Rows = (New-Bars $dirPairs '#B5576B' 10) },
        [pscustomobject]@{ Title = 'Most seen faces'; Rows = (New-Bars $actPairs '#3E8E4F' 10) }
    )
}

# =====================================================================================
#  Year in review
# =====================================================================================
function Get-WatchedOn($v) { $u = $Script:User[$v.Key]; if ($u -and $u['Watched']) { return (PH-Date $u['WatchedOn']) }; return [datetime]::MinValue }

function Get-YearOptions {
    $years = New-Object 'Collections.Generic.SortedSet[int]'
    foreach ($v in (Get-VisibleViews)) {
        $w = Get-WatchedOn $v; if ($w -gt [datetime]::MinValue) { [void]$years.Add($w.Year) }
        if ($v.Added -gt [datetime]::MinValue) { [void]$years.Add($v.Added.Year) }
    }
    [void]$years.Add((Get-Date).Year)
    return @($years | Sort-Object -Descending)
}

function Get-YearData([int]$y) {
    $vis = (Get-VisibleViews).ToArray()   # it returns a List — @() would wrap the whole List as one item
    $seen = @($vis | ForEach-Object { $w = Get-WatchedOn $_; if ($w.Year -eq $y) { [pscustomobject]@{ V = $_; On = $w } } } | Sort-Object On)
    $added = @($vis | Where-Object { $_.Added.Year -eq $y })
    $mins = 0; foreach ($x in $seen) { $mins += $x.V.Runtime }
    $films = @($seen | ForEach-Object { $_.V })
    $top = { param($items) @($items | Where-Object { $_ } | Group-Object | Sort-Object @{ e = { $_.Count }; d = $true }, Name) }
    $shelf = & $top @($films | ForEach-Object { ($_.Shelf -split ' › ')[0] })
    $genre = & $top @($films | ForEach-Object { $_.Genres })
    $faces = & $top @($films | ForEach-Object { @($_.CastNames | Select-Object -First 8) })
    $dirs = & $top @($films | ForEach-Object { $_.DirectorNames })
    $longest = @($films | Where-Object { $_.Runtime -gt 0 } | Sort-Object Runtime -Descending | Select-Object -First 1)
    $oldest = @($films | Where-Object { $_.Year -gt 0 } | Sort-Object Year | Select-Object -First 1)
    $best = @($films | Where-Object { $_.MyRating -gt 0 } | Sort-Object @{ e = { $_.MyRating }; d = $true }, @{ e = { $_.Rating }; d = $true } | Select-Object -First 1)
    $bestIsMine = $true
    if (-not $best.Count) { $best = @($films | Where-Object { $_.Rating -gt 0 } | Sort-Object Rating -Descending | Select-Object -First 1); $bestIsMine = $false }
    $months = @(1..12 | ForEach-Object { $m = $_; @{ Label = (Get-Date -Year 2000 -Month $m -Day 1).ToString('MMMM'); Value = @($seen | Where-Object { $_.On.Month -eq $m }).Count } })
    $busiest = @($months | Sort-Object { $_.Value } -Descending | Select-Object -First 1)
    $size = 0.0; foreach ($v in $added) { $size += $v.Size }
    return @{ Year = $y; Seen = $seen; Films = $films; Added = $added; Mins = $mins; AddedSize = $size
              Shelf = $shelf; Genre = $genre; Faces = $faces; Dirs = $dirs; Longest = $longest; Oldest = $oldest; Best = $best; BestIsMine = $bestIsMine
              Months = $months; Busiest = $busiest }
}

function Refresh-Year {
    $years = Get-YearOptions
    $cur = 0; if ($UI.cbYear.SelectedItem) { $cur = [int]$UI.cbYear.SelectedItem }
    $Script:Loading = $true
    try {
        $UI.cbYear.ItemsSource = $years
        if ($cur -and $years -contains $cur) { $UI.cbYear.SelectedItem = $cur } else { $UI.cbYear.SelectedItem = $years[0] }
    } finally { $Script:Loading = $false }
    $d = Get-YearData ([int]$UI.cbYear.SelectedItem)
    $n = $d.Films.Count; $hrs = [math]::Round($d.Mins / 60.0)
    $UI.txtYearKicker.Text = (("YOUR $($d.Year) IN FILM").ToCharArray() -join ' ')
    if ($n -eq 0) {
        $UI.txtYearHero.Text = "Nothing marked as watched in $($d.Year) yet."
        $UI.txtYearHeroSub.Text = $(if ($d.Added.Count) { "But $($d.Added.Count) film$(if ($d.Added.Count -ne 1) { 's' }) joined your shelves." } else { 'Tick films as watched (or let Picture House do it when you play them) and they''ll show up here.' })
    } else {
        $UI.txtYearHero.Text = "You watched $n film$(if ($n -ne 1) { 's' }) — $hrs hour$(if ($hrs -ne 1) { 's' }) of cinema."
        $bits = @()
        if ($d.Genre.Count) { $bits += "mostly $($d.Genre[0].Name.ToLowerInvariant())" }
        if ($d.Faces.Count -and $d.Faces[0].Count -gt 1) { $bits += "with a lot of $($d.Faces[0].Name)" }
        if ($d.Busiest.Count -and $d.Busiest[0].Value -gt 0) { $bits += "and $($d.Busiest[0].Label) was your busiest month" }
        $UI.txtYearHeroSub.Text = $(if ($bits.Count) { ([string]::Join(', ', $bits)).Substring(0, 1).ToUpper() + ([string]::Join(', ', $bits)).Substring(1) + '.' } else { '' })
    }
    $card = { param($label, $value, $sub, $brush) [pscustomobject]@{ Label = $label; Value = $value; Sub = $sub; Brush = $brush } }
    $cards = @(
        (& $card 'FILMS WATCHED' ('{0:N0}' -f $n) ("$hrs hours  ·  {0:N1} days back to back" -f ($d.Mins / 1440.0)) '#C8432B'),
        (& $card 'FAVOURITE SHELF' $(if ($d.Shelf.Count) { $d.Shelf[0].Name } else { '–' }) $(if ($d.Shelf.Count) { "$($d.Shelf[0].Count) films" } else { '' }) '#173F3E'),
        (& $card 'FAVOURITE GENRE' $(if ($d.Genre.Count) { $d.Genre[0].Name } else { '–' }) $(if ($d.Genre.Count) { "$($d.Genre[0].Count) films" } else { '' }) '#5B6FB0'),
        (& $card 'BUSIEST MONTH' $(if ($n -and $d.Busiest.Count) { $d.Busiest[0].Label } else { '–' }) $(if ($n -and $d.Busiest.Count) { "$($d.Busiest[0].Value) films" } else { '' }) '#D9902F'),
        (& $card 'LONGEST SIT' $(if ($d.Longest.Count) { $d.Longest[0].Title } else { '–' }) $(if ($d.Longest.Count) { $d.Longest[0].RuntimeText } else { '' }) '#8E4C8F'),
        (& $card 'OLDEST FILM' $(if ($d.Oldest.Count) { $d.Oldest[0].Title } else { '–' }) $(if ($d.Oldest.Count) { "from $($d.Oldest[0].Year)" } else { '' }) '#7B5B3A'),
        (& $card $(if ($d.BestIsMine) { 'YOUR TOP RATED' } else { 'BEST RATED ON TMDb' }) $(if ($d.Best.Count) { $d.Best[0].Title } else { '–' }) $(if ($d.Best.Count) { $(if ($d.BestIsMine) { $d.Best[0].MyStars } else { '★ {0:0.0}' -f $d.Best[0].Rating }) } else { '' }) '#B5576B'),
        (& $card 'NEW ON YOUR SHELVES' ('{0:N0}' -f $d.Added.Count) $(if ($d.Added.Count) { (Format-Size $d.AddedSize) + ' added' } else { 'nothing added' }) '#3E8E4F')
    )
    $UI.icYearCards.ItemsSource = $cards
    $UI.icYearCards.Visibility = $(if ($n) { 'Visible' } else { 'Collapsed' })   # no "–" cards when nothing's been watched
    $pairs = { param($g) @($g | ForEach-Object { @{ Label = $_.Name; Value = $_.Count } }) }
    $UI.icYearLists.ItemsSource = @(
        [pscustomobject]@{ Title = 'Month by month'; Rows = (New-Bars $d.Months '#D9902F' 12) },
        [pscustomobject]@{ Title = 'Genres'; Rows = (New-Bars (& $pairs $d.Genre) '#5B6FB0' 10) },
        [pscustomobject]@{ Title = 'Faces you saw most'; Rows = (New-Bars (& $pairs @($d.Faces | Where-Object { $_.Count -gt 1 })) '#3E8E4F' 10) },
        [pscustomobject]@{ Title = 'Directors'; Rows = (New-Bars (& $pairs $d.Dirs) '#B5576B' 10) }
    )
    $UI.icYearFilms.ItemsSource = @($d.Films)
    $UI.capYearFilms.Text = $(if ($n) { "EVERYTHING YOU WATCHED IN $($d.Year)  ·  in the order you saw them" } else { '' })
    $UI.capYearFilms.Visibility = $(if ($n) { 'Visible' } else { 'Collapsed' })
    $UI.icYearLists.Visibility = $(if ($n) { 'Visible' } else { 'Collapsed' })
    $Script:YearData = $d
}

function Export-YearHtml {
    $d = $Script:YearData; if (-not $d) { Refresh-Year; $d = $Script:YearData }
    $enc = { param($t) [Net.WebUtility]::HtmlEncode([string]$t) }
    $cards = foreach ($c in @($UI.icYearCards.ItemsSource)) { "<div class='card'><div class='lab'>$(& $enc $c.Label)</div><div class='val' style='color:$($c.Brush)'>$(& $enc $c.Value)</div><div class='sub'>$(& $enc $c.Sub)</div></div>" }
    $lists = foreach ($l in @($UI.icYearLists.ItemsSource)) {
        $rows = foreach ($r in @($l.Rows)) { $pct = [double]($r.BarStar.TrimEnd('*')) * 100; "<div class='row'><span class='rl'>$(& $enc $r.Label)</span><span class='bar'><i style='width:$([math]::Round($pct,1))%;background:$($r.Brush)'></i></span><span class='rv'>$(& $enc $r.ValueText)</span></div>" }
        "<div class='card'><h3>$(& $enc $l.Title)</h3>$($rows -join '')</div>"
    }
    $posters = foreach ($x in @($d.Seen)) {
        $v = $x.V; $m = $Script:Meta[$v.Key]; $img = ''
        if ($m -and $m['PosterPath']) { $img = 'https://image.tmdb.org/t/p/w342' + $m['PosterPath'] }
        "<figure><div class='p' style=""background-image:url('$img')""></div><figcaption>$(& $enc $v.Title)<small>$($x.On.ToString('d MMM'))</small></figcaption></figure>"
    }
    $html = @"
<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>My $($d.Year) in film — Picture House</title>
<style>
body{margin:0;background:#F3EEE4;color:#1F1B16;font:15px/1.5 'Segoe UI',system-ui,sans-serif}
.hero{background:#173F3E;color:#F6EBD9;padding:48px 6vw}
.kick{letter-spacing:.4em;font-size:12px;opacity:.65}
h1{font:400 clamp(28px,4vw,46px)/1.15 Georgia,serif;margin:10px 0 8px}
.hero p{font-size:17px;opacity:.85;margin:0}
main{padding:28px 6vw 60px}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(230px,1fr));gap:14px;margin-bottom:22px}
.card{background:#FFFCF6;border:1px solid #E2D9C9;border-radius:12px;padding:16px 18px}
.lab{font-size:11px;font-weight:700;color:#7B7266;letter-spacing:.05em}
.val{font:400 24px/1.2 Georgia,serif;margin-top:4px}
.sub{font-size:12.5px;color:#9C9385}
h3{font:400 19px Georgia,serif;margin:0 0 10px}
.row{display:grid;grid-template-columns:110px 1fr 32px;gap:8px;align-items:center;font-size:13px;margin:5px 0}
.rl{white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.rv{text-align:right;color:#7B7266}
.bar{height:8px;background:#ECE3D2;border-radius:4px;overflow:hidden}.bar i{display:block;height:100%;border-radius:4px}
h2{font:400 22px Georgia,serif;margin:28px 0 12px}
.films{display:grid;grid-template-columns:repeat(auto-fill,minmax(130px,1fr));gap:16px}
figure{margin:0}.p{aspect-ratio:2/3;border-radius:6px;background:#D8CCB7 center/cover;box-shadow:0 4px 12px rgba(0,0,0,.18)}
figcaption{font-size:13px;margin-top:6px;font-weight:600}figcaption small{display:block;font-weight:400;color:#7B7266}
footer{color:#9C9385;font-size:12px;margin-top:36px}
</style></head><body>
<header class="hero"><div class="kick">YOUR $($d.Year) IN FILM</div><h1>$(& $enc $UI.txtYearHero.Text)</h1><p>$(& $enc $UI.txtYearHeroSub.Text)</p></header>
<main>
<div class="grid">$($cards -join '')</div>
$(if ($d.Films.Count) { "<div class='grid'>$($lists -join '')</div><h2>Everything I watched in $($d.Year)</h2><div class='films'>$($posters -join '')</div>" })
<footer>Made with Picture House on $((Get-Date).ToString('d MMMM yyyy')).</footer>
</main></body></html>
"@
    try {
        $out = Join-Path (Join-Path $DataDir 'Exports') ("My $($d.Year) in film.html")
        [IO.File]::WriteAllText($out, $html, (New-Object Text.UTF8Encoding $false))
        Status "Year in review saved: $out"
        Start-Process $out
    } catch { Tell ("Couldn't save the year in review:`n" + $_.Exception.Message) 'Warning' }
}

# =====================================================================================
#  Exports
# =====================================================================================
function Export-Csv-Library {
    $dlg = New-Object Microsoft.Win32.SaveFileDialog
    $dlg.FileName = 'Picture House films ' + (Get-Date).ToString('yyyy-MM-dd') + '.csv'
    $dlg.Filter = 'CSV file|*.csv'; $dlg.InitialDirectory = (Join-Path $DataDir 'Exports')
    if (-not $dlg.ShowDialog($Window)) { return }
    $Script:AllViews | Sort-Object SortTitle | Select-Object Title, Year, Shelf, GenreText, RuntimeText, Rating, MyRating, Res, SizeText, AddedText, Watched, Fav, Watchlist, CollectionName, TmdbId, ImdbId, Path |
        Export-Csv -LiteralPath $dlg.FileName -NoTypeInformation -Encoding UTF8
    Status "Saved $($dlg.FileName)"
}

function Export-HealthHtml {
    if ($Script:Dirty.Health -or -not $Script:HealthRows.Count) { Run-Health }
    if (-not $Script:HealthRows.Count) { Tell 'Nothing to report — the library looks healthy.'; return }
    try {
        $rows = @($Script:HealthRows | ForEach-Object { @{ i = [string]$_.Issue; f = [string]$_.Film; s = [string]$_.Shelf; d = [string]$_.Detail; p = [string]$_.Path; c = $(if ($_.Shelf) { Get-ShelfColor ([string]$_.Shelf) } else { '#7B7266' }) } })
        $json = (PH-ConvertToJson @($rows)).Replace('</', '<\/')
        $films = @($Script:HealthRows | Where-Object { $_.Key } | ForEach-Object { $_.Key } | Select-Object -Unique).Count
        $html = $HealthTemplate.Replace('__DATA__', $json).Replace('__DATE__', (Get-Date).ToString('d MMMM yyyy, HH:mm')).Replace('__COUNT__', ('{0:N0}' -f $rows.Count)).Replace('__FILMS__', ('{0:N0}' -f $films)).Replace('__TOTAL__', ('{0:N0}' -f $Script:Lib.Count))
        $out = Join-Path (Join-Path $DataDir 'Exports') ('Picture House health ' + (Get-Date).ToString('yyyy-MM-dd HHmm') + '.html')
        [IO.File]::WriteAllText($out, $html, (New-Object Text.UTF8Encoding $false))
        Status "Health report saved: $out"
        Start-Process $out
    } catch { Tell ("Couldn't build the report:`n" + $_.Exception.Message) 'Warning' }
}

$HealthTemplate = @'
<!doctype html>
<html lang="en-GB"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Picture House — library health</title>
<style>
:root{--paper:#F3EEE4;--card:#FFFCF6;--ink:#1F1B16;--muted:#7B7266;--line:#E2D9C9;--accent:#C8432B;--teal:#173F3E;--cream:#F6EBD9}
*{box-sizing:border-box}body{margin:0;background:var(--paper);color:var(--ink);font:14px/1.45 "Segoe UI",system-ui,sans-serif}
header{background:var(--teal);color:var(--cream);padding:26px 32px 22px}h1{font:italic 32px Georgia,serif;margin:0}header p{margin:4px 0 0;opacity:.75;font-size:13px}
.bar{display:flex;flex-wrap:wrap;gap:10px;align-items:center;padding:14px 32px;position:sticky;top:0;background:var(--paper);border-bottom:1px solid var(--line);z-index:2}
input{font:inherit;padding:8px 12px;border:1px solid var(--line);border-radius:8px;background:var(--card);flex:1;min-width:220px}
button{font:inherit;padding:7px 14px;border:1px solid var(--line);border-radius:16px;background:var(--card);cursor:pointer}
.chips{display:flex;flex-wrap:wrap;gap:6px;padding:14px 32px 0}.chip{border:1px solid var(--line);background:var(--card);border-radius:16px;padding:4px 12px;cursor:pointer;font-size:13px}
.chip b{margin-left:6px;color:var(--accent)}.chip.on{background:var(--ink);color:var(--cream);border-color:var(--ink)}.chip.on b{color:var(--cream)}
main{padding:8px 32px 40px}section{background:var(--card);border:1px solid var(--line);border-radius:10px;margin-top:18px;overflow:hidden}
section h2{font:21px Georgia,serif;margin:0;padding:14px 18px;border-bottom:1px solid var(--line);display:flex;justify-content:space-between;cursor:pointer}
section h2 span{font:13px "Segoe UI",sans-serif;color:var(--muted)}section.closed table{display:none}
table{width:100%;border-collapse:collapse}th,td{text-align:left;padding:8px 12px;border-bottom:1px solid var(--line);vertical-align:top}
th{background:var(--paper);font-weight:600;font-size:12.5px}tr:last-child td{border-bottom:0}tr:nth-child(even) td{background:#FAF5EC}
.shelf{display:inline-block;padding:1px 9px;border-radius:9px;color:#fff;font-size:11.5px;font-weight:600;white-space:nowrap}
.path{font:11.5px Consolas,monospace;color:var(--muted);word-break:break-all}#none{display:none;padding:30px;text-align:center;color:var(--muted);font:italic 18px Georgia,serif}
@media print{.bar,.chips{display:none}section.closed table{display:table}header{background:#fff;color:#000}}
@media(max-width:700px){.bar,.chips,main{padding-left:14px;padding-right:14px}.path{display:none}}
</style></head><body>
<header><h1>Library health</h1><p>__COUNT__ things to look at across __FILMS__ of __TOTAL__ films · report made __DATE__</p></header>
<div class="bar"><input id="q" placeholder="Filter by film, shelf, detail or path…"><button id="exp">Expand all</button><button id="col">Collapse all</button><button onclick="print()">Print</button></div>
<div class="chips" id="chips"></div><main id="main"></main><div id="none">Nothing matches.</div>
<script>
const R=__DATA__;let only='';const $=s=>document.querySelector(s);
const esc=s=>String(s??'').replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const issues=[...new Set(R.map(r=>r.i))].sort((a,b)=>R.filter(r=>r.i===b).length-R.filter(r=>r.i===a).length);
$('#chips').innerHTML=`<span class="chip on" data-i="">Everything<b>${R.length}</b></span>`+issues.map(i=>`<span class="chip" data-i="${esc(i)}">${esc(i)}<b>${R.filter(r=>r.i===i).length}</b></span>`).join('');
$('#chips').onclick=e=>{const c=e.target.closest('.chip');if(!c)return;only=c.dataset.i;document.querySelectorAll('.chip').forEach(x=>x.classList.toggle('on',x===c));draw()};
function draw(){const q=$('#q').value.toLowerCase().split(/\s+/).filter(Boolean);let shown=0;
$('#main').innerHTML=issues.filter(i=>!only||i===only).map(i=>{const L=R.filter(r=>r.i===i&&q.every(t=>[r.f,r.s,r.d,r.p].join(' ').toLowerCase().includes(t)));if(!L.length)return'';shown+=L.length;
return `<section><h2 onclick="this.parentNode.classList.toggle('closed')">${esc(i)}<span>${L.length}</span></h2><table><tr><th>Film</th><th>Shelf</th><th>Detail</th><th>Path</th></tr>${L.map(r=>`<tr><td>${esc(r.f)||'—'}</td><td>${r.s?`<span class="shelf" style="background:${r.c}">${esc(r.s)}</span>`:''}</td><td>${esc(r.d)}</td><td class="path">${esc(r.p)}</td></tr>`).join('')}</table></section>`}).join('');
$('#none').style.display=shown?'none':'block'}
$('#q').oninput=draw;$('#exp').onclick=()=>document.querySelectorAll('section').forEach(s=>s.classList.remove('closed'));$('#col').onclick=()=>document.querySelectorAll('section').forEach(s=>s.classList.add('closed'));draw();
</script></body></html>
'@

