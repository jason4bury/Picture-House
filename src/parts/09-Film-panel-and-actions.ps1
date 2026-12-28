# Picture House, part 9 of 20: the film panel, film actions and Fix match.
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.

# =====================================================================================
#  The film panel
# =====================================================================================
function Set-DetailOpen([bool]$open) {
    if ($open) { $UI.colDetail.Width = New-Object Windows.GridLength 420 } else { $UI.colDetail.Width = New-Object Windows.GridLength 0 }
    $Settings.DetailOpen = $open
}

function New-Chip([string]$text, [string]$tag, [string]$bg = '#EFE6D6', [string]$fg = '#1F1B16') {
    $bc = New-Object Windows.Media.BrushConverter
    $b = New-Object Windows.Controls.Border
    $b.Background = $bc.ConvertFromString($bg); $b.CornerRadius = New-Object Windows.CornerRadius 11
    $b.Padding = New-Object Windows.Thickness 10, 3, 10, 3; $b.Margin = New-Object Windows.Thickness 0, 0, 6, 6
    $b.Cursor = [Windows.Input.Cursors]::Hand; $b.Tag = $tag
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = $text; $t.FontSize = 12; $t.Foreground = $bc.ConvertFromString($fg)
    $b.Child = $t
    return $b
}

function Show-Detail([string]$key) {
    $v = $Script:ViewByKey[$key]; $rec = $Script:Lib[$key]
    if (-not $v -or -not $rec) { $UI.svDetail.Visibility = 'Collapsed'; $Script:CurKey = $null; Set-DetailOpen $false; return }
    $Script:CurKey = $key
    $Script:Loading = $true
    try {
        if ($UI.colDetail.Width.Value -lt 10) { Set-DetailOpen $true }
        $UI.pnlNoSel.Visibility = 'Collapsed'; $UI.svDetail.Visibility = 'Visible'
        $m = $Script:Meta[$key]; $u = $Script:User[$key]
        $bc = New-Object Windows.Media.BrushConverter
        # images
        $back = $null
        if ($m -and $m['Backdrop']) { $back = Load-Bitmap ([string]$m['Backdrop']) 900 }
        if (-not $back -and $rec['LocalFanart']) { $back = Load-Bitmap ([string]$rec['LocalFanart']) 900 }
        $UI.imgBackdrop.Source = $back
        $UI.bdBackFallback.Background = $bc.ConvertFromString($v.ShelfBrush)
        $UI.ibDetailPoster.ImageSource = Load-Bitmap $v.Poster 260
        $UI.bdDetailPoster.Background = $bc.ConvertFromString($v.ShelfBrush)
        $UI.bdDetailShelf.Background = $bc.ConvertFromString($v.ShelfBrush)
        $UI.txtDetailShelf.Text = $v.Shelf
        $yearBits = @(); if ($v.Year) { $yearBits += [string]$v.Year }; if ($v.Cert) { $yearBits += $v.Cert }; if ($v.RuntimeText) { $yearBits += $v.RuntimeText }
        $UI.txtDetailYear.Text = ($yearBits -join '   ·   ')
        $UI.txtDetailTitle.Text = $v.Title
        $UI.txtDetailTagline.Text = $v.Tagline
        $UI.txtDetailTagline.Visibility = $(if ($v.Tagline) { 'Visible' } else { 'Collapsed' })
        $aw = Format-FilmAwards $v
        $UI.txtDetailAwards.Text = $aw
        $UI.bdDetailAwards.Visibility = $(if ($aw) { 'Visible' } else { 'Collapsed' })
        $metaBits = @()
        if ($m -and $m['OriginalTitle'] -and $m['OriginalTitle'] -ne $v.Title) { $metaBits += ('Original title: ' + $m['OriginalTitle']) }
        if ($m -and $m['Country']) { $metaBits += [string]$m['Country'] }
        if ($m -and $m['Studio']) { $metaBits += [string]$m['Studio'] }
        $UI.txtDetailMeta.Text = ($metaBits -join '  ·  ')
        $UI.txtDetailMeta.Visibility = $(if ($metaBits.Count) { 'Visible' } else { 'Collapsed' })
        $UI.wpGenres.Children.Clear()
        foreach ($g in $v.Genres) { $c = New-Chip $g ("genre|" + $g); $c.Add_MouseLeftButtonUp($Script:ChipClick); [void]$UI.wpGenres.Children.Add($c) }
        if ($v.Res) { [void]$UI.wpGenres.Children.Add((New-Chip $v.Res '' '#1F1B16' '#F6EBD9')) }
        if ($rec['Disc']) { [void]$UI.wpGenres.Children.Add((New-Chip ([string]$rec['Disc']) '' '#1F1B16' '#F6EBD9')) }
        if ($rec['Edition']) { [void]$UI.wpGenres.Children.Add((New-Chip ([string]$rec['Edition']) '' '#173F3E' '#F6EBD9')) }
        $UI.txtDetailRating.Text = $(if ($v.Rating -gt 0) { '{0:0.0}' -f $v.Rating } else { '–' })
        Set-Stars $v.MyRating
        $UI.tgWatched.IsChecked = $v.Watched; $UI.tgFav.IsChecked = $v.Fav; $UI.tgWatchlist.IsChecked = $v.Watchlist
        $UI.txtDetailPlot.Text = $(if ($v.Overview) { $v.Overview } else { 'No story yet — press “Refresh info” to fetch it from TMDb.' })
        # crew & cast
        $UI.wpDirectors.Children.Clear()
        foreach ($d in $v.Directors) { $c = New-Chip ([string]$d['Name']) ('person|' + [string]$d['Name']) '#E2D9C9'; $c.Add_MouseLeftButtonUp($Script:ChipClick); [void]$UI.wpDirectors.Children.Add($c) }
        $UI.capCrew.Visibility = $(if (@($v.Directors).Count) { 'Visible' } else { 'Collapsed' })
        $wr = @(); if ($m) { $wr = @($m['Writers'] | Where-Object { $_ }) }
        $UI.txtWriters.Text = $(if ($wr.Count) { 'Written by ' + ($wr -join ', ') } else { '' })
        $UI.txtWriters.Visibility = $(if ($wr.Count) { 'Visible' } else { 'Collapsed' })
        $cast = @($v.Cast | Select-Object -First 12 | ForEach-Object {
            $ph = $_['Photo']; if (-not $ph) { $ph = $null }
            [pscustomobject]@{ IsPerson = $true; Name = [string]$_['Name']; Role = [string]$_['Role']; Photo = $ph; Initials = (Get-Initials ([string]$_['Name'])); Tip = ([string]$_['Name'] + $(if ($_['Role']) { ' as ' + $_['Role'] } else { '' })) } })
        $UI.icCast.ItemsSource = $cast
        $UI.capCast.Visibility = $(if ($cast.Count) { 'Visible' } else { 'Collapsed' })
        # collection banner
        if ($v.CollectionId -gt 0 -or $v.CollectionName) {
            $owned = @($Script:AllViews | Where-Object { ($v.CollectionId -gt 0 -and $_.CollectionId -eq $v.CollectionId) -or ($v.CollectionId -eq 0 -and $_.CollectionName -eq $v.CollectionName) }).Count
            $c = $Script:Colls[[string]$v.CollectionId]
            $UI.txtCollTitle.Text = 'Part of ' + $v.CollectionName + '   →'
            if ($c) {
                $rel = @($c['Parts'] | Where-Object { $d = PH-Date $_['Release']; $d -gt [datetime]::MinValue -and $d -le (Get-Date) }).Count
                $UI.txtCollOwned.Text = "You have $owned of $rel released films in this collection"
            } else { $UI.txtCollOwned.Text = "You have $owned film(s) from it — open Collections to see what's missing" }
            $UI.bdCollection.Visibility = 'Visible'
        } else { $UI.bdCollection.Visibility = 'Collapsed' }
        # personal
        $UI.txtNotes.Text = $(if ($u) { [string]$u['Notes'] } else { '' })
        $hist = @()
        if ($u) {
            $wo = PH-Date $u['WatchedOn']; if ($u['Watched'] -and $wo -gt [datetime]::MinValue) { $hist += ('Watched ' + $wo.ToString('d MMM yyyy')) }
            if ([int]$u['PlayCount'] -gt 0) { $hist += ('played {0} time{1}' -f $u['PlayCount'], $(if ([int]$u['PlayCount'] -eq 1) { '' } else { 's' })) }
            $lp = PH-Date $u['LastPlayed']; if ($lp -gt [datetime]::MinValue) { $hist += ('last played ' + $lp.ToString('d MMM yyyy, HH:mm')) }
        }
        $UI.txtHistory.Text = ($hist -join '  ·  ')
        # file
        $UI.txtFile.Text = $(if ($rec['IsFolder']) { [string]$rec['File'] } else { [string]$rec['Path'] })
        $fi = @()
        if ($v.AddedText) { $fi += ('Added ' + $v.AddedText) }
        if ($v.SizeText) { $fi += $v.SizeText }
        if ($rec['Ext']) { $fi += [string]$rec['Ext'] }
        if ([int]$rec['Parts'] -gt 1) { $fi += ('{0} parts' -f $rec['Parts']) }
        if ($m) { $fi += ('info from ' + $(if ($m['Source'] -eq 'tmdb') { 'TMDb' } else { '.nfo file' })) }
        if ($Script:MatchFail.ContainsKey($key)) { $fi += ('TMDb: ' + $Script:MatchFail[$key]) }
        $UI.txtFileInfo.Text = ($fi -join '  ·  ')
        $UI.btnTrailer.Content = $(if ($m -and $m['Trailer']) { '▶ Trailer' } else { 'Find trailer' })
        $UI.svDetail.ScrollToTop()
    } finally { $Script:Loading = $false }
}

# ---- Big poster: sharpest copy available (NAS original → TMDb high-res → cached thumbnail)
function Show-BigPoster([string]$key) {
    $v = $Script:ViewByKey[$key]; $rec = $Script:Lib[$key]; if (-not $v -or -not $rec) { return }
    $m = $Script:Meta[$key]
    $UI.txtBigPosterTitle.Text = $v.Title + $(if ($v.Year) { "  ($($v.Year))" } else { '' })
    $UI.imgBigPoster.Source = Load-Bitmap $v.Poster      # instant, low-res
    $hi = $null
    # enlarge the same artwork that's on screen: the TMDb poster if that's what the panel shows, otherwise the folder's own poster
    $showingTmdb = ($m -and $m['PosterThumb'] -and [string]$v.Poster -eq [string]$m['PosterThumb'])
    if (-not $showingTmdb -and $rec['LocalPoster'] -and (Test-Path -LiteralPath ([string]$rec['LocalPoster']))) { $hi = Load-Bitmap ([string]$rec['LocalPoster']) 1400 }
    elseif ($m -and $m['PosterPath']) {
        try {
            $bi = New-Object Windows.Media.Imaging.BitmapImage
            $bi.BeginInit(); $bi.UriSource = New-Object Uri ('https://image.tmdb.org/t/p/original' + $m['PosterPath']); $bi.EndInit()
            $Script:BigPosterKey = $key; $Script:BigPosterUri = [string]$bi.UriSource
            if ($bi.IsDownloading) {
                # only swap in if this is still the poster being shown
                $bi.Add_DownloadCompleted({ if ($UI.gridBigPoster.Visibility -eq 'Visible' -and [string]$this.UriSource -eq $Script:BigPosterUri) { $UI.imgBigPoster.Source = $this } })
            } else { $hi = $bi }
        } catch { Write-Verbose ('the sharper copy is optional; the one already showing stays' + ': ' + $_.Exception.Message) }
    }
    if ($hi) { $UI.imgBigPoster.Source = $hi }
    if (-not $UI.imgBigPoster.Source) { return }
    $UI.gridBigPoster.Visibility = 'Visible'
}
function Hide-BigPoster { $UI.gridBigPoster.Visibility = 'Collapsed'; $Script:BigPosterKey = $null; $UI.imgBigPoster.Source = $null }

function Set-Stars([int]$n) {
    $bc = New-Object Windows.Media.BrushConverter
    for ($i = 1; $i -le 5; $i++) {
        $s = $UI["star$i"]
        if ($i -le $n) { $s.Text = '★'; $s.Foreground = $bc.ConvertFromString('#C8432B') } else { $s.Text = '☆'; $s.Foreground = $bc.ConvertFromString((Convert-PHColour '#9C9385')) }
    }
}

# =====================================================================================
#  Film actions
# =====================================================================================
function Set-UserFlag([string]$key, [string]$flag, $value) {
    $u = Get-User $key -Create
    $u[$flag] = $value
    if ($flag -eq 'Watched') { if ($value) { $u['WatchedOn'] = (Get-Date).ToString('s') } else { $u['WatchedOn'] = '' } }
    if ($flag -eq 'Watchlist') { if ($value) { $u['ListAdded'] = (Get-Date).ToString('s') } else { $u['ListAdded'] = '' } }
    Save-User
    Update-Film $key
    Refresh-Rail
}

function Invoke-Play([string]$key) {
    $rec = $Script:Lib[$key]; if (-not $rec) { return }
    $file = [string]$rec['File']
    if (-not (Test-Path -LiteralPath $file)) { Tell "I can't reach this film right now:`n$file`n`nIs the NAS on and the share connected?" 'Warning'; return }
    $player = [string]$Settings.PlayerPath
    $parts = @($rec['PartFiles'] | Where-Object { $_ })
    try {
        if ($player -and (Test-Path -LiteralPath $player)) {
            $argList = @(); if ($parts.Count -gt 1) { $argList = @($parts | ForEach-Object { '"' + $_ + '"' }) } else { $argList = @('"' + $file + '"') }
            Start-Process -FilePath $player -ArgumentList $argList
        } elseif ($parts.Count -gt 1) {
            $m3u = Join-Path $CacheDir 'now-playing.m3u'
            [IO.File]::WriteAllLines($m3u, [string[]]$parts, (New-Object Text.UTF8Encoding $false))
            Start-Process -FilePath $m3u
        } else { Start-Process -FilePath $file }
    } catch { Tell ("Couldn't start playback:`n" + $_.Exception.Message) 'Warning'; return }
    $u = Get-User $key -Create
    $u['LastPlayed'] = (Get-Date).ToString('s'); $u['PlayCount'] = [int]$u['PlayCount'] + 1
    if ($Settings.WatchedOnPlay -and -not $u['Watched']) { $u['Watched'] = $true; $u['WatchedOn'] = (Get-Date).ToString('s') }
    Save-User; Update-Film $key
    Status ('Playing ' + $Script:ViewByKey[$key].Title)
}

function Open-FilmFolder([string]$key) {
    $rec = $Script:Lib[$key]; if (-not $rec) { return }
    try {
        if ($rec['IsFolder']) { Start-Process explorer.exe -ArgumentList ('"' + $rec['Path'] + '"') }
        else { Start-Process explorer.exe -ArgumentList ('/select,"' + $rec['Path'] + '"') }
    } catch { Tell "Couldn't open the folder — is the NAS reachable?" 'Warning' }
}

function Open-Trailer([string]$key) {
    $v = $Script:ViewByKey[$key]; $m = $Script:Meta[$key]
    if ($m -and $m['Trailer']) { Open-Url ('https://www.youtube.com/watch?v=' + $m['Trailer']) }
    else { Open-Url ('https://www.youtube.com/results?search_query=' + [uri]::EscapeDataString("$($v.Title) $($v.Year) trailer")) }
}
function Open-Tmdb([string]$key) {
    $v = $Script:ViewByKey[$key]
    if ($v.TmdbId -gt 0) { Open-Url "https://www.themoviedb.org/movie/$($v.TmdbId)" } else { Open-Url ('https://www.themoviedb.org/search/movie?query=' + [uri]::EscapeDataString($v.Title)) }
}
function Open-Imdb([string]$key) {
    $v = $Script:ViewByKey[$key]
    if ($v.ImdbId) { Open-Url "https://www.imdb.com/title/$($v.ImdbId)/" } else { Open-Url ('https://www.imdb.com/find/?q=' + [uri]::EscapeDataString("$($v.Title) $($v.Year)")) }
}

function Replace-PathPrefix($value, [string]$old, [string]$new) {
    if ($null -eq $value) { return $null }
    $s = [string]$value
    if ($s.StartsWith($old, [StringComparison]::OrdinalIgnoreCase)) { return $new + $s.Substring($old.Length) }
    return $s
}

function Move-FilmToShelf([string]$key, $shelf) {
    $rec = $Script:Lib[$key]; if (-not $rec) { return }
    $target = [string]$shelf['Path']
    if (-not $target) { Tell "I don't know where that shelf lives on the NAS yet — rescan first."; return }
    if ([string]$rec['Root'] -and [string]$shelf['Root'] -and [string]$rec['Root'] -ne [string]$shelf['Root']) {
        Tell ("That shelf is in a different NAS folder:`n" + $shelf['Root'] + "`n`nMoving between shares would copy the whole film through this PC, so I'll leave that to Synology File Station.") 'Information'
        return
    }
    $v = $Script:ViewByKey[$key]
    if (-not (Ask ("Move ‘$($v.Title)’ from $($rec['Shelf']) to $($shelf['Name'])?`n`nFrom: $($rec['Path'])`nTo:   $target"))) { return }
    try {
        if ($rec['IsFolder']) {
            $oldDir = [string]$rec['Path']
            $dest = Join-Path $target ([IO.Path]::GetFileName($oldDir.TrimEnd('\')))
            if (Test-Path -LiteralPath $dest) { Tell "There's already a folder called that on the $($shelf['Name']) shelf." 'Warning'; return }
            [IO.Directory]::Move($oldDir, $dest)
            $oldPrefix = $oldDir; $newPrefix = $dest
        } else {
            $oldFile = [string]$rec['Path']; $dir = [IO.Path]::GetDirectoryName($oldFile)
            $base = [IO.Path]::GetFileNameWithoutExtension($oldFile)
            $parts = @($rec['PartFiles'] | Where-Object { $_ })
            # extras that belong to this film (subtitles, .nfo, poster…) — never another video file, so a film named
            # without a year ("Airplane") can't take "Airplane.II.1982.mkv" with it
            $videoExt = @(([string]$Settings.Extensions) -split '[\s,;]+' | Where-Object { $_ } | ForEach-Object { $_.ToLowerInvariant() })
            $oc = [StringComparison]::OrdinalIgnoreCase
            $sidecars = @(Get-ChildItem -LiteralPath $dir -File -ErrorAction SilentlyContinue |
                Where-Object { ($_.BaseName -eq $base -or $_.Name.StartsWith($base + '.', $oc) -or $_.Name.StartsWith($base + '-', $oc)) -and ($videoExt -notcontains $_.Extension.ToLowerInvariant()) } |
                ForEach-Object { $_.FullName })
            $all = @(($parts + $sidecars + $oldFile) | Where-Object { $_ } | Select-Object -Unique)
            foreach ($f in $all) { if (Test-Path -LiteralPath (Join-Path $target ([IO.Path]::GetFileName($f)))) { Tell "A file called $([IO.Path]::GetFileName($f)) is already on that shelf." 'Warning'; return } }
            $moved = New-Object Collections.ArrayList
            try {
                foreach ($f in $all) { $to = Join-Path $target ([IO.Path]::GetFileName($f)); [IO.File]::Move($f, $to); [void]$moved.Add(@($f, $to)) }
            } catch {
                # put back whatever already moved, so the film isn't left split across two shelves
                foreach ($mv in $moved) { try { [IO.File]::Move($mv[1], $mv[0]) } catch { Write-Log "Couldn't move back $($mv[1]): $($_.Exception.Message)" } }
                throw
            }
            $oldPrefix = $dir; $newPrefix = $target
        }
    } catch { Tell ("The move didn't work:`n" + $_.Exception.Message) 'Warning'; return }
    $nr = @{}; foreach ($k in @($rec.Keys)) { $nr[$k] = $rec[$k] }
    foreach ($f in @('Path', 'File', 'LocalPoster', 'LocalFanart', 'Nfo')) { $nr[$f] = Replace-PathPrefix $rec[$f] $oldPrefix $newPrefix }
    $nr['PartFiles'] = @($rec['PartFiles'] | ForEach-Object { Replace-PathPrefix $_ $oldPrefix $newPrefix })
    $nr['Shelf'] = [string]$shelf['Name']
    $nr['Key'] = ([string]$nr['Path']).ToLowerInvariant()
    $Script:Lib.Remove($key)
    $Script:Lib[$nr['Key']] = $nr
    Move-UserKey $key $nr['Key']
    Save-Lib; Save-Meta; Save-User
    Refresh-Everything
    Show-Detail $nr['Key']
    Status "Moved ‘$($v.Title)’ to $($shelf['Name'])"
}

function Get-MoveTargets([string]$key) {
    $rec = $Script:Lib[$key]
    return @(Get-ShelfList | Where-Object { $_['Path'] -and $_['Name'] -ne $rec['Shelf'] -and ((-not $rec['Root']) -or ([string]$_['Root'] -eq [string]$rec['Root'])) })
}

function Show-MoveMenu([string]$key, $placement) {
    $cm = New-Object Windows.Controls.ContextMenu
    foreach ($s in (Get-MoveTargets $key)) {
        $mi = New-Object Windows.Controls.MenuItem
        $depth = @(([string]$s['Name']) -split ' › ').Count - 1
        $mi.Header = ('    ' * $depth) + (([string]$s['Name']) -split ' › ')[-1]
        $mi.Tag = 'move|' + [string]$s['Name']
        $mi.Add_Click($Script:MenuClick)
        [void]$cm.Items.Add($mi)
    }
    if ($cm.Items.Count -eq 0) { $mi = New-Object Windows.Controls.MenuItem; $mi.Header = 'No other shelves in this NAS folder'; $mi.IsEnabled = $false; [void]$cm.Items.Add($mi) }
    $Script:CtxKey = $key
    $cm.PlacementTarget = $placement; $cm.IsOpen = $true
}

function Build-FilmMenu([string]$key) {
    $v = $Script:ViewByKey[$key]
    $cm = New-Object Windows.Controls.ContextMenu
    $add = {
        param($header, $tag)
        if ($header -eq '-') { [void]$cm.Items.Add((New-Object Windows.Controls.Separator)); return }
        $mi = New-Object Windows.Controls.MenuItem; $mi.Header = $header; $mi.Tag = $tag; $mi.Add_Click($Script:MenuClick); [void]$cm.Items.Add($mi); $mi
    }
    [void](& $add '▶  Play' 'play')
    [void](& $add 'Show details' 'details')
    [void](& $add '-' '')
    [void](& $add $(if ($v.Watched) { 'Mark as not watched' } else { '✓  Mark as watched' }) 'watched')
    [void](& $add $(if ($v.Fav) { 'Remove from favourites' } else { '♥  Add to favourites' }) 'fav')
    [void](& $add $(if ($v.Watchlist) { 'Remove from watchlist' } else { '⌚  Add to watchlist' }) 'watchlist')
    [void](& $add '-' '')
    [void](& $add 'Open folder' 'folder')
    [void](& $add 'Copy path' 'copy')
    [void](& $add 'Trailer' 'trailer')
    [void](& $add '-' '')
    [void](& $add 'Refresh info from TMDb' 'fetch')
    [void](& $add 'Fix match…' 'fix')
    $mv = New-Object Windows.Controls.MenuItem; $mv.Header = 'Move to shelf'
    foreach ($s in (Get-MoveTargets $key)) {
        $mi = New-Object Windows.Controls.MenuItem; $mi.Header = [string]$s['Name']; $mi.Tag = 'move|' + [string]$s['Name']; $mi.Add_Click($Script:MenuClick); [void]$mv.Items.Add($mi)
    }
    if ($mv.Items.Count -eq 0) { $mv.IsEnabled = $false }
    [void]$cm.Items.Add($mv)
    return $cm
}

function Invoke-FilmAction([string]$action, [string]$key) {
    if (-not $key -or -not $Script:Lib.ContainsKey($key)) { return }
    $v = $Script:ViewByKey[$key]
    switch -Regex ($action) {
        '^play$'      { Invoke-Play $key }
        '^details$'   { Show-Detail $key }
        '^watched$'   { Set-UserFlag $key 'Watched' (-not $v.Watched) }
        '^fav$'       { Set-UserFlag $key 'Fav' (-not $v.Fav) }
        '^watchlist$' { Set-UserFlag $key 'Watchlist' (-not $v.Watchlist) }
        '^folder$'    { Open-FilmFolder $key }
        '^copy$'      { [Windows.Clipboard]::SetText([string]$Script:Lib[$key]['Path']); Status 'Path copied.' }
        '^trailer$'   { Open-Trailer $key }
        '^fetch$'     { Start-Fetch -Keys @($key) }
        '^fix$'       { Show-FixMatch $key }
        '^move\|'     { $name = $action.Substring(5); $s = @(Get-ShelfList | Where-Object { $_['Name'] -eq $name }); if ($s.Count) { Move-FilmToShelf $key $s[0] } }
    }
}

$Script:MenuClick = { Invoke-FilmAction ([string]$this.Tag) $Script:CtxKey }
$Script:ChipClick = {
    $t = [string]$this.Tag
    if ($t -like 'genre|*') {
        $g = $t.Substring(6)
        Select-Tab 'Library'
        $Script:CurShelf = @{ Kind = 'smart'; Id = 'all' }
        Refresh-Rail
        $UI.cbGenre.SelectedItem = $g
    } elseif ($t -like 'person|*') { Show-Person $t.Substring(7) 'Directors' }
}

# =====================================================================================
#  Fix match dialog
# =====================================================================================
function Show-FixMatch([string]$key) {
    if (-not $Settings.TmdbKey) { Tell 'Add your TMDb API key in Settings first.'; return }
    $rec = $Script:Lib[$key]; $v = $Script:ViewByKey[$key]
    $fixText = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Fix match" Width="760" Height="680" WindowStartupLocation="CenterOwner" Background="#F3EEE4" FontFamily="Segoe UI" FontSize="13">
  <Window.Resources><!--COMBOSTYLES--></Window.Resources>
  <DockPanel>
  <!--HEADER-->
  <Grid Margin="20,12,20,18">
    <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
    <TextBlock Text="Search TMDb and pick the right film." Foreground="#7B7266"/>
    <TextBlock x:Name="dPath" Grid.Row="1" Foreground="#7B7266" TextWrapping="Wrap" Margin="0,4,0,10" FontFamily="Consolas" FontSize="11.5"/>
    <Grid Grid.Row="2" Margin="0,0,0,10">
      <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/><ColumnDefinition Width="80"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>
      <TextBox x:Name="dQuery" Padding="7,5"/>
      <Button x:Name="dClearQuery" Grid.Column="1" Content="Clear" Style="{StaticResource PHDlgGhost}" Margin="8,0,0,0" ToolTip="Empty the search box"/>
      <TextBox x:Name="dYear" Grid.Column="2" Padding="7,5" Margin="8,0,0,0" ToolTip="Year (optional)"/>
      <Button x:Name="dGo" Grid.Column="3" Content="Search TMDb" Style="{StaticResource PHDlgGhost}" Margin="8,0,0,0" IsDefault="True"/>
    </Grid>
    <ListBox x:Name="dList" Grid.Row="3" Background="#FFFCF6" BorderBrush="#E2D9C9" ScrollViewer.HorizontalScrollBarVisibility="Disabled">
      <ListBox.ItemTemplate>
        <DataTemplate>
          <Grid Margin="2,4">
            <Grid.ColumnDefinitions><ColumnDefinition Width="58"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
            <Border Width="46" Height="69" Background="#E2D9C9" CornerRadius="3" HorizontalAlignment="Left">
              <Border CornerRadius="3"><Border.Background><ImageBrush ImageSource="{Binding Poster}" Stretch="UniformToFill"/></Border.Background></Border>
            </Border>
            <StackPanel Grid.Column="1">
              <TextBlock Text="{Binding Label}" FontWeight="SemiBold" FontSize="14"/>
              <TextBlock Text="{Binding Overview}" Foreground="#5B5348" TextWrapping="Wrap" MaxHeight="38" TextTrimming="WordEllipsis"/>
            </StackPanel>
          </Grid>
        </DataTemplate>
      </ListBox.ItemTemplate>
    </ListBox>
    <Grid Grid.Row="4" Margin="0,12,0,0">
      <StackPanel Orientation="Horizontal">
        <TextBlock Text="…or type a TMDb ID / IMDb tt-number:" VerticalAlignment="Center" Margin="0,0,8,0" Foreground="#5B5348"/>
        <TextBox x:Name="dId" Width="130" Padding="6,4"/>
      </StackPanel>
      <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
        <Button x:Name="dCancel" Content="Cancel" Style="{StaticResource PHDlgGhost}" Margin="0,0,8,0" IsCancel="True"/>
        <Button x:Name="dOk" Content="Use this film" Style="{StaticResource PHDlgPrimary}"/>
      </StackPanel>
    </Grid>
  </Grid>
  </DockPanel>
</Window>
'@
    [xml]$dx = $fixText.Replace('<!--COMBOSTYLES-->', $ComboStyles + $DialogStyles).Replace('<!--HEADER-->', (New-DialogHeader 'Which film is this?'))
    $dx = [xml](Convert-PHColour $dx.OuterXml)
    $dw = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $dx))
    $dw.Add_SourceInitialized({ Set-PHTitleBar $this })
    $dw.Owner = $Window
    $Script:Dlg = @{ Win = $dw; Result = $null; Query = $dw.FindName('dQuery'); Year = $dw.FindName('dYear'); List = $dw.FindName('dList'); Id = $dw.FindName('dId') }
    $dw.FindName('dPath').Text = [string]$rec['Path']
    $Script:Dlg.Query.Text = [string]$rec['Title']
    if ([int]$rec['Year'] -gt 0) { $Script:Dlg.Year.Text = [string]$rec['Year'] }
    $search = {
        $d = $Script:Dlg
        $d.Win.Cursor = [Windows.Input.Cursors]::Wait
        try {
            $y = 0; [void][int]::TryParse($d.Year.Text, [ref]$y)
            $res = PH-TmdbSearch $Settings.TmdbKey $d.Query.Text.Trim() $y $Settings.Language
            $d.List.ItemsSource = @($res | Select-Object -First 20 | ForEach-Object {
                $yy = ''; if ($_.release_date -and ([string]$_.release_date).Length -ge 4) { $yy = ([string]$_.release_date).Substring(0, 4) }
                [pscustomobject]@{ Id = [int]$_.id; Label = ([string]$_.title + $(if ($yy) { " ($yy)" } else { '' })); Overview = [string]$_.overview; Poster = (PH-ImgUrl $_.poster_path 'w92') } })
            if (@($d.List.Items).Count) { $d.List.SelectedIndex = 0 }
        } catch { Tell ('TMDb search failed: ' + $_.Exception.Message) 'Warning' $d.Win }
        finally { $d.Win.Cursor = $null }
    }
    $Script:Dlg.Search = $search
    $dw.FindName('dGo').Add_Click({ & $Script:Dlg.Search })
    $Script:Dlg.ClearQuery = $dw.FindName('dClearQuery')
    $Script:Dlg.ClearQuery.IsEnabled = [bool]$Script:Dlg.Query.Text
    $Script:Dlg.Query.Add_TextChanged({ $Script:Dlg.ClearQuery.IsEnabled = [bool]$Script:Dlg.Query.Text })
    $Script:Dlg.ClearQuery.Add_Click({ $Script:Dlg.Query.Text = ''; [void]$Script:Dlg.Query.Focus() })
    $dw.FindName('dOk').Add_Click({
        $d = $Script:Dlg; $idText = $d.Id.Text.Trim()
        if ($idText -match '^\d+$') { $d.Result = @{ Tmdb = [int]$idText } }
        elseif ($idText -match '^(tt\d+)$') {
            try { $f = PH-Tmdb $Settings.TmdbKey "/find/$idText" @{ external_source = 'imdb_id' }; if ($f -and @($f.movie_results).Count) { $d.Result = @{ Tmdb = [int]@($f.movie_results)[0].id } } } catch { Write-Log "Couldn't look up $idText on TMDb: $($_.Exception.Message)" }
            if (-not $d.Result) { Tell "TMDb doesn't know $idText." 'Information' $d.Win; return }
        }
        elseif ($d.List.SelectedItem) { $d.Result = @{ Tmdb = [int]$d.List.SelectedItem.Id } }
        else { return }
        $d.Win.DialogResult = $true
    })
    $dw.FindName('dList').Add_MouseDoubleClick({ $d = $Script:Dlg; if ($d.List.SelectedItem) { $d.Result = @{ Tmdb = [int]$d.List.SelectedItem.Id }; $d.Win.DialogResult = $true } })
    $dw.Add_ContentRendered({ & $Script:Dlg.Search })
    [void]$dw.ShowDialog()
    $r = $Script:Dlg.Result
    $Script:Dlg = $null
    if ($r -and $r.Tmdb) {
        if ($Script:MatchFail.ContainsKey($key)) { $Script:MatchFail.Remove($key) }
        Start-Fetch -Keys @($key) -ForceIds @{ $key = $r.Tmdb }
    }
}

