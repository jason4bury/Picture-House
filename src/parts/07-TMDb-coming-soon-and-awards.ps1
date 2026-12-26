# Picture House, part 7 of 20: film info and collections from TMDb, Coming soon and Awards.
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.

# =====================================================================================
#  Fetching film info from TMDb
# =====================================================================================
$FetchWork = {
    param($sync, $p)
    $key = $p.ApiKey; $cache = $p.CacheDir; $lang = $p.Lang; $region = $p.Region
    $items = @($p.Items); $n = $items.Count; $i = 0
    foreach ($it in $items) {
        if ($sync.Cancel) { break }
        $i++
        $sync.Status = "Fetching film info $i of $n  ·  $($it.Title)"
        $sync.Pct = [int](100 * $i / [math]::Max(1, $n))
        try {
            $id = [int]$it.TmdbId
            if (-not $id -and $it.ImdbId) {
                $f = PH-Tmdb $key "/find/$($it.ImdbId)" @{ external_source = 'imdb_id' }
                if ($f -and @($f.movie_results).Count) { $id = [int]@($f.movie_results)[0].id }
            }
            if (-not $id) {
                $res = PH-TmdbSearch $key $it.Title ([int]$it.Year) $lang
                $best = PH-PickBest $res $it.Title ([int]$it.Year)
                if ($best) { $id = [int]$best.id }
            }
            if ($id) {
                $m = PH-TmdbMeta $key $id $cache $lang $region
                if ($m) { $sync.Queue.Enqueue(@{ Key = $it.Key; Meta = $m }) } else { $sync.Queue.Enqueue(@{ Key = $it.Key; Fail = "TMDb id $id not found" }) }
            } else { $sync.Queue.Enqueue(@{ Key = $it.Key; Fail = 'No match on TMDb' }) }
        } catch {
            $msg = $_.Exception.Message
            if ($msg -match '401') { $sync.Error = 'TMDb rejected the API key. Check it in Settings.'; break }
            $sync.Queue.Enqueue(@{ Key = $it.Key; Fail = $msg })
        }
    }
}

$Script:FetchStats = @{ Ok = 0; Fail = 0; SinceSave = 0 }
function Start-Fetch([string[]]$Keys, [switch]$OnlyMissing, [switch]$Quiet, [hashtable]$ForceIds) {
    if (-not $Settings.TmdbKey) { if (-not $Quiet) { Tell 'Add your TMDb API key in Settings first.' }; Select-Tab 'Settings'; return }
    if (Test-Busy 'Fetch') { if (-not $Quiet) { Tell 'Already fetching film info — give it a moment.' }; return }
    $items = New-Object Collections.ArrayList
    $src = @(); if ($Keys) { $src = $Keys } else { $src = @($Script:Lib.Keys) }
    foreach ($k in $src) {
        $rec = $Script:Lib[$k]; if (-not $rec) { continue }
        $m = $Script:Meta[$k]
        if ($OnlyMissing) {
            if ($m -and $m['Source'] -eq 'tmdb') { continue }
            if ($Script:MatchFail.ContainsKey($k) -and -not $Keys) { continue }
        }
        $tid = [int]$rec['TmdbHint']; $imdb = [string]$rec['ImdbHint']
        if ($m) { if ([int]$m['TmdbId'] -gt 0) { $tid = [int]$m['TmdbId'] }; if (-not $imdb -and $m['ImdbId']) { $imdb = [string]$m['ImdbId'] } }
        if ($ForceIds -and $ForceIds.ContainsKey($k)) { $tid = [int]$ForceIds[$k]; $imdb = '' }
        [void]$items.Add(@{ Key = $k; Title = [string]$rec['Title']; Year = [int]$rec['Year']; TmdbId = $tid; ImdbId = $imdb })
    }
    if ($items.Count -eq 0) { if (-not $Quiet) { Status 'Every film already has its info. (Use “Refresh info” on a film to re-fetch it.)' }; return }
    $Script:FetchStats = @{ Ok = 0; Fail = 0; SinceSave = 0 }
    [void](Start-BgJob 'Fetch' $FetchWork @{ ApiKey = $Settings.TmdbKey; CacheDir = $CacheDir; Lang = $Settings.Language; Region = $Settings.Region; Items = $items.ToArray() } ${function:On-FetchItem} ${function:On-FetchDone})
}

function On-FetchItem($item) {
    $k = [string]$item.Key
    if ($item.Meta) {
        $Script:Meta[$k] = $item.Meta
        if ($Script:MatchFail.ContainsKey($k)) { $Script:MatchFail.Remove($k) }
        $Script:FetchStats.Ok++
    } else {
        $Script:MatchFail[$k] = [string]$item.Fail
        $Script:FetchStats.Fail++
    }
    $Script:FetchStats.SinceSave++
    if ($Script:ViewByKey.ContainsKey($k)) { Update-Film $k }
    if ($Script:FetchStats.SinceSave -ge 60) { Save-Meta; $Script:FetchStats.SinceSave = 0 }
}

function On-FetchDone($sync) {
    Save-Meta
    Refresh-Rail; Refresh-FilterCombos; Apply-Filter
    $msg = "Film info: $($Script:FetchStats.Ok) updated"
    if ($Script:FetchStats.Fail) { $msg += ", $($Script:FetchStats.Fail) couldn't be matched (see Health, or use Fix match)" }
    if ($sync.Cancel) { $msg += '  ·  stopped early' }
    if ($sync.Error) { $msg = $sync.Error; Tell $sync.Error 'Warning' }
    Status $msg
    if ($UI.navCollections.IsChecked) { Refresh-Collections }
    if ($Script:FetchStats.Ok -gt 0 -and -not $sync.Error) { Start-CollFetch -Auto }   # pick up any new franchises
    if (-not $sync.Error) { Start-PeopleAuto; Start-AwardsFetch -Auto }   # and details for any new cast & crew, and their awards
}

# =====================================================================================
#  Collections from TMDb
# =====================================================================================
$CollWork = {
    param($sync, $p)
    $ids = @($p.Ids); $n = $ids.Count; $i = 0
    foreach ($id in $ids) {
        if ($sync.Cancel) { break }
        $i++
        $sync.Status = "Checking collections on TMDb  ·  $i of $n"
        $sync.Pct = [int](100 * $i / [math]::Max(1, $n))
        try { $c = PH-TmdbCollection $p.ApiKey ([int]$id) $p.Lang; if ($c) { $sync.Queue.Enqueue($c) } }
        catch { if ($_.Exception.Message -match '401') { $sync.Error = 'TMDb rejected the API key.'; break } }
    }
}
function Start-CollFetch([switch]$Auto) {
    # -Auto: quiet background check of collections never checked, or not checked for a week
    if (-not $Settings.TmdbKey) { if (-not $Auto) { Tell 'Add your TMDb API key in Settings first.' }; return }
    if (Test-Busy 'Collections') { return }
    $ids = @($Script:AllViews | Where-Object { $_.CollectionId -gt 0 } | ForEach-Object { $_.CollectionId } | Select-Object -Unique)
    if ($Auto) {
        $weekAgo = (Get-Date).AddDays(-7)
        $ids = @($ids | Where-Object { $c = $Script:Colls[[string]$_]; -not $c -or (PH-Date $c['Fetched']) -lt $weekAgo })
        if ($ids.Count -eq 0) { return }
    }
    $Script:CollAuto = [bool]$Auto
    if ($ids.Count -eq 0) { Tell "None of your films are linked to a collection yet.`n`nFetch film info first (rail button: ‘Fetch missing film info’)."; return }
    [void](Start-BgJob 'Collections' $CollWork @{ ApiKey = $Settings.TmdbKey; Lang = $Settings.Language; Ids = $ids } ${function:On-CollItem} ${function:On-CollDone})
}
function On-CollItem($c) { $Script:Colls[[string]$c.Id] = $c }
function On-CollDone($sync) {
    Save-Colls
    $Script:Dirty.Collections = $true
    if ($UI.navCollections.IsChecked) { Refresh-Collections }
    if ($sync.Error) { if ($Script:CollAuto) { Write-Log "Collections: $($sync.Error)" } else { Tell $sync.Error 'Warning' } }
    Status "Collections checked — $($Script:Colls.Count) known."
    if ($Script:CurKey) { Show-Detail $Script:CurKey }
}

# =====================================================================================
#  Coming soon — films Radarr is waiting for, with their release dates
# =====================================================================================
$Files.Upcoming = Join-Path $DataDir 'radarr-upcoming.json'
$Script:Upcoming = @()
$Script:UpcomingViews = @()
$Script:UpcomingChecked = ''
$j = PH-LoadJson $Files.Upcoming
if ($j) { $Script:Upcoming = @($j['Films'] | Where-Object { $_ }); $Script:UpcomingChecked = [string]$j['Checked'] }
Remove-Variable j -ErrorAction SilentlyContinue

$UpcomingWork = {
    param($sync, $p)
    $sync.Status = 'Checking Radarr for films that are on their way…'
    function D($v) {
        if ($null -eq $v -or "$v" -eq '') { return $null }
        if ($v -is [datetime]) { return $v.ToString('s') }
        $d = [datetime]::MinValue
        if ([datetime]::TryParse([string]$v, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AdjustToUniversal, [ref]$d)) { return $d.ToString('s') }
        return $null
    }
    $h = @{ 'X-Api-Key' = $p.Key; Accept = 'application/json' }
    $r = Invoke-RestMethod -Uri ($p.Url + '/api/v3/movie') -Headers $h -TimeoutSec 120 -UseBasicParsing
    $out = New-Object Collections.ArrayList
    foreach ($m in $r) {
        if ($m.hasFile -or -not $m.monitored) { continue }
        $poster = $null
        $img = @($m.images | Where-Object { $_.coverType -eq 'poster' } | Select-Object -First 1)
        if ($img.Count) { $poster = [string]$img[0].remoteUrl; if (-not $poster) { $poster = $null } }
        [void]$out.Add(@{
            TmdbId = [int]$m.tmdbId; Title = [string]$m.title; Year = [int]$m.year; Path = [string]$m.path; TitleSlug = [string]$m.titleSlug
            Status = [string]$m.status; Available = [bool]$m.isAvailable; MinAvailability = [string]$m.minimumAvailability
            InCinemas = (D $m.inCinemas); Digital = (D $m.digitalRelease); Physical = (D $m.physicalRelease)
            Poster = $poster; Overview = [string]$m.overview; Runtime = [int]$m.runtime; Genres = @($m.genres | ForEach-Object { [string]$_ }); Studio = [string]$m.studio
        })
    }
    $sync.Result = $out.ToArray()
}

function Start-UpcomingFetch([switch]$Quiet) {
    if (-not $Settings.RadarrUrl -or -not $Settings.RadarrKey) { return }
    if (Test-Busy 'Upcoming') { return }
    [void](Start-BgJob 'Upcoming' $UpcomingWork @{ Url = (Normalize-ServiceUrl $Settings.RadarrUrl); Key = ([string]$Settings.RadarrKey).Trim() } $null ${function:On-UpcomingDone})
}

function On-UpcomingDone($sync) {
    if ($sync.Error -or $null -eq $sync.Result) { Write-Log "Upcoming check failed: $($sync.Error)"; return }
    $Script:Upcoming = @($sync.Result)
    $Script:UpcomingChecked = (Get-Date).ToString('s')
    PH-SaveJson @{ Checked = $Script:UpcomingChecked; Films = $Script:Upcoming } $Files.Upcoming
    Build-UpcomingViews
    Refresh-Rail
    if ($Script:CurShelf.Kind -eq 'smart' -and $Script:CurShelf.Id -eq 'soon') { Apply-Filter }
    $Script:Dirty.Health = $true
    $n = @($Script:UpcomingViews).Count
    if ($n) { Status ("Radarr: $n film$(if ($n -ne 1) { 's' }) coming soon" + $(if ($Script:UpcomingViews[0].NextText) { " — next up: $($Script:UpcomingViews[0].Title), $($Script:UpcomingViews[0].NextText)" } else { '' })) }
}

function Get-ShelfForRadarrPath([string]$path) {
    $parts = @($path -split '[\\/]' | Where-Object { $_ })
    if ($parts.Count -lt 2) { return '' }
    $parent = $parts[-2]
    $hit = @(Get-ShelfList | Where-Object { (([string]$_['Name']) -split ' › ')[-1] -ieq $parent } | Select-Object -First 1)
    if ($hit.Count) { return [string]$hit[0]['Name'] }
    return $parent
}

# The date that matters for a film you will watch at home: the earliest digital/disc date, else the cinema date
function Get-ReleaseInfo($u) {
    $today = (Get-Date).Date
    $cin = PH-Date $u['InCinemas']; $dig = PH-Date $u['Digital']; $phy = PH-Date $u['Physical']
    $homeDates = @(@($dig, $phy) | Where-Object { $_ -gt [datetime]::MinValue } | Sort-Object)
    $homeDate = $(if ($homeDates.Count) { $homeDates[0] } else { [datetime]::MinValue })
    $homeKind = $(if ($homeDate -eq [datetime]::MinValue) { '' } elseif ($homeDate -eq $dig) { 'Digital' } else { 'Disc' })
    $out = @{ Cinema = $cin; Home = $homeDate; HomeKind = $homeKind; Next = [datetime]::MaxValue; NextLabel = ''; Stage = 'announced'; Released = $false }
    if ($homeDate -gt [datetime]::MinValue -and $homeDate.Date -le $today) { $out.Stage = 'out'; $out.Released = $true; $out.Next = $homeDate; $out.NextLabel = "$homeKind release" }
    elseif ($cin -gt [datetime]::MinValue -and $cin.Date -le $today) { $out.Stage = 'cinemas'; $out.Next = $(if ($homeDate -gt [datetime]::MinValue) { $homeDate } else { [datetime]::MaxValue }); $out.NextLabel = $(if ($homeDate -gt [datetime]::MinValue) { "$homeKind release" } else { 'Home release date not set' }) }
    elseif ($cin -gt [datetime]::MinValue) { $out.Stage = 'soon'; $out.Next = $cin; $out.NextLabel = 'In cinemas' }
    elseif ($homeDate -gt [datetime]::MinValue) { $out.Stage = 'soon'; $out.Next = $homeDate; $out.NextLabel = "$homeKind release" }
    # no dates at all: trust Radarr's own 'available' flag
    if ($out.Stage -eq 'announced' -and [bool]$u['Available']) { $out.Released = $true }
    return $out
}

function Format-Countdown([datetime]$d) {
    if ($d -eq [datetime]::MaxValue -or $d -eq [datetime]::MinValue) { return 'date not announced' }
    $days = [int]($d.Date - (Get-Date).Date).TotalDays
    if ($days -eq 0) { return 'today' }
    if ($days -eq 1) { return 'tomorrow' }
    if ($days -lt 0) { return "$(-$days) days ago" }
    if ($days -lt 60) { return "in $days days" }
    return ('in {0} months' -f [math]::Round($days / 30.4))
}

# A tidy card for the Coming soon tooltip: title, release dates, shelf, story
function New-UpcomingTip($u, $ri, [string]$shelf) {
    $cream = $Window.FindResource('Cream'); $dim = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromArgb(0xA6, 0xF6, 0xEB, 0xD9))
    $sp = New-Object Windows.Controls.StackPanel; $sp.MaxWidth = 420
    $t = New-Object Windows.Controls.TextBlock; $t.Text = [string]$u['Title']; $t.FontFamily = 'Georgia'; $t.FontSize = 19; $t.Foreground = $cream
    [void]$sp.Children.Add($t)
    if ($u['Year']) { $y = New-Object Windows.Controls.TextBlock; $y.Text = [string]$u['Year'] + $(if (@($u['Genres']).Count) { '   ·   ' + (@($u['Genres'] | Select-Object -First 3) -join ', ') } else { '' }); $y.Foreground = $dim; $y.FontSize = 12; $y.Margin = New-Object Windows.Thickness 0, 2, 0, 0; [void]$sp.Children.Add($y) }
    $g = New-Object Windows.Controls.Grid; $g.Margin = New-Object Windows.Thickness 0, 10, 0, 0
    $c0 = New-Object Windows.Controls.ColumnDefinition; $c0.Width = New-Object Windows.GridLength 104
    [void]$g.ColumnDefinitions.Add($c0); [void]$g.ColumnDefinitions.Add((New-Object Windows.Controls.ColumnDefinition))
    $rows = New-Object Collections.ArrayList
    if ($ri.Cinema -gt [datetime]::MinValue) { [void]$rows.Add(@('IN CINEMAS', $ri.Cinema)) }
    $dg = PH-Date $u['Digital']; if ($dg -gt [datetime]::MinValue) { [void]$rows.Add(@('DIGITAL', $dg)) }
    $ds = PH-Date $u['Physical']; if ($ds -gt [datetime]::MinValue) { [void]$rows.Add(@('DISC', $ds)) }
    if ($rows.Count -eq 0) { [void]$rows.Add(@('RELEASE', 'not announced yet')) }
    [void]$rows.Add(@('LANDS ON', $shelf))
    $today = (Get-Date).Date; $i = 0
    foreach ($r in $rows) {
        [void]$g.RowDefinitions.Add((New-Object Windows.Controls.RowDefinition))
        $l = New-Object Windows.Controls.TextBlock; $l.Text = $r[0]; $l.FontSize = 10.5; $l.FontWeight = [Windows.FontWeights]::Bold; $l.Foreground = $dim; $l.VerticalAlignment = 'Center'; $l.Margin = New-Object Windows.Thickness 0, 3, 0, 3
        $v = New-Object Windows.Controls.TextBlock; $v.Foreground = $cream; $v.FontSize = 13.5; $v.Margin = New-Object Windows.Thickness 0, 3, 0, 3
        if ($r[1] -is [datetime]) {
            $v.Text = $r[1].ToString('d MMM yyyy')
            if ($r[1].Date -le $today) { $v.Text += '   (out)'; $v.Opacity = 0.7 }
        } else { $v.Text = [string]$r[1] }
        [Windows.Controls.Grid]::SetRow($l, $i); [Windows.Controls.Grid]::SetRow($v, $i); [Windows.Controls.Grid]::SetColumn($v, 1)
        [void]$g.Children.Add($l); [void]$g.Children.Add($v); $i++
    }
    [void]$sp.Children.Add($g)
    if ($u['Overview']) {
        $ln = New-Object Windows.Controls.Border; $ln.Height = 1; $ln.Background = New-Object Windows.Media.SolidColorBrush ([Windows.Media.Color]::FromRgb(0x2A, 0x5F, 0x5C)); $ln.Margin = New-Object Windows.Thickness 0, 10, 0, 10
        [void]$sp.Children.Add($ln)
        $ov = [string]$u['Overview']; if ($ov.Length -gt 320) { $ov = $ov.Substring(0, 320).TrimEnd() + '…' }
        $o = New-Object Windows.Controls.TextBlock; $o.Text = $ov; $o.TextWrapping = 'Wrap'; $o.FontSize = 13; $o.LineHeight = 19; $o.Foreground = $cream; $o.Opacity = 0.9
        [void]$sp.Children.Add($o)
    }
    $h = New-Object Windows.Controls.TextBlock; $h.Text = 'Double-click to open in Radarr'; $h.FontSize = 11.5; $h.FontStyle = [Windows.FontStyles]::Italic; $h.Foreground = $dim; $h.Margin = New-Object Windows.Thickness 0, 10, 0, 0
    [void]$sp.Children.Add($h)
    return , $sp
}

function Build-UpcomingViews {
    $views = foreach ($u in @($Script:Upcoming)) {
        if (Test-IgnoredPath ([string]$u['Path'])) { continue }
        $ri = Get-ReleaseInfo $u
        if ($ri.Released) { continue }      # out already — that's a Health item, not "coming soon"
        $shelf = Get-ShelfForRadarrPath ([string]$u['Path'])
        $badge = ''   # no label over the posters — the page is already 'Coming soon' and the dates are under each one
        $nextText = ''
        if ($ri.Next -ne [datetime]::MaxValue) { $nextText = $ri.Next.ToString('d MMM yyyy') + ' · ' + (Format-Countdown $ri.Next) } else { $nextText = 'date not announced yet' }
        $tip = [Windows.Controls.StackPanel](New-UpcomingTip $u $ri $shelf)   # unwrap it, or WPF just shows the type name
        $month = $(if ($ri.Next -ne [datetime]::MaxValue) { $ri.Next.ToString('MMMM yyyy') } else { 'Date not announced' })
        $genres = @($u['Genres'] | Where-Object { $_ })
        [pscustomobject]@{
            IsFilm = $false; IsUpcoming = $true; Key = 'soon|' + $u['TmdbId']; TmdbId = [int]$u['TmdbId']; TitleSlug = [string]$u['TitleSlug']
            Title = [string]$u['Title']; Year = [int]$u['Year']; YearText = [string]$u['Year']; Shelf = $shelf; ShelfBrush = (Get-ShelfColor $shelf)
            Poster = $u['Poster']; Res = $badge; ResVis = $(if ($badge) { 'Visible' } else { 'Collapsed' }); WatchedVis = 'Collapsed'; FavVis = 'Collapsed'; ListVis = 'Collapsed'
            Sub = $(if ($ri.NextLabel -and $ri.Next -ne [datetime]::MaxValue) { "$($ri.NextLabel) " + $ri.Next.ToString('d MMM') + ' · ' + (Format-Countdown $ri.Next) } else { $nextText })
            NextText = $nextText; NextDate = $ri.Next; MonthKey = $month; Tip = $tip; Path = [string]$u['Path']
            GenreText = ($genres -join ', '); RuntimeText = (Format-Runtime ([int]$u['Runtime'])); RatingText = ''; MyStars = ''; SizeText = ''; WatchedText = ''
            AddedText = $(if ($ri.Next -ne [datetime]::MaxValue) { $ri.Next.ToString('dd MMM yyyy') } else { '' })
            Size = 0.0; Runtime = [int]$u['Runtime']; Watched = $false
            SearchText = (([string]$u['Title'], [string]$u['Year'], $shelf, ($genres -join ' '), [string]$u['Studio']) -join ' | ').ToLowerInvariant()
        }
    }
    $Script:UpcomingViews = @($views | Sort-Object NextDate, Title)
}

# Films Radarr is still waiting for although their release date has passed
function Get-OverdueRadarr {
    return @(foreach ($u in @($Script:Upcoming)) { $ri = Get-ReleaseInfo $u; if ($ri.Released) { @{ U = $u; R = $ri } } })
}

# NAS folder ↔ Radarr path match on the last two parts ("Horror\Film (2027)")
function Get-PathTail([string]$p) {
    $parts = @($p -split '[\\/]' | Where-Object { $_ })
    if ($parts.Count -ge 2) { return ($parts[-2] + '/' + $parts[-1]).ToLowerInvariant() }
    if ($parts.Count -eq 1) { return $parts[0].ToLowerInvariant() }
    return ''
}

function Open-InRadarr($v) {
    if (-not $Settings.RadarrUrl) { return }
    $slug = $v.TitleSlug; if (-not $slug) { $slug = [string]$v.TmdbId }
    Open-Url ((Normalize-ServiceUrl $Settings.RadarrUrl) + '/movie/' + $slug)
}


# =====================================================================================
#  Awards — Oscars, BAFTAs and Golden Globes from Wikidata (free, no key), matched by TMDb id
# =====================================================================================
$Files.Awards = Join-Path $DataDir 'awards.json'
$Script:Awards = @{ Checked = ''; Ids = @(); Films = @{}; Lists = @{} }
$j = PH-LoadJson $Files.Awards
if ($j) { foreach ($k in 'Checked', 'Ids', 'Films', 'Lists') { if ($null -ne $j[$k]) { $Script:Awards[$k] = $j[$k] } } }
Remove-Variable j -ErrorAction SilentlyContinue

$AwardsWork = {
    param($sync, $p)
    function Ask-Wikidata([string]$q) {
        $h = @{ Accept = 'application/sparql-results+json'; 'User-Agent' = 'PictureHouse/1.3 (personal film library app; PowerShell)' }
        $r = Invoke-RestMethod -Method Post -Uri 'https://query.wikidata.org/sparql' -Headers $h -Body @{ query = $q } -ContentType 'application/x-www-form-urlencoded' -TimeoutSec 90 -UseBasicParsing
        return @($r.results.bindings)
    }
    $films = @{}
    $ids = @($p.Ids)
    # 1) awards and nominations for the films you own (the film itself, or a person "for" that film)
    $batch = 40; $ok = 0; $lastErr = ''
    for ($i = 0; $i -lt $ids.Count; $i += $batch) {
        if ($sync.Cancel) { return }
        $hi = [math]::Min($ids.Count, $i + $batch)
        $sync.Status = "Checking awards on Wikidata  ·  $hi of $($ids.Count) films"
        $vals = (@($ids[$i..($hi - 1)]) | ForEach-Object { '"' + $_ + '"' }) -join ' '
        # optimizer "None" makes Wikidata run the steps in the order written: your films first, then their awards —
        # without it the server can try to scan every award statement and time out (HTTP 504)
        $q = @"
SELECT DISTINCT ?tmdb ?awardLabel ?kind ?year WHERE {
  hint:Query hint:optimizer "None" .
  VALUES ?tmdb { $vals }
  ?film wdt:P4947 ?tmdb .
  {
    { ?film p:P166 ?st . ?st ps:P166 ?award . BIND("won" AS ?kind) }
    UNION { ?film p:P1411 ?st . ?st ps:P1411 ?award . BIND("nom" AS ?kind) }
    UNION { ?st pq:P1686 ?film . ?st ps:P166 ?award . BIND("won" AS ?kind) }
    UNION { ?st pq:P1686 ?film . ?st ps:P1411 ?award . BIND("nom" AS ?kind) }
  }
  ?award rdfs:label ?awardLabel . FILTER(LANG(?awardLabel) = "en")
  FILTER(STRSTARTS(?awardLabel, "Academy Award for") || STRSTARTS(?awardLabel, "BAFTA Award for") || STRSTARTS(?awardLabel, "Golden Globe Award for"))
  OPTIONAL { ?st pq:P585 ?date . BIND(YEAR(?date) AS ?year) }
}
"@
        $rows = $null
        for ($try = 1; $try -le 2 -and $null -eq $rows; $try++) {
            try { $rows = @(Ask-Wikidata $q) } catch { $lastErr = $_.Exception.Message; Start-Sleep -Seconds 3 }
        }
        if ($null -eq $rows) { continue }
        $ok++
        foreach ($b in $rows) {
            $t = [string]$b.tmdb.value; $a = [string]$b.awardLabel.value; $k = [string]$b.kind.value
            $y = 0; if ($b.year) { [void][int]::TryParse([string]$b.year.value, [ref]$y) }
            if (-not $films.ContainsKey($t)) { $films[$t] = @{} }
            $prev = $films[$t][$a]
            if (-not $prev -or ($prev.K -eq 'nom' -and $k -eq 'won')) { $films[$t][$a] = @{ A = $a; K = $k; Y = $y } }
        }
        Start-Sleep -Milliseconds 400
    }
    if ($ok -eq 0) { throw "Wikidata didn't answer: $lastErr" }
    $outFilms = @{}
    foreach ($t in $films.Keys) { $outFilms[$t] = @($films[$t].Values) }

    # 2) every Best Picture (Oscar) and Best Film (BAFTA) winner, for the "what am I missing" lists
    $sync.Status = 'Fetching the Best Picture winners…'
    $q2 = @'
SELECT DISTINCT ?which ?tmdb ?filmLabel ?year WHERE {
  hint:Query hint:optimizer "None" .
  VALUES (?which ?lbl) { ("oscar" "Academy Award for Best Picture"@en) ("bafta" "BAFTA Award for Best Film"@en) }
  ?award rdfs:label ?lbl .
  ?st ps:P166 ?award .
  ?film p:P166 ?st .
  ?film wdt:P4947 ?tmdb .
  OPTIONAL { ?st pq:P585 ?d . BIND(YEAR(?d) AS ?year) }
  OPTIONAL { ?film rdfs:label ?filmLabel . FILTER(LANG(?filmLabel) = "en") }
}
'@
    $lists = @{ oscar = @{}; bafta = @{} }
    $winners = @(); try { $winners = @(Ask-Wikidata $q2) } catch { $sync.Note = 'Best Picture list: ' + $_.Exception.Message }
    foreach ($b in $winners) {
        $w = [string]$b.which.value; $t = [string]$b.tmdb.value
        if (-not $lists.ContainsKey($w) -or $t -notmatch '^\d+$') { continue }
        $y = 0; if ($b.year) { [void][int]::TryParse([string]$b.year.value, [ref]$y) }
        if (-not $lists[$w].ContainsKey($t)) { $lists[$w][$t] = @{ Id = [int]$t; Title = [string]$b.filmLabel.value; AwardYear = $y; Year = 0; Release = ''; Poster = '' } }
    }
    # posters and release dates from TMDb (only for films not looked up before)
    $known = $p.Known
    $todo = @(); foreach ($w in $lists.Keys) { foreach ($t in $lists[$w].Keys) { $todo += , @($w, $t) } }
    $n = 0
    foreach ($x in $todo) {
        if ($sync.Cancel) { break }
        $w = $x[0]; $t = $x[1]; $e = $lists[$w][$t]; $n++
        $k = $known[$t]
        if ($k) { $e.Title = [string]$k['Title']; $e.Year = [int]$k['Year']; $e.Release = [string]$k['Release']; $e.Poster = [string]$k['Poster']; continue }
        if (-not $p.Key) { continue }
        $sync.Status = "Fetching posters for the award winners  ·  $n of $($todo.Count)"
        try {
            $m = PH-Tmdb $p.Key "/movie/$t" @{ language = $p.Lang }
            if ($m) {
                if ($m.title) { $e.Title = [string]$m.title }
                $e.Release = [string]$m.release_date
                if ($e.Release.Length -ge 4) { $e.Year = [int]$e.Release.Substring(0, 4) }
                $e.Poster = PH-ImgUrl $m.poster_path 'w342'
                $known[$t] = @{ Title = $e.Title; Year = $e.Year; Release = $e.Release; Poster = $e.Poster }
            }
        } catch { if ($_.Exception.Message -match '401') { $p.Key = '' } }
        Start-Sleep -Milliseconds 60
    }
    $outLists = @{}
    foreach ($w in $lists.Keys) { $outLists[$w] = @($lists[$w].Values | Sort-Object { $_.AwardYear } -Descending) }
    $sync.Result = @{ Films = $outFilms; Lists = $outLists; Partial = ($ok * $batch -lt $ids.Count) }
}

function Start-AwardsFetch([switch]$Auto) {
    if (Test-Busy 'Awards') { return }
    $ids = @($Script:AllViews | Where-Object { $_.TmdbId -gt 0 } | ForEach-Object { [string]$_.TmdbId } | Select-Object -Unique | Sort-Object)
    if ($ids.Count -eq 0) { if (-not $Auto) { Tell 'Fetch film info first — awards are matched by TMDb id.' }; return }
    if ($Auto) {
        $last = PH-Date $Script:Awards.Checked
        $seen = New-Object 'Collections.Generic.HashSet[string]'; foreach ($x in @($Script:Awards.Ids)) { [void]$seen.Add([string]$x) }
        $new = @($ids | Where-Object { -not $seen.Contains($_) }).Count
        if ($last -gt (Get-Date).AddDays(-14) -and $new -eq 0) { return }
    }
    # reuse posters already looked up
    $known = [hashtable]::Synchronized(@{})
    foreach ($w in @($Script:Awards.Lists.Keys)) { foreach ($e in @($Script:Awards.Lists[$w])) { if ($e -and $e['Poster']) { $known[[string]$e['Id']] = @{ Title = $e['Title']; Year = $e['Year']; Release = $e['Release']; Poster = $e['Poster'] } } } }
    $Script:AwardsIds = $ids
    $Script:AwardsAuto = [bool]$Auto
    [void](Start-BgJob 'Awards' $AwardsWork @{ Ids = $ids; Key = $Settings.TmdbKey; Lang = $Settings.Language; Known = $known } $null ${function:On-AwardsDone})
}

function On-AwardsDone($sync) {
    if ($sync.Error -or -not $sync.Result) {
        Write-Log "Awards check failed: $($sync.Error)"
        if (-not $Script:AwardsAuto) { Tell ("Couldn't check awards on Wikidata.`n`n" + $sync.Error) 'Warning' }
        return
    }
    if ($sync.Note) { Write-Log "Awards: $($sync.Note)" }
    $lists = $sync.Result.Lists
    if (-not @($lists.Values | Where-Object { @($_).Count }).Count -and $Script:Awards.Lists) { $lists = $Script:Awards.Lists }   # keep the last good winners lists
    $Script:Awards = @{ Checked = (Get-Date).ToString('s'); Ids = $Script:AwardsIds; Films = $sync.Result.Films; Lists = $lists }
    PH-SaveJson $Script:Awards $Files.Awards
    $won = @($Script:Awards.Films.Keys | Where-Object { @($Script:Awards.Films[$_] | Where-Object { $_.K -eq 'won' -or $_['K'] -eq 'won' }).Count }).Count
    Write-Log "Awards: $($Script:Awards.Films.Count) of your films have Oscar/BAFTA/Golden Globe wins or nominations ($won winners)."
    Status "Awards checked — $($Script:Awards.Films.Count) of your films are award winners or nominees."
    Refresh-Rail
    $Script:Dirty.Collections = $true
    if ($UI.navCollections.IsChecked) { Refresh-Collections }
    if ($Script:CurShelf.Kind -eq 'smart' -and $Script:CurShelf.Id -eq 'awards') { Apply-Filter }
    if ($Script:CurKey) { Show-Detail $Script:CurKey }
}

# ---- helpers used by the shelf, the film panel and Collections ----
function Get-FilmAwards($v) {
    if (-not $v -or $v.TmdbId -le 0 -or -not $Script:Awards.Films) { return @() }
    return @($Script:Awards.Films[[string]$v.TmdbId] | Where-Object { $_ })
}
function Split-AwardName([string]$label) {
    # "Academy Award for Best Picture" -> Oscar / Best Picture
    if ($label -match '^Academy Award for (.+)$') { return @{ Org = 'Oscar'; Order = 1; What = $Matches[1] } }
    if ($label -match '^BAFTA Award for (.+)$') { return @{ Org = 'BAFTA'; Order = 2; What = $Matches[1] } }
    if ($label -match '^Golden Globe Award for (.+)$') { return @{ Org = 'Golden Globe'; Order = 3; What = $Matches[1] } }
    return @{ Org = 'Award'; Order = 9; What = $label }
}
function Get-AwardTier($v) {
    $best = $null
    foreach ($a in (Get-FilmAwards $v)) {
        $s = Split-AwardName ([string]$a['A'])
        $rank = $s.Order + $(if ($a['K'] -eq 'won') { 0 } else { 10 })
        if (-not $best -or $rank -lt $best.Rank) { $best = @{ Rank = $rank; Org = $s.Org; Won = ($a['K'] -eq 'won') } }
    }
    if (-not $best) { return '' }
    return ('{0:00}|{1} {2}' -f $best.Rank, $best.Org, $(if ($best.Won) { 'winners' } else { 'nominees' }))
}
function Format-FilmAwards($v) {
    # one line per organisation: "Oscars — won Best Picture, Best Director · nominated Best Actor"
    $by = @{}
    foreach ($a in (Get-FilmAwards $v)) {
        $s = Split-AwardName ([string]$a['A'])
        if (-not $by.ContainsKey($s.Org)) { $by[$s.Org] = @{ Order = $s.Order; Won = (New-Object Collections.ArrayList); Nom = (New-Object Collections.ArrayList) } }
        if ($a['K'] -eq 'won') { [void]$by[$s.Org].Won.Add($s.What) } else { [void]$by[$s.Org].Nom.Add($s.What) }
    }
    $lines = foreach ($org in @($by.Keys | Sort-Object { $by[$_].Order })) {
        $e = $by[$org]; $bits = @()
        if ($e.Won.Count) { $bits += ('won ' + (@($e.Won | Sort-Object -Unique) -join ', ')) }
        if ($e.Nom.Count) { $bits += ('nominated for ' + (@($e.Nom | Sort-Object -Unique) -join ', ')) }
        $plural = $(if ($org -eq 'Oscar') { 'Oscars' } elseif ($org -eq 'Golden Globe') { 'Golden Globes' } else { 'BAFTAs' })
        "★  $plural — " + ($bits -join '  ·  ')
    }
    return (@($lines) -join "`n")
}

# Oscar Best Picture and BAFTA Best Film winners, shown in Collections like a franchise
$AwardLists = @(
    @{ Id = -1; Key = 'oscar'; Name = '★ Oscar — Best Picture winners'; Overview = 'Every film that won the Academy Award for Best Picture. The ones on your shelves are in full colour; the rest you can send to Radarr or Seerr.' },
    @{ Id = -2; Key = 'bafta'; Name = '★ BAFTA — Best Film winners'; Overview = 'Every winner of the BAFTA Award for Best Film. The ones on your shelves are in full colour; the rest you can send to Radarr or Seerr.' }
)
function Get-AwardCollection([int]$id) {
    $d = @($AwardLists | Where-Object { $_.Id -eq $id }); if (-not $d.Count) { return $null }
    $parts = @($Script:Awards.Lists[$d[0].Key] | Where-Object { $_ })
    if (-not $parts.Count) { return $null }
    return @{ Name = $d[0].Name; Overview = $d[0].Overview
              Parts = @($parts | ForEach-Object {
                  $rel = [string]$_['Release']; if (-not $rel -and [int]$_['AwardYear'] -gt 1900) { $rel = '{0}-06-01' -f ([int]$_['AwardYear'] - 1) }
                  $yr = [int]$_['Year']; if (-not $yr -and [int]$_['AwardYear'] -gt 1900) { $yr = [int]$_['AwardYear'] - 1 }
                  @{ Id = [int]$_['Id']; Title = [string]$_['Title']; Year = $yr; Release = $rel; Poster = $(if ($_['Poster']) { [string]$_['Poster'] } else { $null }); AwardYear = [int]$_['AwardYear'] } }) }
}

