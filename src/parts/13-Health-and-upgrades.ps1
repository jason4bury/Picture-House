# Picture House, part 13 of 20: Health, and Upgrades & duplicates.
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.

# =====================================================================================
#  Health
# =====================================================================================
$Script:HealthRows = @()
function Add-HealthRow($list, [string]$issue, $v, [string]$detail, [string]$path = '') {
    $film = ''; $shelf = ''; $key = ''
    if ($v) { $film = $v.Title + $(if ($v.Year) { " ($($v.Year))" } else { '' }); $shelf = $v.Shelf; $key = $v.Key; if (-not $path) { $path = $v.Path } }
    [void]$list.Add([pscustomobject]@{ Issue = $issue; Film = $film; Shelf = $shelf; Detail = $detail; Path = $path; Key = $key })
}

function Run-Health {
    $list = New-Object Collections.ArrayList
    # empty folders Radarr made for films that aren't out yet are not problems
    $waiting = @{}; foreach ($u in @($Script:Upcoming)) { $waiting[(Get-PathTail ([string]$u['Path']))] = $u }
    foreach ($e in @($Script:ScanErrors)) {
        $ep = [string]$e['Path']; $u = $waiting[(Get-PathTail $ep)]
        if ($u) {
            $ri = Get-ReleaseInfo $u
            if (-not $ri.Released) { continue }
            $when = $(if ($ri.Home -gt [datetime]::MinValue) { "$($ri.HomeKind) release was " + $ri.Home.ToString('d MMM yyyy') + " ($(Format-Countdown $ri.Home))" } else { 'Radarr says it is available now' })
            Add-HealthRow $list 'Released — still missing' $null "$($u['Title']) ($($u['Year'])): $when, but the folder is empty" $ep
            continue
        }
        Add-HealthRow $list ([string]$e['Type']) $null ([string]$e['Detail']) $ep
    }
    $byTmdb = @{}; $byName = @{}
    foreach ($v in $Script:AllViews) {
        $rec = $Script:Lib[$v.Key]; $m = $Script:Meta[$v.Key]
        if (-not $v.HasInfo) {
            $why = 'No film info yet'; if ($Script:MatchFail.ContainsKey($v.Key)) { $why = 'TMDb: ' + $Script:MatchFail[$v.Key] }
            Add-HealthRow $list 'Needs film info' $v $why
        }
        if (-not $v.Poster) { Add-HealthRow $list 'No poster' $v 'Fetch info, or add poster.jpg to the folder' }
        if ([int]$rec['Year'] -eq 0) { Add-HealthRow $list 'No year in the name' $v ('Rename to “' + $v.Title + $(if ($v.Year) { " ($($v.Year))" } else { ' (Year)' }) + '”') }
        if ($m -and $m['Source'] -eq 'tmdb') {
            $py = [int]$rec['Year']; $my = [int]$m['Year']
            if ($py -gt 0 -and $my -gt 0 -and [math]::Abs($py - $my) -gt 1) { Add-HealthRow $list 'Year differs from TMDb' $v "Name says $py, TMDb says $my — maybe the wrong match?" }
            $pn = PH-NormTitle ([string]$rec['Title'])
            if ($pn -and $pn -ne (PH-NormTitle ([string]$m['Title'])) -and $pn -ne (PH-NormTitle ([string]$m['OriginalTitle']))) {
                Add-HealthRow $list 'Name differs from TMDb' $v ('On the NAS: “' + $rec['Title'] + '”   ·   TMDb: “' + $m['Title'] + '”')
            }
        }
        if ($v.TmdbId -gt 0) { $k = [string]$v.TmdbId; if (-not $byTmdb.ContainsKey($k)) { $byTmdb[$k] = New-Object Collections.ArrayList }; [void]$byTmdb[$k].Add($v) }
        else { $k = (PH-NormTitle $v.Title) + '|' + $v.Year; if (-not $byName.ContainsKey($k)) { $byName[$k] = New-Object Collections.ArrayList }; [void]$byName[$k].Add($v) }
        if ($v.Res -eq 'SD' -and -not $rec['Disc']) { Add-HealthRow $list 'Standard definition' $v 'See the Upgrades tab to choose a better copy' }
        if ([int]$rec['Parts'] -gt 1) { Add-HealthRow $list 'Split into parts' $v ("$($rec['Parts']) files (CD1/CD2…) — plays as a playlist") }
        if (-not $rec['IsFolder']) { Add-HealthRow $list 'Not in its own folder' $v 'Radarr, Plex and Jellyfin prefer one folder per film' }
        elseif (-not $rec['Disc']) {
            $fn = PH-NormTitle ([IO.Path]::GetFileNameWithoutExtension([string]$rec['File']))
            $dn = PH-NormTitle ([IO.Path]::GetFileName([string]$rec['Path']))
            $dnNoYear = PH-NormTitle (PH-ParseName ([IO.Path]::GetFileName([string]$rec['Path']))).Title
            if ($fn -and $dnNoYear -and -not $fn.StartsWith($dnNoYear)) { Add-HealthRow $list 'File name ≠ folder name' $v ([IO.Path]::GetFileName([string]$rec['File'])) }
        }
    }
    foreach ($g in @($byTmdb.Values) + @($byName.Values)) {
        if ($g.Count -gt 1) { foreach ($v in $g) { Add-HealthRow $list 'Possible duplicate' $v ("$($g.Count) copies: " + (@($g | ForEach-Object { $_.Shelf + ' / ' + $_.Res }) -join '; ') + '  ·  see Upgrades → Duplicates') } }
    }
    foreach ($r in @($Script:RadarrRows)) { [void]$list.Add($r) }
    $Script:HealthRows = @($list | Sort-Object Issue, Film)
    $Script:Dirty.Health = $false
    Refresh-HealthFilter
}

function Refresh-HealthFilter {
    $counts = @($Script:HealthRows | Group-Object Issue | Sort-Object Name)
    $items = @("Everything ($($Script:HealthRows.Count))") + @($counts | ForEach-Object { "$($_.Name) ($($_.Count))" })
    $prev = [string]$UI.cbHealthFilter.SelectedItem
    $prevName = $prev -replace ' \(\d+\)$', ''
    $Script:Loading = $true
    $UI.cbHealthFilter.ItemsSource = $items
    $hit = @($items | Where-Object { ($_ -replace ' \(\d+\)$', '') -eq $prevName })
    if ($hit.Count) { $UI.cbHealthFilter.SelectedItem = $hit[0] } else { $UI.cbHealthFilter.SelectedIndex = 0 }
    $Script:Loading = $false
    Apply-HealthFilter
    $UI.wpHealthSummary.Children.Clear()
    foreach ($c in ($counts | Sort-Object Count -Descending | Select-Object -First 8)) {
        $chip = New-Chip ("$($c.Name)  $($c.Count)") ("health|" + $c.Name) '#FFFCF6'
        $chip.BorderBrush = (New-Object Windows.Media.BrushConverter).ConvertFromString((Convert-PHColour '#E2D9C9')); $chip.BorderThickness = New-Object Windows.Thickness 1
        $chip.Add_MouseLeftButtonUp({ $n = ([string]$this.Tag).Substring(7); $hit = @($UI.cbHealthFilter.Items | Where-Object { ($_ -replace ' \(\d+\)$', '') -eq $n }); if ($hit.Count) { $UI.cbHealthFilter.SelectedItem = $hit[0] } })
        [void]$UI.wpHealthSummary.Children.Add($chip)
    }
}
function Apply-HealthFilter {
    $sel = ([string]$UI.cbHealthFilter.SelectedItem) -replace ' \(\d+\)$', ''
    if (-not $sel -or $sel -eq 'Everything') { $UI.dgHealth.ItemsSource = $Script:HealthRows }
    else { $UI.dgHealth.ItemsSource = @($Script:HealthRows | Where-Object { $_.Issue -eq $sel }) }
}

$Script:RadarrRows = @()
function Compare-Radarr {
    if (-not $Settings.RadarrUrl -or -not $Settings.RadarrKey) { Tell 'Add your Radarr address and API key in Settings first.'; return }
    Invoke-Async 'Asking Radarr for its film list…' { param($v) @(Invoke-Radarr 'GET' '/movie' $null) } @{} { param($r) Compare-RadarrDone @($r | Where-Object { $_ }) } { param($err) Tell ("Couldn't connect to Radarr.`n`n" + $err) 'Warning' }
}
function Compare-RadarrDone($movies) {
    $mine = @{}; foreach ($v in $Script:AllViews) { if ($v.TmdbId -gt 0) { $mine[[string]$v.TmdbId] = $v } }
    $theirs = @{}; foreach ($m in $movies) { $theirs[[string]$m.tmdbId] = $m }
    $list = New-Object Collections.ArrayList
    $notOut = 0
    foreach ($m in $movies) {
        $k = [string]$m.tmdbId
        $label = [string]$m.title + $(if ($m.year) { " ($($m.year))" } else { '' })
        if ($m.hasFile -and -not $mine.ContainsKey($k)) {
            [void]$list.Add([pscustomobject]@{ Issue = 'Radarr: has file, not found in scan'; Film = $label; Shelf = ''; Detail = 'Path differs, hidden shelf, or not matched here yet'; Path = [string]$m.path; Key = '' })
        } elseif (-not $m.hasFile -and $m.monitored -and -not $mine.ContainsKey($k)) {
            $ri = Get-ReleaseInfo @{ InCinemas = $m.inCinemas; Digital = $m.digitalRelease; Physical = $m.physicalRelease; Available = [bool]$m.isAvailable }
            if (-not $ri.Released) { $notOut++; continue }
            $when = $(if ($ri.Home -gt [datetime]::MinValue) { "$($ri.HomeKind) release was " + $ri.Home.ToString('d MMM yyyy') + " ($(Format-Countdown $ri.Home))" } else { 'Radarr says it is available now' })
            [void]$list.Add([pscustomobject]@{ Issue = 'Released — still missing'; Film = $label; Shelf = (Get-ShelfForRadarrPath ([string]$m.path)); Detail = "$when — check Radarr's queue/indexers"; Path = [string]$m.path; Key = '' })
        } elseif (-not $m.hasFile -and $m.monitored) {
            $hereToo = $mine.ContainsKey($k)
            [void]$list.Add([pscustomobject]@{ Issue = $(if ($hereToo) { 'Radarr: thinks it is missing' } else { 'Radarr: wanted (no file yet)' }); Film = $label; Shelf = $(if ($hereToo) { $mine[$k].Shelf } else { '' })
                Detail = $(if ($hereToo) { "It's on your NAS — Radarr may need a rescan of that folder" } else { 'Monitored, waiting for a download' }); Path = [string]$m.path; Key = $(if ($hereToo) { $mine[$k].Key } else { '' }) })
        }
    }
    foreach ($k in $mine.Keys) {
        if (-not $theirs.ContainsKey($k)) { $v = $mine[$k]; Add-HealthRow $list 'Not in Radarr' $v 'Radarr is not tracking this film' }
    }
    $Script:RadarrRows = $list.ToArray()
    Run-Health
    Status "Compared with Radarr: $($movies.Count) films in Radarr, $($list.Count) differences$(if ($notOut) { ", $notOut not released yet (see Coming soon)" })."
    Start-UpcomingFetch
}

# =====================================================================================
#  Upgrades & duplicates — a list to decide from; Radarr only searches when you press the button
# =====================================================================================
$Script:RadarrMovies = $null   # tmdb id -> what Radarr knows (its id, profile, whether the profile wants better)
$RadarrListWork = {
    param($sync, $p)
    $sync.Status = 'Asking Radarr about your films…'
    $h = @{ 'X-Api-Key' = $p.Key; Accept = 'application/json' }
    $profiles = @{}
    try { foreach ($q in (Invoke-RestMethod -Uri ($p.Url + '/api/v3/qualityprofile') -Headers $h -TimeoutSec 60 -UseBasicParsing)) { $profiles[[string]$q.id] = [string]$q.name } } catch { Write-Verbose ('worker, no log: optional; films just show no profile name' + ': ' + $_.Exception.Message) }
    $r = Invoke-RestMethod -Uri ($p.Url + '/api/v3/movie') -Headers $h -TimeoutSec 120 -UseBasicParsing
    $out = @{}
    foreach ($m in $r) {
        if (-not $m.tmdbId) { continue }
        $q = ''; $cut = $false
        if ($m.movieFile) { $q = [string]$m.movieFile.quality.quality.name; $cut = [bool]$m.movieFile.qualityCutoffNotMet }
        $out[[string]$m.tmdbId] = @{ Id = [int]$m.id; HasFile = [bool]$m.hasFile; CutoffNotMet = $cut; FileQuality = $q
                                     Profile = [string]$profiles[[string]$m.qualityProfileId]; Monitored = [bool]$m.monitored }
    }
    $sync.Result = $out
}
function Start-RadarrMoviesFetch([switch]$Quiet) {
    if (-not $Settings.RadarrUrl -or -not $Settings.RadarrKey) { if (-not $Quiet) { Tell 'Add your Radarr address and API key in Settings first.' }; return }
    if (Test-Busy 'RadarrList') { return }
    $Script:RadarrListQuiet = [bool]$Quiet
    [void](Start-BgJob 'RadarrList' $RadarrListWork @{ Url = (Normalize-ServiceUrl $Settings.RadarrUrl); Key = ([string]$Settings.RadarrKey).Trim() } $null ${function:On-RadarrMoviesDone})
}
function On-RadarrMoviesDone($sync) {
    if ($sync.Error -or -not $sync.Result) {
        Write-Log "Radarr film list: $($sync.Error)"
        if (-not $Script:RadarrListQuiet) { Tell ("Couldn't get the film list from Radarr.`n`n" + $sync.Error) 'Warning' }
        return
    }
    $Script:RadarrMovies = $sync.Result
    Status "Radarr knows $($Script:RadarrMovies.Count) films."
    if ($UI.navUpgrades.IsChecked) { Refresh-Upgrades }
}

# ---- After asking Radarr to do something, keep an eye on it and say what happened ----
$Script:RadarrActivity = @{}   # tmdb id -> latest news, shown on the Upgrades page
$RadarrWatchWork = {
    param($sync, $p)
    $h = @{ 'X-Api-Key' = $p.Key; Accept = 'application/json' }
    $base = $p.Url + '/api/v3'
    $since = [datetime]::UtcNow.AddMinutes(-1)
    $msg = ''; $state = ''
    if ($p.CmdId) {
        # 1) wait for the search command to finish (up to 4 minutes)
        $t0 = Get-Date
        while (((Get-Date) - $t0).TotalSeconds -lt 240 -and -not $sync.Cancel) {
            $sync.Status = "Radarr is searching for $($p.Title)…" + $(if ($state) { "  ($state)" } else { '' })
            try { $c = Invoke-RestMethod -Uri "$base/command/$($p.CmdId)" -Headers $h -TimeoutSec 20 -UseBasicParsing; $state = [string]$c.status; $msg = [string]$c.message } catch { Write-Verbose ('worker, no log: asked again in 3 seconds' + ': ' + $_.Exception.Message) }
            if ($state -in @('completed', 'failed', 'aborted', 'cancelled', 'orphaned')) { break }
            Start-Sleep -Seconds 3
        }
    }
    # 2) did it grab anything? check the download queue (several times if the film was only just added)
    $tries = $(if ($p.CmdId) { 3 } elseif ($p.Mode -eq 'grab') { 8 } else { 18 })
    $grab = $null
    for ($i = 0; $i -lt $tries -and -not $grab -and -not $sync.Cancel; $i++) {
        $sync.Status = "Checking Radarr's downloads for $($p.Title)…"
        try {
            foreach ($q in (Invoke-RestMethod -Uri "$base/queue/details?movieId=$($p.MovieId)" -Headers $h -TimeoutSec 20 -UseBasicParsing)) {
                if ($q -and $q.title) { $grab = @{ Release = [string]$q.title; Quality = [string]$q.quality.quality.name; Size = [double]$q.size; Client = [string]$q.downloadClient; State = [string]$q.status }; break }
            }
        } catch { Write-Verbose ('Carried on after a small problem' + ': ' + $_.Exception.Message) }   # worker, no log: the history is tried next
        if (-not $grab) {
            try {
                foreach ($e in (Invoke-RestMethod -Uri "$base/history/movie?movieId=$($p.MovieId)&eventType=1" -Headers $h -TimeoutSec 20 -UseBasicParsing)) {
                    if (-not $e) { continue }
                    $d = [datetime]::MinValue
                    if ($e.date -is [datetime]) { $d = $e.date.ToUniversalTime() } else { [void][datetime]::TryParse([string]$e.date, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AdjustToUniversal, [ref]$d) }
                    if ($d -ge $since) { $grab = @{ Release = [string]$e.sourceTitle; Quality = [string]$e.quality.quality.name; Size = 0; Client = ''; State = 'grabbed' }; break }
                }
            } catch { Write-Verbose ('Carried on after a small problem' + ': ' + $_.Exception.Message) }   # worker, no log: tried again on the next round
        }
        if (-not $grab -and $i -lt $tries - 1) { Start-Sleep -Seconds 5 }
    }
    $sync.Result = @{ Title = $p.Title; TmdbId = $p.TmdbId; State = $state; Message = $msg; Grab = $grab; Added = ($p.Mode -eq 'add'); Picked = ($p.Mode -eq 'grab') }
}
function Start-RadarrWatch([int]$movieId, [int]$cmdId, [string]$title, [int]$tmdbId, [string]$mode = '') {
    # mode: '' = after a search command, 'add' = just added with a search, 'grab' = you picked a copy
    if ($movieId -le 0) { return }
    if (-not $mode) { $mode = $(if ($cmdId) { 'search' } else { 'add' }) }
    [void](Start-BgJob 'RadarrWatch' $RadarrWatchWork @{ Url = (Normalize-ServiceUrl $Settings.RadarrUrl); Key = ([string]$Settings.RadarrKey).Trim()
        MovieId = $movieId; CmdId = $cmdId; Title = $title; TmdbId = $tmdbId; Mode = $mode } $null ${function:On-RadarrWatchDone})
}
function On-RadarrWatchDone($sync) {
    $r = $sync.Result
    if (-not $r) { Show-Toast "Couldn't hear back from Radarr" ([string]$sync.Error) 'warn'; return }
    $news = ''
    if ($r.Picked) {
        if ($r.Grab) {
            $g = $r.Grab
            Show-Toast "$($r.Title) is downloading" ("Your pick reached $(if ($g.Client) { $g.Client } else { 'the download client' }): $($g.Release)`nRadarr swaps it in when it finishes.") 'ok' 14
            $news = "Downloading the $($g.Quality) copy you picked"
        } else {
            Show-Toast "Radarr took your pick for $($r.Title)" 'It isn''t showing in the download queue yet — look in Radarr → Activity → Queue in a minute.' 'wait' 14
        }
    } elseif ($r.Grab) {
        $g = $r.Grab
        $what = $(if ($g.Quality) { "a $($g.Quality) copy" } else { 'a copy' })
        $size = $(if ($g.Size -gt 0) { '  ·  ' + (Format-Size $g.Size) } else { '' })
        $how = $(if ($g.Client) { "Downloading with $($g.Client)$size." } else { "Sent to your download client$size." })
        Show-Toast "Radarr found $what of $($r.Title)" ("$how`n$($g.Release)`nRadarr swaps it in when the download finishes.") 'ok' 15
        $news = "Radarr grabbed $what — downloading now"
    } elseif ($r.State -eq 'failed') {
        Show-Toast "Radarr's search for $($r.Title) failed" ($(if ($r.Message) { $r.Message } else { 'Check Radarr → System → Logs.' })) 'warn' 15
        $news = 'The last search failed — see Radarr''s logs'
    } elseif ($r.Added) {
        Show-Toast "$($r.Title) is in Radarr" 'Radarr is looking for it but hasn''t grabbed anything yet. It keeps checking by itself and it will show in Radarr''s Activity when it does.' 'ok' 12
    } else {
        Show-Toast "Radarr searched for $($r.Title) — nothing better yet" ('Nothing on your indexers beat what its quality profile wants right now.' + $(if ($r.Message) { "`nRadarr said: $($r.Message)" } else { '' })) 'wait' 15
        $news = 'Searched ' + (Get-Date).ToString('HH:mm') + ' — nothing better found yet'
    }
    Write-Log ("Radarr: " + $(if ($r.Grab) { "grabbed $($r.Grab.Release) for $($r.Title)" } else { "nothing grabbed for $($r.Title) (command $($r.State): $($r.Message))" }))
    if ($r.TmdbId -and $news) { $Script:RadarrActivity[[string]$r.TmdbId] = $news }
    if ($UI.navUpgrades.IsChecked) { Refresh-Upgrades }
}

$QualityBrush = @{ 'SD' = '#C8432B'; '720p' = '#D9902F'; '1080p' = '#3F86B0'; '4K' = '#3E8E4F' }
$QualityRank = @{ 'SD' = 1; '720p' = 2; '1080p' = 3; '4K' = 4 }
function Refresh-Upgrades {
    $vis = (Get-VisibleViews).ToArray()   # it returns a List — @() would wrap the whole List as one item
    $rows = New-Object Collections.ArrayList
    $mode = $(if ($UI.rbUpDupes.IsChecked) { 'dupes' } elseif ($UI.rbUp4K.IsChecked) { '4k' } else { '1080' })
    $pick = @()
    if ($mode -eq 'dupes') {
        $groups = @{}
        foreach ($v in $vis) {
            $k = $(if ($v.TmdbId -gt 0) { 't' + $v.TmdbId } else { 'n' + (PH-NormTitle $v.Title) + '|' + $v.Year })
            if (-not $groups.ContainsKey($k)) { $groups[$k] = New-Object Collections.ArrayList }
            [void]$groups[$k].Add($v)
        }
        foreach ($g in @($groups.Values | Where-Object { $_.Count -gt 1 } | Sort-Object { $_[0].SortTitle })) {
            $i = 0
            foreach ($v in @($g | Sort-Object { - [int]$QualityRank[[string]$_.Res] }, { - [double]$_.Size })) {
                $i++
                $others = @($g | Where-Object { $_.Key -ne $v.Key } | ForEach-Object { "$(if ($_.Res) { $_.Res } else { '?' }) on $($_.Shelf)" }) -join ', '
                $pick += , @($v, "Copy $i of $($g.Count)  ·  also: $others")
            }
        }
    } else {
        $limit = $(if ($mode -eq '4k') { 4 } else { 3 })
        foreach ($v in @($vis | Where-Object { $_.Res -and [int]$QualityRank[[string]$_.Res] -gt 0 -and [int]$QualityRank[[string]$_.Res] -lt $limit } |
                         Sort-Object { [int]$QualityRank[[string]$_.Res] }, SortTitle)) { $pick += , @($v, '') }
    }
    $inRadarr = 0; $wants = 0
    foreach ($x in $pick) {
        $v = $x[0]; $extra = $x[1]
        $rec = $Script:Lib[$v.Key]
        $bits = @(); if ($v.Year) { $bits += [string]$v.Year }; $bits += $v.Shelf; if ($v.Size -gt 0) { $bits += (Format-Size $v.Size) }
        if ($rec -and $rec['Disc']) { $bits += 'DVD / Blu-ray folder' }
        if ($extra) { $bits += $extra }
        $rm = $null; if ($Script:RadarrMovies -and $v.TmdbId -gt 0) { $rm = $Script:RadarrMovies[[string]$v.TmdbId] }
        if (-not $Script:RadarrMovies) { $rt = 'Press “Check with Radarr” to see what Radarr thinks of this copy.'; $rb = '#7B7266' }
        elseif (-not $rm) { $rt = 'Not in Radarr — add it there first if you want Radarr to find a better copy.'; $rb = '#7B7266' }
        else {
            $inRadarr++
            $prof = $(if ($rm['Profile']) { "‘$($rm['Profile'])’" } else { 'its quality profile' })
            $have = $(if ($rm['FileQuality']) { " (Radarr sees $($rm['FileQuality']))" } else { '' })
            if (-not $rm['HasFile']) { $rt = "In Radarr, but Radarr doesn't see the file — it may need a rescan of that folder."; $rb = '#D9902F' }
            elseif ($rm['CutoffNotMet']) { $wants++; $rt = "In Radarr  ·  $prof would upgrade this$have"; $rb = '#2A7F7A' }
            else { $rt = "In Radarr  ·  $prof is happy with this copy$have — a search won't replace it unless you change the profile in Radarr."; $rb = '#7B7266' }
        }
        $act = $Script:RadarrActivity[[string]$v.TmdbId]
        if ($act) { $rt = "$act   ·   $rt"; $rb = $(if ($Script:PHDark) { '#8CC9C3' } else { '#173F3E' }) }
        $q = $(if ($v.Res) { $v.Res } else { '?' })
        [void]$rows.Add([pscustomobject]@{
            Key = $v.Key; Title = $v.Title; Sub = ($bits -join '   ·   '); Poster = $(if ($v.Poster) { $v.Poster } else { $null })
            Quality = $q; QBrush = $(if ($QualityBrush[$q]) { $QualityBrush[$q] } else { '#7B7266' })
            RadarrText = $rt; RadarrBrush = $rb
            SearchTag = "search|$($v.Key)"; ChooseTag = "choose|$($v.Key)"; SearchVis = $(if ($rm -and $rm['HasFile']) { 'Visible' } else { 'Collapsed' })
            AddTag = "add|$($v.Key)"; AddVis = $(if ($Script:RadarrMovies -and -not $rm -and $v.TmdbId -gt 0) { 'Visible' } else { 'Collapsed' })
            FolderTag = "folder|$($v.Key)"; DetailTag = "detail|$($v.Key)" })
    }
    $UI.lbUpgrades.ItemsSource = $rows.ToArray()
    $n = $rows.Count
    switch ($mode) {
        '1080' { $s = "$n film$(if ($n -ne 1) { 's' }) below 1080p (SD and 720p)" }
        '4k'   { $s = "$n film$(if ($n -ne 1) { 's' }) below 4K" }
        'dupes' { $s = "$n cop$(if ($n -ne 1) { 'ies' } else { 'y' }) of films you have more than once — best quality listed first. Nothing is deleted; open the folders and decide." }
    }
    if ($mode -ne 'dupes' -and $Script:RadarrMovies) { $s += "  ·  $inRadarr in Radarr, $wants of them below what their Radarr profile wants" }
    $UI.txtUpSummary.Text = $s
    $UI.txtUpEmpty.Text = $(switch ($mode) { 'dupes' { 'No duplicates — every film is on your shelves once.' } '4k' { 'Everything is already 4K.' } default { 'Nothing below 1080p. Nice.' } })
    $UI.txtUpEmpty.Visibility = $(if ($n) { 'Collapsed' } else { 'Visible' })
}

function Invoke-UpgradeButton([string]$tag) {
    $bits = $tag.Split([char]'|', 2); $key = $bits[1]
    $v = $Script:ViewByKey[$key]; if (-not $v) { return }
    switch ($bits[0]) {
        'folder' { Open-FilmFolder $key }
        'detail' { Show-Detail $key }
        'add'    { Show-RadarrAdd ([int]$v.TmdbId) $v.Title ([int]$v.Year); Start-RadarrMoviesFetch -Quiet }
        'choose' {
            $rm = $Script:RadarrMovies[[string]$v.TmdbId]; if (-not $rm) { return }
            $label = $v.Title + $(if ($v.Year) { " ($($v.Year))" } else { '' })
            $cur = "Your copy: $(if ($v.Res) { $v.Res } else { 'quality unknown' })$(if ($v.Size -gt 0) { '  ·  ' + (Format-Size $v.Size) })$(if ($rm['FileQuality']) { "  (Radarr sees $($rm['FileQuality']))" })"
            Show-ReleasePicker ([int]$rm['Id']) $label $cur ([int]$v.TmdbId)
        }
        'search' {
            $rm = $Script:RadarrMovies[[string]$v.TmdbId]; if (-not $rm) { return }
            $prof = $(if ($rm['Profile']) { "‘$($rm['Profile'])’" } else { 'its quality profile' })
            $label = $v.Title + $(if ($v.Year) { " ($($v.Year))" } else { '' })
            $msg = "Ask Radarr to search for a better copy of ${label}?`n`n" +
                   "Your copy: $(if ($v.Res) { $v.Res } else { 'quality unknown' })$(if ($rm['FileQuality']) { " (Radarr sees $($rm['FileQuality']))" })`n`n" +
                   "Radarr will look on your indexers now. If it finds a release that $prof prefers, it will download it and replace this copy. "
            if ($rm['CutoffNotMet']) { $msg += "$prof says this copy can be improved, so an upgrade is likely if one is out there." }
            else { $msg += "Heads up: $prof is already happy with this copy, so Radarr probably won't grab anything unless you raise the profile in Radarr first." }
            $msg += "`n`nNo other film is touched."
            if (-not (Ask $msg)) { return }
            try {
                $cmd = @(Invoke-Radarr 'POST' '/command' @{ name = 'MoviesSearch'; movieIds = @([int]$rm['Id']) }) | Select-Object -First 1
                Write-Log "Upgrades: asked Radarr to search for $label (Radarr id $($rm['Id']), command $($cmd.id))."
                Show-Toast "Radarr is searching for $label" "I'll let you know here what it finds — usually within a minute." 'wait' 8
                $Script:RadarrActivity[[string]$v.TmdbId] = 'Searching now…'
                Refresh-Upgrades
                Start-RadarrWatch ([int]$rm['Id']) ([int]$cmd.id) $label ([int]$v.TmdbId)
            } catch { Tell ("Radarr didn't accept the search.`n`n" + $_.Exception.Message) 'Warning' }
        }
    }
}

