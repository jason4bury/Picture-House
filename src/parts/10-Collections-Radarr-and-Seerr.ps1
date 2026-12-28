# Picture House, part 10 of 20: Collections, Radarr and Seerr.
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.

# =====================================================================================
#  Collections
# =====================================================================================
function Get-CollectionRows {
    $bc = '#2A7F7A'
    $groups = @{}
    foreach ($v in (Get-VisibleViews)) {
        if ($v.CollectionId -le 0) { continue }
        $id = [string]$v.CollectionId
        if (-not $groups.ContainsKey($id)) { $groups[$id] = @{ Id = $v.CollectionId; Name = $v.CollectionName; Films = (New-Object Collections.ArrayList) } }
        [void]$groups[$id].Films.Add($v)
    }
    $today = Get-Date
    $rows = foreach ($g in $groups.Values) {
        $c = $Script:Colls[[string]$g.Id]
        $owned = $g.Films.Count; $total = 0; $state = 'unknown'
        $name = [string]$g.Name; if ($c -and $c['Name']) { $name = [string]$c['Name'] }
        if ($c) {
            $ownedIds = @($g.Films | ForEach-Object { $_.TmdbId })
            $released = @($c['Parts'] | Where-Object { $d = PH-Date $_['Release']; $d -gt [datetime]::MinValue -and $d -le $today })
            $total = $released.Count
            $have = @($released | Where-Object { $ownedIds -contains [int]$_['Id'] }).Count
            if ($have -ge $total) { $state = 'complete' } else { $state = 'incomplete' }
            $owned = $have
        }
        $w = 0; if ($total -gt 0) { $w = [math]::Round(150 * [math]::Min(1.0, $owned / $total)) } else { $w = 0 }
        $txt = $(if ($total -gt 0) { "$owned of $total" } else { "$($g.Films.Count) owned · not checked" })
        [pscustomobject]@{ Id = [int]$g.Id; Name = $name; Owned = $owned; Total = $total; State = $state; W = $w; OwnedText = $txt
                           Brush = $(if ($state -eq 'complete') { '#2A7F7A' } else { '#C8432B' }); Missing = [math]::Max(0, $total - $owned) }
    }
    # the award "collections" (Oscar Best Picture, BAFTA Best Film) go at the top
    $ownedIds = New-Object 'Collections.Generic.HashSet[int]'; foreach ($v in (Get-VisibleViews)) { if ($v.TmdbId -gt 0) { [void]$ownedIds.Add([int]$v.TmdbId) } }
    $award = foreach ($d in $AwardLists) {
        $c = Get-AwardCollection $d.Id; if (-not $c) { continue }
        $released = @($c.Parts | Where-Object { $r = PH-Date $_['Release']; $r -gt [datetime]::MinValue -and $r -le $today })
        $total = $released.Count; $have = @($released | Where-Object { $ownedIds.Contains([int]$_['Id']) }).Count
        $state = $(if ($have -ge $total) { 'complete' } else { 'incomplete' })
        $w = 0; if ($total -gt 0) { $w = [math]::Round(150 * [math]::Min(1.0, $have / $total)) }
        [pscustomobject]@{ Id = $d.Id; Name = $d.Name; Owned = $have; Total = $total; State = $state; W = $w; OwnedText = "$have of $total"
                           Brush = '#C9A227'; Missing = [math]::Max(0, $total - $have) }
    }
    return @(@($award) + @($rows | Sort-Object Name))
}

function Refresh-Collections {
    $Script:Dirty.Collections = $false
    $all = Get-CollectionRows
    $f = [string]$UI.cbCollFilter.SelectedItem
    $rows = switch ($f) {
        'Incomplete'        { @($all | Where-Object { $_.State -eq 'incomplete' } | Sort-Object Missing -Descending) }
        'Complete'          { @($all | Where-Object { $_.State -eq 'complete' }) }
        'Not checked yet'   { @($all | Where-Object { $_.State -eq 'unknown' }) }
        default             { $all }
    }
    $sel = $UI.lbColls.SelectedItem
    $UI.lbColls.ItemsSource = @($rows)
    if ($sel) { $hit = @($UI.lbColls.Items | Where-Object { $_.Id -eq $sel.Id }); if ($hit.Count) { $UI.lbColls.SelectedItem = $hit[0] } }
    $missing = 0; $inc = 0; $comp = 0; $unk = 0
    foreach ($r in $all) { $missing += $r.Missing; if ($r.State -eq 'incomplete') { $inc++ } elseif ($r.State -eq 'complete') { $comp++ } else { $unk++ } }
    $s = "$($all.Count) collections on your shelves"
    if ($comp + $inc -gt 0) { $s += " · $comp complete · $inc with gaps ($missing released films missing)" }
    if ($unk) { $s += " · $unk being checked…" }
    $UI.txtCollSummary.Text = $s
    if (-not $UI.lbColls.SelectedItem) { Show-Collection $null }
}

function Show-Collection($row) {
    if (-not $row) {
        $UI.txtCollName.Text = 'Pick a collection'; $UI.txtCollInfo.Text = 'Franchises and series your films belong to, with the gaps highlighted.'
        $UI.txtCollOverview.Text = ''; $UI.icParts.ItemsSource = $null; return
    }
    if ($row.Id -lt 0) {
        $c = Get-AwardCollection $row.Id
        $ids = New-Object 'Collections.Generic.HashSet[int]'; if ($c) { foreach ($p in $c.Parts) { [void]$ids.Add([int]$p['Id']) } }
        $owned = @($Script:AllViews | Where-Object { $_.TmdbId -gt 0 -and $ids.Contains([int]$_.TmdbId) })
    } else {
        $c = $Script:Colls[[string]$row.Id]
        $owned = @($Script:AllViews | Where-Object { $_.CollectionId -eq $row.Id })
    }
    $UI.txtCollName.Text = $row.Name
    $today = Get-Date
    $items = New-Object Collections.ArrayList
    if ($c) {
        $UI.txtCollOverview.Text = [string]$c['Overview']
        foreach ($p in @($c['Parts'])) {
            $partId = [int]$p['Id']
            $mine = @($owned | Where-Object { $_.TmdbId -eq $partId } | Select-Object -First 1)
            $rel = PH-Date $p['Release']
            $sub = $(if ($p['Year']) { [string]$p['Year'] } else { 'Date unknown' })
            if ($p['AwardYear']) { $sub = "won $($p['AwardYear'])" }
            if ($mine.Count) {
                $f = $mine[0]
                [void]$items.Add([pscustomobject]@{ IsFilm = $true; Key = $f.Key; Title = $f.Title; Sub = "$sub  ·  $($f.Shelf)"; Poster = $(if ($f.Poster) { $f.Poster } else { $p['Poster'] }); Opac = 1.0
                    Status = 'ON YOUR SHELF'; StatusBrush = '#2A7F7A'; MissingVis = 'Collapsed'; RadarrTag = ''; SeerrTag = ''; TmdbTag = "tmdb|$partId" })
            } else {
                $coming = ($rel -eq [datetime]::MinValue -or $rel -gt $today)
                [void]$items.Add([pscustomobject]@{ IsFilm = $false; Key = ''; Title = [string]$p['Title']; Sub = $(if ($coming) { "$sub  ·  not out yet" } else { $sub }); Poster = $p['Poster']; Opac = 0.42
                    Status = $(if ($coming) { 'COMING' } else { 'MISSING' }); StatusBrush = $(if ($coming) { '#7B7266' } else { '#C8432B' })
                    MissingVis = $(if ($coming) { 'Collapsed' } else { 'Visible' }); RadarrTag = "radarr|$partId|$([string]$p['Title'])|$([int]$p['Year'])"; SeerrTag = "seerr|$partId|$([string]$p['Title'])"; TmdbTag = "tmdb|$partId" })
            }
        }
        $UI.txtCollInfo.Text = "You have $($row.Owned) of $($row.Total) released films"
    } else {
        $UI.txtCollOverview.Text = 'Press “Check TMDb” to see the full collection and what you are missing.'
        foreach ($f in $owned) {
            [void]$items.Add([pscustomobject]@{ IsFilm = $true; Key = $f.Key; Title = $f.Title; Sub = "$($f.YearText)  ·  $($f.Shelf)"; Poster = $f.Poster; Opac = 1.0
                Status = 'ON YOUR SHELF'; StatusBrush = '#2A7F7A'; MissingVis = 'Collapsed'; RadarrTag = ''; SeerrTag = ''; TmdbTag = "tmdb|$($f.TmdbId)" })
        }
        $UI.txtCollInfo.Text = "$($owned.Count) on your shelves"
    }
    $UI.icParts.ItemsSource = $items.ToArray()
}

function Invoke-PartButton([string]$tag) {
    $bits = $tag -split '\|'
    switch ($bits[0]) {
        'tmdb'   { Open-Url "https://www.themoviedb.org/movie/$($bits[1])" }
        'seerr'  { Request-InSeerr ([int]$bits[1]) $(if ($bits.Count -gt 2) { $bits[2] } else { '' }) }
        'radarr' { Show-RadarrAdd ([int]$bits[1]) $bits[2] ([int]$bits[3]) }
    }
}

# =====================================================================================
#  Radarr
# =====================================================================================
function Normalize-ServiceUrl([string]$u) {
    # Tidy whatever was pasted: add https://, drop UI paths (/settings, /movie/…, /#…) and any /api/… suffix
    $u = ([string]$u).Trim().Trim('"')
    if (-not $u) { return '' }
    $u = $u.TrimEnd('/')
    if ($u -notmatch '^(?i)https?://') {
        # bare IP addresses and host:port are almost always plain http on a home network
        if ($u -match '^[\d\.]+(:\d+)?(/|$)' -or $u -match '^[^/]+:\d+') { $u = 'http://' + $u } else { $u = 'https://' + $u }
    }
    $u = [regex]::Replace($u, '^(?i)(https?://)([^/]+)', { param($m) $m.Groups[1].Value + ($m.Groups[2].Value -replace '\.{2,}', '.') })
    $u = $u -replace '#.*$', '' -replace '\?.*$', ''
    $u = [regex]::Replace($u, '(?i)/(api(/v\d+)?|settings|movie|movies|add|calendar|activity|wanted|system|discover|login)(/.*)?$', '')
    if ($u -match '^(?i)http://([^/:]+):443(/.*)?$') { $u = 'https://' + $Matches[1] + $Matches[2] }
    return $u.TrimEnd('/')
}

function Get-HttpErrorDetail($err) {
    $code = 0; $body = ''
    try { $code = [int]$err.Exception.Response.StatusCode } catch { Write-Verbose ('probing: no HTTP status' + ': ' + $_.Exception.Message) }
    try { if ($err.ErrorDetails -and $err.ErrorDetails.Message) { $body = [string]$err.ErrorDetails.Message } } catch { Write-Verbose ('probing: no error details' + ': ' + $_.Exception.Message) }
    if (-not $body) { try { $sr = New-Object IO.StreamReader ($err.Exception.Response.GetResponseStream()); $body = $sr.ReadToEnd(); $sr.Dispose() } catch { Write-Verbose ('probing: no response body' + ': ' + $_.Exception.Message) } }
    $body = [regex]::Replace($body, '<[^>]+>', ' ')
    $body = [regex]::Replace($body, '\s+', ' ').Trim()
    if ($body.Length -gt 300) { $body = $body.Substring(0, 300) + '…' }
    return @{ Code = $code; Body = $body; Message = $err.Exception.Message }
}

# Windows PowerShell 5.1 returns a JSON list as ONE object; send each item down the pipeline separately
function Expand-JsonList($r) {
    if ($null -eq $r) { return }
    if ($r -is [Array]) { foreach ($x in $r) { $x } } else { $r }
}

function Invoke-Radarr([string]$method, [string]$path, $body) {
    $baseUrl = Normalize-ServiceUrl $Settings.RadarrUrl
    $key = ([string]$Settings.RadarrKey).Trim()
    $url = $baseUrl + '/api/v3' + $path
    $args2 = @{ Method = $method; Uri = $url; Headers = @{ 'X-Api-Key' = $key; Accept = 'application/json' }; TimeoutSec = 60; UseBasicParsing = $true }
    if ($null -ne $body) { $args2.Body = [Text.Encoding]::UTF8.GetBytes((PH-ConvertToJson $body)); $args2.ContentType = 'application/json' }
    try { $r = Invoke-RestMethod @args2; return (Expand-JsonList $r) }
    catch {
        $d = Get-HttpErrorDetail $_
        # some reverse proxies mangle custom headers — try the key as a query parameter once
        if ($d.Code -eq 400 -or $d.Code -eq 401) {
            $sep = $(if ($url.Contains('?')) { '&' } else { '?' })
            $args2.Uri = $url + $sep + 'apikey=' + [uri]::EscapeDataString($key)
            $args2.Headers = @{ Accept = 'application/json' }
            try { $r = Invoke-RestMethod @args2; return (Expand-JsonList $r) } catch { $d = Get-HttpErrorDetail $_ }
        }
        $hint = switch ($d.Code) {
            400 { "The server didn't like the request — usually the address. It should look like https://radarr.example.org with no port and nothing after it. If Radarr has a URL Base set (Settings → General), add it, e.g. https://example.org/radarr." }
            401 { 'Radarr rejected the API key. Copy it again from Radarr → Settings → General → API Key.' }
            403 { 'Access was refused — the reverse proxy may be asking for a login or blocking this PC.' }
            404 { 'Nothing found at that address. If Radarr has a URL Base set (Settings → General), include it in the address.' }
            { $_ -ge 500 } { 'The reverse proxy answered but Radarr itself did not — is the Radarr container running?' }
            default { 'No answer at all — check the address, and that this PC can reach it (try it in a browser).' }
        }
        if ($baseUrl -match ':(8112|8080|8090|9091|8989|9696|5055|8096|32400)(/|$)') {
            $other = @{ '8112' = 'Deluge'; '8080' = 'SABnzbd or qBittorrent'; '8090' = 'a download client'; '9091' = 'Transmission'; '8989' = 'Sonarr'; '9696' = 'Prowlarr'; '5055' = 'Seerr'; '8096' = 'Jellyfin'; '32400' = 'Plex' }[$Matches[1]]
            $hint = "(Port $($Matches[1]) is often used by $other — if Radarr really runs on that port, ignore this.)`n`n" + $hint
        }
        $hint += "`n`nQuick test: open $baseUrl/api/v3/system/status?apikey=YOUR-KEY in a browser. If it shows text containing ""appName"": ""Radarr"", the address and key are right."
        $msg = "Address tried: $baseUrl/api/v3$path`n"
        if ($d.Code) { $msg += "Reply: HTTP $($d.Code)" } else { $msg += "Error: $($d.Message)" }
        if ($d.Body) { $msg += "`nRadarr/proxy said: $($d.Body)" }
        throw ($msg + "`n`n" + $hint)
    }
}

function Test-Radarr {
    if (-not $Settings.RadarrUrl -or -not $Settings.RadarrKey) { Tell 'Enter the Radarr URL and API key first.'; return }
    $Window.Cursor = [Windows.Input.Cursors]::Wait
    try {
        $st = Invoke-Radarr 'GET' '/system/status' $null
        $app = [string]$st.appName
        if ($app -and $app -ne 'Radarr') { Tell "Something answered at that address, but it says it is $app, not Radarr." 'Warning'; return }
        $msg = "Radarr is answering at $(Normalize-ServiceUrl $Settings.RadarrUrl) and the API key is accepted."
        if ($st.version) { $msg += "`nVersion $($st.version)" + $(if ($st.branch) { " ($($st.branch) branch)" } else { '' }) }
        try {
            $roots = @(Invoke-Radarr 'GET' '/rootfolder' $null)
            if ($roots.Count) {
                $msg += "`n`nRoot folders:"
                foreach ($r in $roots) {
                    $free = ''; if ($r.freeSpace) { $free = '  —  ' + (Format-Size ([double]$r.freeSpace)) + ' free' }
                    $msg += "`n•  $($r.path)$free" + $(if ($r.accessible -eq $false) { '  (not accessible!)' } else { '' })
                }
            }
        } catch { Write-Log "Couldn't read Radarr's root folders: $($_.Exception.Message)" }
        try {
            $h = @(Invoke-Radarr 'GET' '/health' $null | Where-Object { $_.type -eq 'error' -or $_.type -eq 'warning' })
            if ($h.Count) { $msg += "`n`nRadarr is reporting:"; foreach ($x in ($h | Select-Object -First 5)) { $msg += "`n•  [$($x.type)] $($x.message)" } }
        } catch { Write-Log "Couldn't read Radarr's health: $($_.Exception.Message)" }
        Tell $msg
        Status "Radarr connection OK$(if ($st.version) { ' — version ' + $st.version })."
    } catch { Tell ("Couldn't connect to Radarr.`n`n" + $_.Exception.Message) 'Warning' }
    finally { $Window.Cursor = $null }
}

function Load-RadarrOptions([switch]$Quiet) {
    if (-not $Settings.RadarrUrl -or -not $Settings.RadarrKey) { if (-not $Quiet) { Tell 'Enter the Radarr URL and API key first.' }; return $false }
    $Window.Cursor = [Windows.Input.Cursors]::Wait
    try {
        $st = Invoke-Radarr 'GET' '/system/status' $null
        $ver = [string]$st.version
        $profiles = @(Invoke-Radarr 'GET' '/qualityprofile' $null | ForEach-Object { [pscustomobject]@{ Id = [int]$_.id; Name = [string]$_.name } })
        $UI.cbRadarrProfile.ItemsSource = $profiles
        $p = @($profiles | Where-Object { $_.Id -eq [int]$Settings.RadarrProfileId }); if ($p.Count) { $UI.cbRadarrProfile.SelectedItem = $p[0] } elseif ($profiles.Count) { $UI.cbRadarrProfile.SelectedIndex = 0 }
        $Script:RadarrProfiles = $profiles
        $Settings.RadarrProfileList = @($profiles | ForEach-Object { @{ Id = $_.Id; Name = $_.Name } }); Save-Settings
        if (-not $Quiet) { Status "Connected to Radarr $ver — $($profiles.Count) quality profiles." }
        return $true
    } catch {
        if (-not $Quiet) { Tell ("Couldn't connect to Radarr.`n`n" + $_.Exception.Message) 'Warning' }
        return $false
    } finally { $Window.Cursor = $null }
}

function Show-RadarrAdd([int]$tmdbId, [string]$title, [int]$year) {
    if (-not $Settings.RadarrUrl -or -not $Settings.RadarrKey) { Tell 'Add your Radarr address and API key in Settings first.'; Select-Tab 'Settings'; return }
    if (-not $Script:RadarrProfiles) { if (-not (Load-RadarrOptions)) { return } }
    # Radarr's folders, fetched fresh each time (in the background) so new genre folders show up straight away
    Invoke-Async "Getting Radarr's folders…" { param($v) @(Invoke-Radarr 'GET' '/rootfolder' $null) } @{ TmdbId = $tmdbId; Title = $title; Year = $year } {
        param($r, $v)
        $roots = @(@($r) | Where-Object { $_ } | ForEach-Object {
            $path = [string]$_.path
            $leaf = @($path -split '[\\/]' | Where-Object { $_ })[-1]
            $free = ''; if ($_.freeSpace) { $free = '  ·  ' + (Format-Size ([double]$_.freeSpace)) + ' free' }
            [pscustomobject]@{ Name = $path; Label = "$leaf      $path$free" }
        } | Sort-Object Label)
        Show-RadarrAddDialog $v.TmdbId $v.Title $v.Year $roots
    } { param($err) Tell ("Couldn't get Radarr's folders.`n`n" + $err) 'Warning' }
}
function Show-RadarrAddDialog([int]$tmdbId, [string]$title, [int]$year, $roots) {
    $roots = @($roots)
    if ($roots.Count -eq 0) { Tell "Radarr hasn't got any root folders set up yet (Radarr → Settings → Media Management)." 'Warning'; return }
    $dxText = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Add to Radarr" Width="520" SizeToContent="Height" WindowStartupLocation="CenterOwner" Background="#F3EEE4" FontFamily="Segoe UI" FontSize="13" ResizeMode="NoResize">
  <Window.Resources><!--COMBOSTYLES--></Window.Resources>
  <DockPanel>
  <!--HEADER-->
  <StackPanel Margin="22,16,22,22">
    <TextBlock x:Name="rTitle" FontWeight="SemiBold" FontSize="15" Margin="0,0,0,14" TextWrapping="Wrap"/>
    <TextBlock Text="Which folder should it go in?" Foreground="#7B7266"/>
    <ComboBox x:Name="rRoot" DisplayMemberPath="Label" Margin="0,4,0,2"/>
    <TextBlock x:Name="rHint" Text="Choose the genre folder (shelf) for this film." Foreground="#C8432B" FontSize="12" Margin="0,0,0,10"/>
    <TextBlock Text="Quality profile" Foreground="#7B7266"/>
    <ComboBox x:Name="rProfile" DisplayMemberPath="Name" Margin="0,4,0,10"/>
    <TextBlock Text="Then" Foreground="#7B7266"/>
    <RadioButton x:Name="rChoose" GroupName="how" Content="Let me choose which copy to download (size, quality, seeders)" IsChecked="True" Margin="0,4,0,0"/>
    <RadioButton x:Name="rSearch" GroupName="how" Content="Let Radarr pick and download the best copy it finds" Margin="0,4,0,0"/>
    <RadioButton x:Name="rWait" GroupName="how" Content="Don't search yet — just keep an eye out for it" Margin="0,4,0,0"/>
    <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,18,0,0">
      <Button Content="Cancel" Style="{StaticResource PHDlgGhost}" Margin="0,0,8,0" IsCancel="True"/>
      <Button x:Name="rOk" Content="Add to Radarr" Style="{StaticResource PHDlgPrimary}" IsDefault="True" IsEnabled="False"/>
    </StackPanel>
  </StackPanel>
  </DockPanel>
</Window>
'@
    [xml]$dx = $dxText.Replace('<!--COMBOSTYLES-->', $ComboStyles + $DialogStyles).Replace('<!--HEADER-->', (New-DialogHeader 'Send to Radarr'))
    $dx = [xml](Convert-PHColour $dx.OuterXml)
    $dw = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $dx))
    $dw.Add_SourceInitialized({ Set-PHTitleBar $this })
    $dw.Owner = $Window
    $dw.FindName('rTitle').Text = $title + $(if ($year) { " ($year)" } else { '' })
    $rr = $dw.FindName('rRoot'); $rp = $dw.FindName('rProfile')
    $rr.ItemsSource = $roots; $rp.ItemsSource = $Script:RadarrProfiles
    $rr.SelectedIndex = -1          # no default — you choose the folder every time
    $x = @($Script:RadarrProfiles | Where-Object { $_.Id -eq [int]$Settings.RadarrProfileId }); if ($x.Count) { $rp.SelectedItem = $x[0] } else { $rp.SelectedIndex = 0 }
    $Script:Dlg = @{ Win = $dw; Ok = $dw.FindName('rOk'); Hint = $dw.FindName('rHint'); Root = $rr }
    $rr.Add_SelectionChanged({ $d = $Script:Dlg; $has = ($null -ne $d.Root.SelectedItem); $d.Ok.IsEnabled = $has; $d.Hint.Visibility = $(if ($has) { 'Collapsed' } else { 'Visible' }) })
    $dw.FindName('rOk').Add_Click({ if ($Script:Dlg.Root.SelectedItem) { $Script:Dlg.Win.DialogResult = $true } })
    $ok = $dw.ShowDialog()
    $root = $rr.SelectedItem; $prof = $rp.SelectedItem; $doSearch = [bool]$dw.FindName('rSearch').IsChecked; $doChoose = [bool]$dw.FindName('rChoose').IsChecked
    $Script:Dlg = $null
    if (-not $ok -or -not $root -or -not $prof) { return }
    Show-Toast "Adding $title to Radarr…" '' 'wait' 4
    $vars = @{ TmdbId = $tmdbId; Title = $title; Year = $year; Root = [string]$root.Name; ProfId = [int]$prof.Id; ProfName = [string]$prof.Name; Search = $doSearch; Choose = $doChoose }
    Invoke-Async "Adding $title to Radarr…" {
        param($v)
        $existing = @(Invoke-Radarr 'GET' "/movie?tmdbId=$($v.TmdbId)" $null)
        if ($existing.Count -and $existing[0].id) { return @{ State = 'exists' } }
        $look = Invoke-Radarr 'GET' "/movie/lookup/tmdb?tmdbId=$($v.TmdbId)" $null
        if (-not $look) { return @{ State = 'notfound' } }
        $body = @{ title = [string]$look.title; tmdbId = $v.TmdbId; year = [int]$look.year; titleSlug = [string]$look.titleSlug
                   qualityProfileId = $v.ProfId; rootFolderPath = $v.Root; monitored = $true; minimumAvailability = 'released'
                   images = @($look.images | ForEach-Object { @{ coverType = [string]$_.coverType; url = [string]$_.url; remoteUrl = [string]$_.remoteUrl } })
                   addOptions = @{ searchForMovie = $v.Search; monitor = 'movieOnly' } }
        $added = @(Invoke-Radarr 'POST' '/movie' $body) | Select-Object -First 1
        return @{ State = 'added'; Id = [int]$added.id }
    } $vars { param($r, $v) On-RadarrAdded $r $v } { param($err) Tell ("Radarr said no:`n" + $err) 'Warning' }
}
function On-RadarrAdded($r, $v) {
    $title = $v.Title; $tmdbId = $v.TmdbId; $year = $v.Year; $doSearch = $v.Search; $doChoose = $v.Choose
    $root = @{ Name = $v.Root }; $prof = @{ Name = $v.ProfName }
    if ($r.State -eq 'exists') { Show-Toast "Radarr already has $title" 'Nothing was changed.' 'wait'; return }
    if ($r.State -eq 'notfound') { Tell "Radarr couldn't find TMDb film $tmdbId." 'Warning'; return }
    $added = @{ id = $r.Id }
    try {
        Write-Log "Radarr: added $title (TMDb $tmdbId) to $($root.Name)$(if ($doSearch) { ' with a search' })."
        if ($doChoose -and $added -and $added.id) {
            Show-Toast "Added $title to Radarr" "Folder: $($root.Name)  ·  profile: $($prof.Name)`nNow pick which copy to download." 'ok' 8
            Show-ReleasePicker ([int]$added.id) ($title + $(if ($year) { " ($year)" } else { '' })) "Not on your shelves yet" $tmdbId
        } elseif ($doSearch) {
            Show-Toast "Added $title to Radarr" "Folder: $($root.Name)  ·  profile: $($prof.Name)`nRadarr is searching for it now — I'll tell you what it finds." 'ok' 10
            if ($added -and $added.id) { Start-RadarrWatch ([int]$added.id) 0 $title $tmdbId }
        } else {
            Show-Toast "Added $title to Radarr" "Folder: $($root.Name)  ·  profile: $($prof.Name)`nIt's monitored, so Radarr will fetch it when a release turns up." 'ok' 10
        }
        Start-RadarrMoviesFetch -Quiet
    } catch { Tell ("Something went wrong after adding:`n" + $_.Exception.Message) 'Warning' }
}

# =====================================================================================
#  Seerr
# =====================================================================================
function Invoke-Seerr([string]$method, [string]$path, $body, [switch]$NoKey) {
    $baseUrl = Normalize-ServiceUrl $Settings.SeerrUrl
    $url = $baseUrl + '/api/v1' + $path
    $h = @{ Accept = 'application/json' }
    if (-not $NoKey -and $Settings.SeerrKey) { $h['X-Api-Key'] = ([string]$Settings.SeerrKey).Trim() }
    $a = @{ Method = $method; Uri = $url; Headers = $h; TimeoutSec = 30; UseBasicParsing = $true }
    if ($null -ne $body) { $a.Body = [Text.Encoding]::UTF8.GetBytes((PH-ConvertToJson $body)); $a.ContentType = 'application/json' }
    try { $r = Invoke-RestMethod @a; return (Expand-JsonList $r) }
    catch {
        $d = Get-HttpErrorDetail $_
        $hint = switch ($d.Code) {
            400 { "Seerr didn't like the request. If the reply mentions an invalid hostname, add this address to the allowed hosts, or use the proxy address." }
            401 { 'The Seerr API key was rejected. Copy it again from Seerr → Settings → General → API Key.' }
            403 { 'Seerr refused — usually the API key is wrong (copy it again from Seerr → Settings → General), or that Seerr user is not allowed to request films.' }
            404 { 'Nothing found at that address — check the Seerr URL (and any URL base).' }
            409 { 'Seerr says this film has already been requested.' }
            { $_ -ge 500 } { 'The proxy answered but Seerr did not — is the Seerr container running?' }
            default { 'No answer — check the address, and that this PC can reach it (try it in a browser).' }
        }
        $msg = "Address tried: $baseUrl/api/v1$path`n"
        if ($d.Code) { $msg += "Reply: HTTP $($d.Code)" } else { $msg += "Error: $($d.Message)" }
        if ($d.Body) { $msg += "`nSeerr said: $($d.Body)" }
        $ex = New-Object Exception ($msg + "`n`n" + $hint)
        $ex.Data['Code'] = $d.Code
        throw $ex
    }
}

function Test-Seerr {
    if (-not $Settings.SeerrUrl) { Tell 'Enter the Seerr URL first.'; return }
    $Window.Cursor = [Windows.Input.Cursors]::Wait
    try {
        $st = Invoke-Seerr 'GET' '/status' $null -NoKey
        $msg = "Seerr is answering at $(Normalize-ServiceUrl $Settings.SeerrUrl)"
        if ($st.version) { $msg += " (version $($st.version))" }
        $msg += '.'
        if ($Settings.SeerrKey) {
            try {
                $me = Invoke-Seerr 'GET' '/auth/me' $null
                $who = [string]$me.displayName; if (-not $who) { $who = [string]$me.username }; if (-not $who) { $who = [string]$me.email }
                $msg += "`n`nAPI key accepted" + $(if ($who) { " — requests will be made as $who" } else { '' }) + ".`nThe Seerr button on missing collection films will now request them straight away."
            } catch { $msg += "`n`nBut the API key didn't work:`n" + $_.Exception.Message; Tell $msg 'Warning'; return }
        } else {
            $msg += "`n`nNo API key entered, so the Seerr button will open the film's page in your browser. Add the key (Seerr → Settings → General) to request films directly from Picture House."
        }
        Tell $msg
        Status 'Seerr connection OK.'
    } catch { Tell ("Couldn't connect to Seerr.`n`n" + $_.Exception.Message) 'Warning' }
    finally { $Window.Cursor = $null }
}

function Request-InSeerr([int]$tmdbId, [string]$title) {
    if (-not $Settings.SeerrUrl) { Tell 'Add your Seerr address in Settings first.'; Select-Tab 'Settings'; return }
    $page = (Normalize-ServiceUrl $Settings.SeerrUrl) + "/movie/$tmdbId"
    if (-not $Settings.SeerrKey) { Open-Url $page; return }
    $label = $(if ($title) { "‘$title’" } else { "TMDb film $tmdbId" })
    if (-not (Ask "Request $label in Seerr?")) { return }
    Invoke-Async "Requesting $label in Seerr…" { param($v) [void](Invoke-Seerr 'POST' '/request' @{ mediaType = 'movie'; mediaId = $v.TmdbId }); $true } @{ TmdbId = $tmdbId; Label = $label } {
        param($r, $v) Show-Toast "Requested $($v.Label) in Seerr" 'Seerr will pass it to Radarr (straight away, or once it''s approved).' 'ok'
    } {
        param($err, $v, $code)
        if ($code -eq 409 -or $err -match 'HTTP 409') { Show-Toast "$($v.Label) is already requested in Seerr" 'Nothing was changed.' 'wait' }
        else { Tell ("Seerr couldn't take the request.`n`n" + $err) 'Warning' }
    }
}

