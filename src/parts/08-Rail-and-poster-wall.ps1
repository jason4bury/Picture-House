# Picture House, part 8 of 20: the rail, filters, sorting and the poster wall.
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', 'SortNames', Justification = 'Used by a later part')]
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', 'GroupNames', Justification = 'Used by a later part')]
param()

# =====================================================================================
#  Rail (smart lists + shelves)
# =====================================================================================
$SmartDefs = @(
    @{ Id = 'all';     Name = 'All films';        Brush = '#F6EBD9' },
    @{ Id = 'recent';  Name = 'Recently added';   Brush = '#D9902F' },
    @{ Id = 'list';    Name = 'Watchlist';        Brush = '#3F86B0' },
    @{ Id = 'fav';     Name = 'Favourites';       Brush = '#C8432B' },
    @{ Id = 'unseen';  Name = 'Not watched yet';  Brush = '#3E8E4F' },
    @{ Id = 'played';  Name = 'Recently played';  Brush = '#8E4C8F' },
    @{ Id = 'awards';  Name = 'Award winners';    Brush = '#C9A227' },
    @{ Id = 'nomatch'; Name = 'Needs film info';  Brush = '#7B7266' },
    @{ Id = 'soon';    Name = 'Coming soon';      Brush = '#1F9BB5' }
)

function Test-Smart([string]$id, $v) {
    switch ($id) {
        'all'     { return $true }
        'recent'  { return ($v.Added -gt (Get-Date).AddDays(-60)) }
        'list'    { return $v.Watchlist }
        'fav'     { return $v.Fav }
        'unseen'  { return (-not $v.Watched) }
        'played'  { return ($v.LastPlayed -gt [datetime]::MinValue) }
        'nomatch' { return (-not $v.HasInfo) }
        'awards'  { return ($v.TmdbId -gt 0 -and $Script:Awards.Films -and $Script:Awards.Films.ContainsKey([string]$v.TmdbId)) }
        'soon'    { return $false }
    }
    return $true
}

function Get-ShelfList {
    # every shelf from the scan plus any shelf a film says it is on
    $map = @{}
    foreach ($s in @($Script:Shelves)) { if ($s -and $s['Name']) { $map[[string]$s['Name']] = $s } }
    foreach ($v in $Script:AllViews) { if ($v.Shelf -and -not $map.ContainsKey($v.Shelf)) { $map[$v.Shelf] = @{ Name = $v.Shelf; Path = ''; Root = ''; Depth = 0 } } }
    return @($map.Values | Sort-Object { ([string]$_['Name']).Replace(' › ', [string][char]1).ToLowerInvariant() })
}

function Refresh-Rail {
    $Script:Loading = $true
    try {
        $vis = Get-VisibleViews
        $smart = foreach ($d in $SmartDefs) {
            $c = 0
            if ($d.Id -eq 'soon') { $c = @($Script:UpcomingViews).Count } else { foreach ($v in $vis) { if (Test-Smart $d.Id $v) { $c++ } } }
            if ($d.Id -in @('played', 'nomatch', 'list', 'fav', 'soon', 'awards') -and $c -eq 0) { continue }
            [pscustomobject]@{ Kind = 'smart'; Id = $d.Id; Name = $d.Name; Count = $c; Brush = $d.Brush; Indent = '0'; Tip = $d.Name; Path = '' }
        }
        $UI.lbSmart.ItemsSource = @($smart)
        $set = Get-HiddenSet
        $exact = @{}
        foreach ($v in $vis) { if ($exact.ContainsKey($v.Shelf)) { $exact[$v.Shelf]++ } else { $exact[$v.Shelf] = 1 } }
        $shelves = foreach ($s in (Get-ShelfList)) {
            $name = [string]$s['Name']
            if (Test-Hidden $name $set) { continue }
            $c = 0; foreach ($k in $exact.Keys) { if ($k -eq $name -or $k.StartsWith($name + ' › ')) { $c += $exact[$k] } }
            $parts = $name -split ' › '
            $tip = $name; if ($s['Path']) { $tip += "`n" + $s['Path'] }
            [pscustomobject]@{ Kind = 'shelf'; Id = $name; Name = $parts[-1]; Count = $c; Brush = (Get-ShelfColor $name); Indent = ('{0},0,0,0' -f (14 * ($parts.Count - 1))); Tip = $tip; Path = [string]$s['Path'] }
        }
        $UI.lbShelves.ItemsSource = @($shelves)
        $UI.txtNoShelves.Visibility = $(if (@($shelves).Count) { 'Collapsed' } else { 'Visible' })
        # re-select
        $UI.lbSmart.SelectedIndex = -1; $UI.lbShelves.SelectedIndex = -1
        if ($Script:CurShelf.Kind -eq 'smart') {
            $hit = @($UI.lbSmart.Items | Where-Object { $_.Id -eq $Script:CurShelf.Id })
            if ($hit.Count) { $UI.lbSmart.SelectedItem = $hit[0] } else { $Script:CurShelf = @{ Kind = 'smart'; Id = 'all' }; $UI.lbSmart.SelectedIndex = 0 }
        } else {
            $hit = @($UI.lbShelves.Items | Where-Object { $_.Id -eq $Script:CurShelf.Id })
            if ($hit.Count) { $UI.lbShelves.SelectedItem = $hit[0] } else { $Script:CurShelf = @{ Kind = 'smart'; Id = 'all' }; $UI.lbSmart.SelectedIndex = 0 }
        }
        $last = PH-Date $Settings.LastScan
        if ($last -gt [datetime]::MinValue) { $UI.txtLastScan.Text = 'Last scanned ' + $last.ToString('ddd d MMM, HH:mm') } else { $UI.txtLastScan.Text = 'Not scanned yet' }
    } finally { $Script:Loading = $false }
}

function Refresh-Totals {
    $vis = Get-VisibleViews
    $size = 0.0; foreach ($v in $vis) { $size += $v.Size }
    $shelfCount = @($UI.lbShelves.Items).Count
    $UI.txtTotals.Text = ('{0:N0} films  ·  {1} shelves  ·  {2}' -f $vis.Count, $shelfCount, (Format-Size $size))
}

# =====================================================================================
#  Filters, sorting, the poster wall
# =====================================================================================
$SortNames = @('Title A–Z', 'Year — newest', 'Year — oldest', 'Recently added', 'TMDb rating', 'My rating', 'Shortest first', 'Longest first', 'Largest file', 'Recently played', 'Added to watchlist')
$GroupNames = @('None', 'Shelf', 'Decade', 'Letter', 'Genre')

function Fill-Combo($cb, $items, $selected) {
    $Script:Loading = $true
    try {
        $cb.ItemsSource = @($items)
        if ($null -ne $selected -and @($items) -contains $selected) { $cb.SelectedItem = $selected } else { $cb.SelectedIndex = 0 }
    } finally { $Script:Loading = $false }
}

function Refresh-FilterCombos {
    $genres = @($Script:AllViews | ForEach-Object { $_.Genres } | Where-Object { $_ } | Sort-Object -Unique)
    $decades = @($Script:AllViews | Where-Object { $_.Decade -gt 0 } | ForEach-Object { $_.Decade } | Sort-Object -Unique -Descending | ForEach-Object { "$($_)s" })
    Fill-Combo $UI.cbGenre (@('Any genre') + $genres) $UI.cbGenre.SelectedItem
    Fill-Combo $UI.cbDecade (@('Any decade') + $decades) $UI.cbDecade.SelectedItem
    Fill-Combo $UI.cbRes @('Any quality', '4K', '1080p', '720p', 'SD', 'Unknown') $UI.cbRes.SelectedItem
    Fill-PickShelves
}

function Get-SortedViews($list, [string]$sort) {
    switch ($sort) {
        'Year — newest'      { return @($list | Sort-Object @{ e = { $_.Year }; d = $true }, SortTitle) }
        'Year — oldest'      { return @($list | Sort-Object @{ e = { if ($_.Year) { $_.Year } else { 9999 } } }, SortTitle) }
        'Recently added'     { return @($list | Sort-Object @{ e = { $_.Added }; d = $true }, SortTitle) }
        'TMDb rating'        { return @($list | Sort-Object @{ e = { $_.Rating }; d = $true }, SortTitle) }
        'My rating'          { return @($list | Sort-Object @{ e = { $_.MyRating }; d = $true }, @{ e = { $_.Rating }; d = $true }) }
        'Shortest first'     { return @($list | Sort-Object @{ e = { if ($_.Runtime) { $_.Runtime } else { 9999 } } }, SortTitle) }
        'Longest first'      { return @($list | Sort-Object @{ e = { $_.Runtime }; d = $true }, SortTitle) }
        'Largest file'       { return @($list | Sort-Object @{ e = { $_.Size }; d = $true }) }
        'Recently played'    { return @($list | Sort-Object @{ e = { $_.LastPlayed }; d = $true }, SortTitle) }
        'Added to watchlist' { return @($list | Sort-Object @{ e = { $_.ListAdded }; d = $true }, SortTitle) }
        default              { return @($list | Sort-Object SortTitle, Year) }
    }
}

function Apply-Filter {
    if ($Script:Loading) { return }
    $q = $UI.txtSearch.Text.Trim().ToLowerInvariant()
    $terms = @($q -split '\s+' | Where-Object { $_ })
    $genre = [string]$UI.cbGenre.SelectedItem; if ($genre -eq 'Any genre') { $genre = '' }
    $dec = [string]$UI.cbDecade.SelectedItem; $decN = 0; if ($dec -match '^(\d{4})s$') { $decN = [int]$Matches[1] }
    $res = [string]$UI.cbRes.SelectedItem; if ($res -eq 'Any quality') { $res = '' }
    $unw = [bool]$UI.tgUnwatched.IsChecked; $favs = [bool]$UI.tgFavs.IsChecked; $lst = [bool]$UI.tgList.IsChecked; $noinfo = [bool]$UI.tgNoInfo.IsChecked
    $cs = $Script:CurShelf
    $list = New-Object Collections.Generic.List[object]
    foreach ($v in (Get-VisibleViews)) {
        if ($cs.Kind -eq 'smart') { if (-not (Test-Smart $cs.Id $v)) { continue } }
        elseif (-not ($v.Shelf -eq $cs.Id -or $v.Shelf.StartsWith($cs.Id + ' › '))) { continue }
        if ($unw -and $v.Watched) { continue }
        if ($favs -and -not $v.Fav) { continue }
        if ($lst -and -not $v.Watchlist) { continue }
        if ($noinfo -and $v.HasInfo) { continue }
        if ($genre -and -not ($v.Genres -contains $genre)) { continue }
        if ($decN -and $v.Decade -ne $decN) { continue }
        if ($res) { if ($res -eq 'Unknown') { if ($v.Res) { continue } } elseif ($v.Res -ne $res) { continue } }
        $ok = $true
        foreach ($t in $terms) { if ($v.SearchText.IndexOf($t) -lt 0) { $ok = $false; break } }
        if (-not $ok) { continue }
        $list.Add($v)
    }
    $isSoon = ($cs.Kind -eq 'smart' -and $cs.Id -eq 'soon')
    if ($isSoon) {
        $sorted = @(foreach ($u in $Script:UpcomingViews) { $ok = $true; foreach ($t in $terms) { if ($u.SearchText.IndexOf($t) -lt 0) { $ok = $false; break } }; if ($ok) { $u } })
    } else { $sorted = Get-SortedViews $list ([string]$UI.cbSort.SelectedItem) }
    $Script:Filtered = New-Object Collections.Generic.List[object]
    foreach ($v in $sorted) { $Script:Filtered.Add($v) }

    # header
    if ($cs.Kind -eq 'smart') {
        $title = ($SmartDefs | Where-Object { $_.Id -eq $cs.Id } | Select-Object -First 1).Name
        $UI.bdShelfSwatch.Background = (New-Object Windows.Media.BrushConverter).ConvertFromString('#C8432B')
    } else {
        $title = ($cs.Id -split ' › ')[-1]
        $UI.bdShelfSwatch.Background = (New-Object Windows.Media.BrushConverter).ConvertFromString((Get-ShelfColor $cs.Id))
    }
    $UI.txtShelfTitle.Text = $title
    $size = 0.0; $mins = 0; $seen = 0
    $timed = 0
    foreach ($v in $Script:Filtered) { $size += $v.Size; $mins += $v.Runtime; if ($v.Runtime -gt 0) { $timed++ }; if ($v.Watched) { $seen++ } }
    $sub = '{0:N0} film{1}' -f $Script:Filtered.Count, $(if ($Script:Filtered.Count -eq 1) { '' } else { 's' })
    if ($size -gt 0) { $sub += '  ·  ' + (Format-Size $size) }
    if ($timed -gt 0 -and $timed -ge $Script:Filtered.Count * 0.8) {
        $hrs = [math]::Round($mins / 60.0)
        if ($hrs -ge 1) { $sub += ('  ·  {0:N0} hour{1} of film' -f $hrs, $(if ($hrs -eq 1) { '' } else { 's' })) }
    }
    if ($Script:Filtered.Count -gt 0 -and $seen -gt 0) { $sub += ('  ·  {0} watched' -f $seen) }
    if ($cs.Kind -eq 'shelf') { $sh = @(Get-ShelfList | Where-Object { $_['Name'] -eq $cs.Id }); if ($sh.Count -and $sh[0]['Path']) { $sub += '  ·  ' + $sh[0]['Path'] } }
    if ($isSoon) {
        $sub = '{0} film{1} Radarr is waiting for' -f $Script:Filtered.Count, $(if ($Script:Filtered.Count -eq 1) { '' } else { 's' })
        if ($Script:Filtered.Count) { $sub += '  ·  next: ' + $Script:Filtered[0].Title + ', ' + $Script:Filtered[0].NextText }
        $chk = PH-Date $Script:UpcomingChecked; if ($chk -gt [datetime]::MinValue) { $sub += '  ·  checked ' + $chk.ToString('HH:mm') }
    }
    if ($terms.Count) { $sub += "  ·  matching ‘$q’" }
    $UI.txtShelfSub.Text = $sub
    Update-PeopleHits $q

    if ($Script:Filtered.Count -eq 0) {
        $UI.txtEmpty.Visibility = 'Visible'
        if ($Script:Lib.Count -eq 0) { $UI.txtEmpty.Text = "Your shelves are empty.`nAdd the NAS film folder in Settings, then press ‘Rescan the NAS’." }
        elseif ($isSoon) { $UI.txtEmpty.Text = 'Radarr isn''t waiting for any unreleased films.' }
        else { $UI.txtEmpty.Text = 'Nothing here matches those filters.' }
    } else { $UI.txtEmpty.Visibility = 'Collapsed' }

    if ($UI.rbList.IsChecked) {
        $UI.lbWall.Visibility = 'Collapsed'; $UI.dgList.Visibility = 'Visible'
        $UI.dgList.ItemsSource = $Script:Filtered
    } else {
        $UI.dgList.Visibility = 'Collapsed'; $UI.lbWall.Visibility = 'Visible'
        Render-Wall
    }
}

# People whose name matches the search box, shown as a strip above the films
function Update-PeopleHits([string]$q) {
    $q = $q.Trim()
    if ($q.Length -lt 2) { $UI.bdPeopleHits.Visibility = 'Collapsed'; $UI.icPeopleHits.ItemsSource = $null; return }
    if ($Script:Dirty.People -or -not $Script:PeopleIndex) { Build-PeopleIndex }
    Load-PersonDepts
    $terms = @($q.ToLowerInvariant() -split '\s+' | Where-Object { $_ })
    $hits = @{}
    foreach ($kind in 'Directors', 'Actors') {
        foreach ($p in $Script:PeopleIndex[$kind].Values) {
            $n = $p.Name.ToLowerInvariant(); $ok = $true
            foreach ($t in $terms) { if ($n.IndexOf($t) -lt 0) { $ok = $false; break } }
            if (-not $ok) { continue }
            if ($kind -eq 'Actors' -and -not (Test-ActorOrDirector $p)) { continue }
            if ($hits.ContainsKey($p.Name)) { $hits[$p.Name].Kinds += $kind; $hits[$p.Name].Count = [math]::Max($hits[$p.Name].Count, $p.Films.Count); continue }
            $hits[$p.Name] = @{ Name = $p.Name; Photo = $p.Photo; Kinds = @($kind); Count = $p.Films.Count }
        }
    }
    $rows = @($hits.Values | Sort-Object @{ e = { $_.Count }; d = $true }, @{ e = { $_.Name } } | Select-Object -First 10 | ForEach-Object {
        $isDir = $_.Kinds -contains 'Directors'; $isAct = $_.Kinds -contains 'Actors'
        $role = $(if ($isDir -and $isAct) { 'Director & actor' } elseif ($isDir) { 'Director' } else { 'Actor' })
        $ph = $_.Photo; if (-not $ph) { $ph = $null }
        [pscustomobject]@{ Name = $_.Name; Photo = $ph; Initials = (Get-Initials $_.Name)
            Sub = ('{0}  ·  {1} film{2}' -f $role, $_.Count, $(if ($_.Count -eq 1) { '' } else { 's' }))
            Tag = $(if ($isDir) { 'Directors' } else { 'Actors' }) + '|' + $_.Name }
    })
    $UI.icPeopleHits.ItemsSource = $rows
    $UI.bdPeopleHits.Visibility = $(if ($rows.Count) { 'Visible' } else { 'Collapsed' })
}

function Get-GroupKey($v, [string]$mode) {
    switch ($mode) {
        'Shelf'  { return ($v.Shelf -split ' › ')[0] }
        'Decade' { if ($v.Decade) { return "$($v.Decade)s" } else { return 'Year unknown' } }
        'Letter' { $c = $v.SortTitle.Substring(0, [math]::Min(1, $v.SortTitle.Length)).ToUpperInvariant(); if ($c -match '[A-Z]') { return $c } else { return '#' } }
        'Genre'  { if ($v.Genres.Count) { return [string]$v.Genres[0] } else { return 'No genre yet' } }
        'Month'  { return [string]$v.MonthKey }
        'Award'  { $t = Get-AwardTier $v; if ($t) { return $t } else { return '99|Other' } }
    }
    return ''
}

function Render-Wall {
    $w = $UI.lbWall.ActualWidth
    if ($w -lt 200) { $w = [math]::Max(800, $Window.ActualWidth - 700) }
    $per = [int][math]::Max(1, [math]::Floor(($w - 28) / 172))
    $Script:PerRow = $per
    $mode = [string]$UI.cbGroup.SelectedItem
    if ($Script:CurShelf.Kind -eq 'smart' -and $Script:CurShelf.Id -eq 'soon') { $mode = 'Month' }
    if ($Script:CurShelf.Kind -eq 'smart' -and $Script:CurShelf.Id -eq 'awards') { $mode = 'Award' }
    $groups = New-Object Collections.Specialized.OrderedDictionary
    foreach ($v in $Script:Filtered) {
        $g = Get-GroupKey $v $mode
        if (-not $groups.Contains($g)) { $groups[$g] = New-Object Collections.Generic.List[object] }
        $groups[$g].Add($v)
    }
    $keys = @($groups.Keys)
    if ($mode -eq 'Shelf' -or $mode -eq 'Letter' -or $mode -eq 'Genre') { $keys = @($keys | Sort-Object) }
    if ($mode -eq 'Decade') { $keys = @($keys | Sort-Object -Descending) }
    if ($mode -eq 'Award') { $keys = @($keys | Sort-Object) }   # "01|Oscar winners", "02|BAFTA winners"… — the number is only for order
    $rows = New-Object 'Collections.ObjectModel.ObservableCollection[object]'
    $Script:RowIndex = @{}
    foreach ($g in $keys) {
        $items = $groups[$g]
        $first = $true
        for ($i = 0; $i -lt $items.Count; $i += $per) {
            $n = [math]::Min($per, $items.Count - $i)
            $chunk = $items.GetRange($i, $n).ToArray()
            $hdr = ''; $hvis = 'Collapsed'; $hsub = ''
            if ($first -and $mode -ne 'None') { $hdr = $(if ($mode -eq 'Award') { ($g -split '\|', 2)[-1] } else { $g }); $hvis = 'Visible'; $hsub = '{0} film{1}' -f $items.Count, $(if ($items.Count -eq 1) { '' } else { 's' }) }
            $first = $false
            foreach ($c in $chunk) { $Script:RowIndex[$c.Key] = $rows.Count }
            $rows.Add([pscustomobject]@{ Header = $hdr; HeaderSub = $hsub; HeaderVis = $hvis; Items = $chunk; Cols = $per })
        }
    }
    $Script:Rows = $rows
    $UI.lbWall.ItemsSource = $rows
}

