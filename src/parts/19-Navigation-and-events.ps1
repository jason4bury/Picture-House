# Picture House, part 19 of 20: navigation and the window events.
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.

# =====================================================================================
#  Navigation
# =====================================================================================
$TabNames = @('Library', 'Collections', 'Tonight', 'People', 'Health', 'Upgrades', 'Stats', 'Utilities', 'Settings')
function Select-Tab([string]$name) {
    $i = [array]::IndexOf($TabNames, $name); if ($i -lt 0) { return }
    $nav = $UI['nav' + $name]
    if (-not $nav.IsChecked) { $nav.IsChecked = $true } else { On-TabShown $name }
}
function On-TabShown([string]$name) {
    $UI.tabs.SelectedIndex = [array]::IndexOf($TabNames, $name)
    switch ($name) {
        'Collections' { if ($Script:Dirty.Collections) { Refresh-Collections }; Start-CollFetch -Auto }
        'Tonight'     { Update-PickPoolText }
        'People'      { if ($Script:Dirty.People -or -not $UI.lbPeople.ItemsSource) { Refresh-People } }
        'Health'      { if ($Script:Dirty.Health) { Run-Health } }
        'Upgrades'    { Set-DetailOpen $false; Refresh-Upgrades; Refresh-Picks; if (-not $Script:RadarrMovies) { Start-RadarrMoviesFetch -Quiet }; Start-PicksCheck; Set-PicksPace }
        'Stats'       { Set-DetailOpen $false; if ($Script:Dirty.Stats) { Refresh-Stats }; if ($UI.rbStatsYear.IsChecked) { Refresh-Year } }
        'Settings'    { Load-SettingsUi }
    }
}
foreach ($t in $TabNames) {
    $UI['nav' + $t].Tag = $t
    $UI['nav' + $t].Add_Checked({ On-TabShown ([string]$this.Tag) })
}

function Refresh-Everything {
    Rebuild-Views
    Refresh-Rail
    Refresh-FilterCombos
    Apply-Filter
    Refresh-Totals
    $cur = $TabNames[$UI.tabs.SelectedIndex]
    if ($cur -ne 'Library' -and $cur -ne 'Settings') { On-TabShown $cur }
    if ($Script:CurKey -and -not $Script:Lib.ContainsKey($Script:CurKey)) { Show-Detail $null }
}

# =====================================================================================
#  Rail events
# =====================================================================================
$UI.lbSmart.Add_SelectionChanged({
    if ($Script:Loading -or -not $UI.lbSmart.SelectedItem) { return }
    $Script:Loading = $true; $UI.lbShelves.SelectedIndex = -1; $Script:Loading = $false
    $id = $UI.lbSmart.SelectedItem.Id
    $Script:CurShelf = @{ Kind = 'smart'; Id = $id }
    $Script:Loading = $true
    if ($id -eq 'recent') { $UI.cbSort.SelectedItem = 'Recently added' }
    elseif ($id -eq 'played') { $UI.cbSort.SelectedItem = 'Recently played' }
    elseif ($id -eq 'list') { $UI.cbSort.SelectedItem = 'Added to watchlist' }
    $Script:Loading = $false
    Select-Tab 'Library'
    Apply-Filter
})
$UI.lbShelves.Add_SelectionChanged({
    if ($Script:Loading -or -not $UI.lbShelves.SelectedItem) { return }
    $Script:Loading = $true; $UI.lbSmart.SelectedIndex = -1; $Script:Loading = $false
    $Script:CurShelf = @{ Kind = 'shelf'; Id = $UI.lbShelves.SelectedItem.Id }
    Select-Tab 'Library'
    Apply-Filter
})
$UI.lbShelves.Add_PreviewMouseRightButtonUp({
    param($s, $e)
    $item = Get-FromSource $e.OriginalSource 'Kind'
    if (-not $item) { return }
    $e.Handled = $true
    $cm = New-Object Windows.Controls.ContextMenu
    $Script:ShelfCtx = $item
    $mi = New-Object Windows.Controls.MenuItem; $mi.Header = 'Open this folder on the NAS'
    $mi.Add_Click({ if ($Script:ShelfCtx.Path) { Start-Process explorer.exe -ArgumentList ('"' + $Script:ShelfCtx.Path + '"') } }); [void]$cm.Items.Add($mi)
    $mi = New-Object Windows.Controls.MenuItem; $mi.Header = 'Roll the dice on this shelf'
    $mi.Add_Click({ Select-Tab 'Tonight'; Fill-PickShelves ([string]$Script:ShelfCtx.Id); $Script:PickSkip = @(); $Script:PickKey = $null; Update-PickPoolText; Start-Spin }); [void]$cm.Items.Add($mi)
    [void]$cm.Items.Add((New-Object Windows.Controls.Separator))
    $mi = New-Object Windows.Controls.MenuItem; $mi.Header = 'Hide this shelf'
    $mi.Add_Click({
        $n = [string]$Script:ShelfCtx.Id
        if (Ask "Hide the ‘$n’ shelf?`n`nIts films disappear from every list until you choose ‘Show all hidden shelves’ in Utilities. Nothing is deleted.") {
            $Settings.HiddenShelves = @(@($Settings.HiddenShelves) + $n | Select-Object -Unique)
            Save-Settings
            if ($Script:CurShelf.Id -eq $n) { $Script:CurShelf = @{ Kind = 'smart'; Id = 'all' } }
            Refresh-Everything
        }
    }); [void]$cm.Items.Add($mi)
    $cm.PlacementTarget = $UI.lbShelves; $cm.IsOpen = $true
})
$UI.btnScan.Add_Click({ Start-Scan })
$UI.btnMatchAll.Add_Click({ Start-Fetch -OnlyMissing })
$UI.btnCancel.Add_Click({ foreach ($j in @($Script:Jobs)) { $j.Sync.Cancel = $true }; Status 'Stopping…' })

# =====================================================================================
#  Library events
# =====================================================================================
Fill-Combo $UI.cbSort $SortNames ([string]$Settings.Sort)
Fill-Combo $UI.cbGroup $GroupNames ([string]$Settings.Group)
Fill-Combo $UI.cbCollFilter @('All collections', 'Incomplete', 'Complete', 'Not checked yet') 'All collections'
if ($Settings.View -eq 'List') { $UI.rbList.IsChecked = $true }

$UI.cbSort.Add_SelectionChanged({ if (-not $Script:Loading) { $Settings.Sort = [string]$UI.cbSort.SelectedItem; Apply-Filter } })
$UI.cbGroup.Add_SelectionChanged({ if (-not $Script:Loading) { $Settings.Group = [string]$UI.cbGroup.SelectedItem; Apply-Filter } })
foreach ($c in @('cbGenre', 'cbDecade', 'cbRes')) { $UI[$c].Add_SelectionChanged({ if (-not $Script:Loading) { Apply-Filter } }) }
foreach ($c in @('tgUnwatched', 'tgFavs', 'tgList', 'tgNoInfo')) { $UI[$c].Add_Click({ Apply-Filter }) }
$UI.rbPosters.Add_Checked({ if (-not $Script:Loading) { $Settings.View = 'Posters'; Apply-Filter } })
$UI.rbList.Add_Checked({ if (-not $Script:Loading) { $Settings.View = 'List'; Apply-Filter } })
$UI.btnClearFilters.Add_Click({
    $Script:Loading = $true
    foreach ($c in @('tgUnwatched', 'tgFavs', 'tgList', 'tgNoInfo')) { $UI[$c].IsChecked = $false }
    foreach ($c in @('cbGenre', 'cbDecade', 'cbRes')) { $UI[$c].SelectedIndex = 0 }
    $UI.txtSearch.Text = ''
    $Script:Loading = $false
    Apply-Filter
})

$UI.icPeopleHits.Add_PreviewMouseLeftButtonUp({
    param($s, $e)
    $o = $e.OriginalSource
    while ($o -and -not ($o -is [Windows.Controls.Border] -and $o.Tag -is [string] -and ([string]$o.Tag).Contains('|'))) { $o = [Windows.Media.VisualTreeHelper]::GetParent($o) }
    if ($o) { $bits = ([string]$o.Tag).Split([char]'|', 2); Show-Person $bits[1] $bits[0] }
})

# search (debounced)
$Script:SearchTimer = New-Object Windows.Threading.DispatcherTimer
$Script:SearchTimer.Interval = [TimeSpan]::FromMilliseconds(280)
$Script:SearchTimer.Add_Tick({ $Script:SearchTimer.Stop(); if (-not $UI.navLibrary.IsChecked) { Select-Tab 'Library' }; Apply-Filter })
$UI.txtSearch.Add_TextChanged({
    $UI.txtSearchHint.Visibility = $(if ($UI.txtSearch.Text) { 'Collapsed' } else { 'Visible' })
    $UI.btnClearSearch.IsEnabled = [bool]$UI.txtSearch.Text
    if ($Script:Loading) { return }
    $Script:SearchTimer.Stop(); $Script:SearchTimer.Start()
})

# re-flow the wall when the window changes width
$Script:ResizeTimer = New-Object Windows.Threading.DispatcherTimer
$Script:ResizeTimer.Interval = [TimeSpan]::FromMilliseconds(150)
$Script:ResizeTimer.Add_Tick({
    $Script:ResizeTimer.Stop()
    $per = [int][math]::Max(1, [math]::Floor(($UI.lbWall.ActualWidth - 28) / 172))
    if ($per -ne $Script:PerRow -and $UI.lbWall.Visibility -eq 'Visible') { Render-Wall }
})
$UI.lbWall.Add_SizeChanged({ $Script:ResizeTimer.Stop(); $Script:ResizeTimer.Start() })

# clicking films anywhere (wall, people, collections)
$FilmClick = {
    param($s, $e)
    $v = Get-FromSource $e.OriginalSource 'IsFilm'
    if (-not $v) {
        $u = Get-FromSource $e.OriginalSource 'IsUpcoming'
        if ($u) { if ($e.ClickCount -ge 2) { Open-InRadarr $u; $e.Handled = $true } else { Status ("$($u.Title) — $($u.Sub)  ·  lands on $($u.Shelf)  ·  double-click to open in Radarr") } }
        return
    }
    if ($e.ClickCount -ge 2) { Invoke-Play $v.Key; $e.Handled = $true }
    else { Show-Detail $v.Key }
}
$FilmRightClick = {
    param($s, $e)
    $v = Get-FromSource $e.OriginalSource 'IsFilm'
    if (-not $v) { return }
    $e.Handled = $true
    $Script:CtxKey = $v.Key
    $cm = Build-FilmMenu $v.Key
    $cm.PlacementTarget = $s; $cm.IsOpen = $true
}
foreach ($c in @('lbWall', 'icPeopleFilms', 'icParts', 'icYearFilms')) {
    $UI[$c].Add_PreviewMouseLeftButtonDown($FilmClick)
    $UI[$c].Add_PreviewMouseRightButtonUp($FilmRightClick)
}
$UI.dgList.Add_SelectionChanged({ $it = $UI.dgList.SelectedItem; if ($it -and $it.IsFilm) { Show-Detail $it.Key } })
$UI.dgList.Add_MouseDoubleClick({ $it = $UI.dgList.SelectedItem; if (-not $it) { return }; if ($it.IsFilm) { Invoke-Play $it.Key } elseif ($it.IsUpcoming) { Open-InRadarr $it } })
$UI.dgList.Add_PreviewMouseRightButtonUp($FilmRightClick)

# =====================================================================================
#  Film panel events
# =====================================================================================
$UI.btnCloseDetail.Add_Click({ Set-DetailOpen $false })
$UI.bdDetailPoster.Add_MouseLeftButtonUp({ if ($Script:CurKey) { Show-BigPoster $Script:CurKey } })
$UI.gridBigPoster.Add_MouseLeftButtonUp({ Hide-BigPoster })
$UI.btnShowDetail.Add_Click({
    if ($UI.colDetail.Width.Value -ge 10) { Set-DetailOpen $false }
    elseif ($Script:CurKey) { Set-DetailOpen $true }
    else { Status 'Click a poster to see its details.' }
})
$UI.btnPlay.Add_Click({ if ($Script:CurKey) { Invoke-Play $Script:CurKey } })
$UI.tgWatched.Add_Click({ if ($Script:CurKey) { Set-UserFlag $Script:CurKey 'Watched' ([bool]$UI.tgWatched.IsChecked) } })
$UI.tgFav.Add_Click({ if ($Script:CurKey) { Set-UserFlag $Script:CurKey 'Fav' ([bool]$UI.tgFav.IsChecked) } })
$UI.tgWatchlist.Add_Click({ if ($Script:CurKey) { Set-UserFlag $Script:CurKey 'Watchlist' ([bool]$UI.tgWatchlist.IsChecked) } })
$UI.btnFolder.Add_Click({ if ($Script:CurKey) { Open-FilmFolder $Script:CurKey } })
# the film panel's More menu: the less-used actions, one click away
$UI.btnMore.Add_Click({
    if (-not $Script:CurKey) { return }
    $cm = New-Object Windows.Controls.ContextMenu
    $add = {
        param($text, $btn, [string]$glyph)
        if (-not $btn -or $btn.Visibility -ne 'Visible' -or -not $btn.IsEnabled) { return }
        $mi = New-Object Windows.Controls.MenuItem; $mi.Header = $text; $mi.Tag = $btn
        $ic = New-Object Windows.Controls.TextBlock; $ic.Text = $glyph; $ic.FontFamily = 'Segoe Fluent Icons, Segoe MDL2 Assets'; $ic.FontSize = 14
        $ic.Foreground = (New-Object Windows.Media.BrushConverter).ConvertFromString($(if ($Script:PHDark) { '#8CC9C3' } else { '#173F3E' })); $mi.Icon = $ic
        $mi.Add_Click({ $b = $this.Tag; if ($b -eq $UI.btnMove) { Show-MoveMenu $Script:CurKey $UI.btnMore } else { $b.RaiseEvent((New-Object Windows.RoutedEventArgs ([Windows.Controls.Button]::ClickEvent))) } })
        [void]$cm.Items.Add($mi)
    }
    $hasTrailer = ([string]$UI.btnTrailer.Content).StartsWith([string][char]0x25B6)
    & $add $(if ($hasTrailer) { 'Watch the trailer' } else { 'Find a trailer' }) $UI.btnTrailer ([string][char]0xE768)
    & $add 'Open folder on the NAS' $UI.btnFolder ([string][char]0xE8B7)
    [void]$cm.Items.Add((New-Object Windows.Controls.Separator))
    & $add 'TMDb page' $UI.btnTmdb ([string][char]0xE8A7)
    & $add 'IMDb page' $UI.btnImdb ([string][char]0xE8A7)
    [void]$cm.Items.Add((New-Object Windows.Controls.Separator))
    & $add 'Refresh film info' $UI.btnFetchOne ([string][char]0xE72C)
    & $add 'Fix match…' $UI.btnFixMatch ([string][char]0xE721)
    & $add 'Move to shelf…' $UI.btnMove ([string][char]0xE8DE)
    $cm.PlacementTarget = $UI.btnMore; $cm.Placement = 'Bottom'; $cm.IsOpen = $true
})
$UI.btnTrailer.Add_Click({ if ($Script:CurKey) { Open-Trailer $Script:CurKey } })
$UI.btnTmdb.Add_Click({ if ($Script:CurKey) { Open-Tmdb $Script:CurKey } })
$UI.btnImdb.Add_Click({ if ($Script:CurKey) { Open-Imdb $Script:CurKey } })
$UI.btnFetchOne.Add_Click({ if ($Script:CurKey) { Start-Fetch -Keys @($Script:CurKey) } })
$UI.btnFixMatch.Add_Click({ if ($Script:CurKey) { Show-FixMatch $Script:CurKey } })
$UI.btnMove.Add_Click({ if ($Script:CurKey) { Show-MoveMenu $Script:CurKey $UI.btnMove } })
$UI.bdDetailShelf.Add_MouseLeftButtonUp({
    if (-not $Script:CurKey) { return }
    $Script:CurShelf = @{ Kind = 'shelf'; Id = $Script:ViewByKey[$Script:CurKey].Shelf }
    Refresh-Rail; Select-Tab 'Library'; Apply-Filter
})
$UI.bdCollection.Add_MouseLeftButtonUp({
    if (-not $Script:CurKey) { return }
    $v = $Script:ViewByKey[$Script:CurKey]
    Select-Tab 'Collections'
    if ($Script:Dirty.Collections) { Refresh-Collections }
    $UI.cbCollFilter.SelectedIndex = 0
    $hit = @($UI.lbColls.Items | Where-Object { $_.Id -eq $v.CollectionId })
    if ($hit.Count) { $UI.lbColls.SelectedItem = $hit[0]; $UI.lbColls.ScrollIntoView($hit[0]) }
})
for ($i = 1; $i -le 5; $i++) {
    $UI["star$i"].Add_MouseLeftButtonUp({
        if (-not $Script:CurKey) { return }
        $n = [int]$this.Tag
        $cur = $Script:ViewByKey[$Script:CurKey].MyRating
        if ($n -eq $cur) { $n = 0 }
        Set-UserFlag $Script:CurKey 'MyRating' $n
    })
}
$UI.icCast.Add_PreviewMouseLeftButtonUp({
    param($s, $e)
    $p = Get-FromSource $e.OriginalSource 'IsPerson'
    if ($p) { Show-Person $p.Name 'Actors' }
})
$UI.txtNotes.Add_LostFocus({
    if (-not $Script:CurKey) { return }
    $u = Get-User $Script:CurKey -Create
    if ([string]$u['Notes'] -ne $UI.txtNotes.Text) { $u['Notes'] = $UI.txtNotes.Text; Save-User; Status 'Note saved.' }
})

# =====================================================================================
#  Collections / Tonight / People / Health / Stats events
# =====================================================================================
$UI.cbCollFilter.Add_SelectionChanged({ if (-not $Script:Loading) { Refresh-Collections } })
$UI.lbColls.Add_SelectionChanged({ Show-Collection $UI.lbColls.SelectedItem })
foreach ($rb in @($UI.rbUp1080, $UI.rbUp4K, $UI.rbUpDupes)) { $rb.Add_Checked({ if (-not $Script:Loading) { Refresh-Upgrades } }) }
$UI.btnUpRadarr.Add_Click({ Start-RadarrMoviesFetch; Start-PicksCheck })
$UI.icPicks.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent, [Windows.RoutedEventHandler]{
    param($s, $e)
    $b = $e.OriginalSource
    if (-not ($b -is [Windows.Controls.Button] -and $b.Tag)) { return }
    $bits = ([string]$b.Tag).Split([char]'|', 2)
    if ($bits[0] -eq 'import') { Invoke-ImportAnyway ([int]$bits[1]) } elseif ($bits[0] -eq 'forget') { Remove-Pick ([int]$bits[1]) }
})
$UI.rbStatsAll.Add_Checked({ $UI.spYear.Visibility = 'Collapsed'; $UI.spStatsAll.Visibility = 'Visible'; $UI.txtStatsTitle.Text = 'The numbers' })
$UI.rbStatsYear.Add_Checked({ $UI.spStatsAll.Visibility = 'Collapsed'; $UI.spYear.Visibility = 'Visible'; $UI.txtStatsTitle.Text = 'Year in review'; Refresh-Year })
$UI.cbYear.Add_SelectionChanged({ if (-not $Script:Loading -and $UI.cbYear.SelectedItem) { Refresh-Year } })
$UI.btnYearExport.Add_Click({ Export-YearHtml })
$UI.lbUpgrades.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent, [Windows.RoutedEventHandler]{
    param($s, $e)
    $b = $e.OriginalSource
    if ($b -is [Windows.Controls.Button] -and $b.Tag) { Invoke-UpgradeButton ([string]$b.Tag) }
})
$UI.btnCollRefresh.Add_Click({ Start-CollFetch; Start-AwardsFetch })
$UI.icParts.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent, [Windows.RoutedEventHandler]{
    param($s, $e)
    $b = $e.OriginalSource
    if ($b -is [Windows.Controls.Button] -and $b.Tag) { Invoke-PartButton ([string]$b.Tag) }
})

foreach ($wp in @($UI.wpPickLen, $UI.wpPickEra, $UI.wpPickFrom)) { foreach ($rb in $wp.Children) { $rb.Add_Checked({ On-PickFilterChanged }) } }
$UI.bdDice.Add_MouseLeftButtonUp({ Start-Spin })
$UI.btnPickReset.Add_Click({ Reset-PickChoices })
$UI.btnPickPlay.Add_Click({ if ($Script:PickKey) { Invoke-Play $Script:PickKey } })
$UI.btnPickDetail.Add_Click({ if ($Script:PickKey) { Show-Detail $Script:PickKey } })
$UI.btnPickList.Add_Click({ if ($Script:PickKey) { Set-UserFlag $Script:PickKey 'Watchlist' $true; $UI.btnPickList.Content = '⌚  On your watchlist' } })
$UI.bdPickPoster.Add_MouseLeftButtonUp({ if ($Script:PickKey -and -not $Script:DiceTimer.IsEnabled) { Show-Detail $Script:PickKey } })
$UI.icPickAlt.Add_PreviewMouseLeftButtonUp({
    param($s, $e)
    if ($Script:DiceTimer.IsEnabled) { return }
    $o = $e.OriginalSource
    while ($o -and -not ($o -is [Windows.Controls.Border] -and $o.Tag -is [string] -and $o.Tag)) { $o = [Windows.Media.VisualTreeHelper]::GetParent($o) }
    if ($o) { Swap-PickAlt ([string]$o.Tag) }
})

$UI.rbActors.Add_Checked({ if (-not $Script:Loading) { Refresh-People } })
$UI.rbDirectors.Add_Checked({ if (-not $Script:Loading) { Refresh-People } })
$UI.rbPplCount.Add_Checked({ if (-not $Script:Loading) { Refresh-People } })
$UI.rbPplDone.Add_Checked({ if (-not $Script:Loading) { Refresh-People } })
$UI.chkPeopleMulti.Add_Click({ Refresh-People })
$Script:PeopleTimer = New-Object Windows.Threading.DispatcherTimer
$Script:PeopleTimer.Interval = [TimeSpan]::FromMilliseconds(250)
$Script:PeopleTimer.Add_Tick({ $Script:PeopleTimer.Stop(); Refresh-People })
$UI.btnClearSearch.Add_Click({ $UI.txtSearch.Text = ''; [void]$UI.txtSearch.Focus() })
$UI.txtPeopleSearch.Add_TextChanged({ $UI.btnClearPeopleSearch.IsEnabled = [bool]$UI.txtPeopleSearch.Text; $Script:PeopleTimer.Stop(); $Script:PeopleTimer.Start() })
$UI.btnClearPeopleSearch.Add_Click({ $UI.txtPeopleSearch.Text = ''; [void]$UI.txtPeopleSearch.Focus() })
$UI.txtPeopleSearch.Add_PreviewKeyDown({ $e = $args[1]; if ($e.Key -eq 'Escape' -and $UI.txtPeopleSearch.Text) { $e.Handled = $true; $UI.txtPeopleSearch.Text = '' } })
$UI.btnBioMore.Add_Click({
    if ($UI.txtPersonBio.MaxHeight -lt 10000) { $UI.txtPersonBio.MaxHeight = [double]::PositiveInfinity; $UI.btnBioMore.Content = 'Show less' }
    else { $UI.txtPersonBio.MaxHeight = 120; $UI.btnBioMore.Content = 'Read more' }
})
$UI.btnPersonTmdb.Add_Click({ if ($Script:PersonLinks.Tmdb) { Open-Url "https://www.themoviedb.org/person/$($Script:PersonLinks.Tmdb)" } })
$UI.btnPersonImdb.Add_Click({ if ($Script:PersonLinks.Imdb) { Open-Url "https://www.imdb.com/name/$($Script:PersonLinks.Imdb)/" } })
$UI.icPersonMore.AddHandler([Windows.Controls.Primitives.ButtonBase]::ClickEvent, [Windows.RoutedEventHandler]{
    param($s, $e)
    $b = $e.OriginalSource
    if ($b -is [Windows.Controls.Button] -and $b.Tag) { Invoke-PartButton ([string]$b.Tag) }
})
$UI.lbPeople.Add_SelectionChanged({
    if ($Script:Loading -or -not $UI.lbPeople.SelectedItem) { return }
    Show-Person $UI.lbPeople.SelectedItem.Name $(if ($UI.rbDirectors.IsChecked) { 'Directors' } else { 'Actors' })
})

$UI.btnHealthRun.Add_Click({ Run-Health; Status "Health check: $($Script:HealthRows.Count) things to look at." })
$UI.btnHealthRadarr.Add_Click({ Compare-Radarr })
$UI.btnHealthExport.Add_Click({ Export-HealthCsv })
$UI.btnHealthHtml.Add_Click({ Export-HealthHtml })
$UI.cbHealthFilter.Add_SelectionChanged({ if (-not $Script:Loading) { Apply-HealthFilter } })
$UI.dgHealth.Add_SelectionChanged({ $r = $UI.dgHealth.SelectedItem; if ($r -and $r.Key -and $Script:Lib.ContainsKey($r.Key)) { Show-Detail $r.Key } })
$UI.dgHealth.Add_MouseDoubleClick({
    $r = $UI.dgHealth.SelectedItem; if (-not $r) { return }
    if ($r.Key -and $Script:Lib.ContainsKey($r.Key)) { Open-FilmFolder $r.Key }
    elseif ($r.Path -and (Test-Path -LiteralPath $r.Path)) { Start-Process explorer.exe -ArgumentList ('"' + $r.Path + '"') }
})

$UI.btnExportHtml.Add_Click({ Export-HtmlCatalogue })
$UI.btnUtilHealthHtml.Add_Click({ Export-HealthHtml })
$UI.btnUtilRefetch.Add_Click({
    if ($Script:Lib.Count -eq 0) { return }
    if (Ask "Fetch the details for all $($Script:Lib.Count) films again from TMDb?`n`nIt runs in the background and takes a minute or two. Your ratings, notes and watched history aren't touched.") {
        $Script:MatchFail = @{}
        Start-Fetch -Keys @($Script:Lib.Keys)
    }
})
$UI.btnUtilLog.Add_Click({ if (Test-Path -LiteralPath $Files.Log) { Start-Process notepad.exe -ArgumentList ('"' + $Files.Log + '"') } else { Tell 'The log is empty — nothing has gone wrong yet.' } })
$UI.btnUtilBackup.Add_Click({ Backup-PictureHouse })
$UI.btnUtilRestore.Add_Click({ Restore-PictureHouse })
$UI.btnUtilSend.Add_Click({ Export-ForOtherPc })
$UI.btnUtilBring.Add_Click({ Import-FromOtherPc })
$UI.btnUtilPrint.Add_Click({ Show-PrintList })
$UI.btnClearAll.Add_Click({ Clear-AllData })
$UI.btnClearSettings.Add_Click({ Clear-AllSettings })
$UI.btnExportCsv.Add_Click({ Export-Csv-Library })

# =====================================================================================
#  Settings events
# =====================================================================================
$UI.btnRootAdd.Add_Click({
    $p = $UI.txtRootAdd.Text.Trim().Trim('"').TrimEnd('\')
    if (-not $p) { return }
    if (-not (Test-Path -LiteralPath $p)) { if (-not (Ask "I can't see $p right now.`n`nAdd it anyway? (Fine if the NAS is just asleep.)")) { return } }
    $UI.lbRoots.ItemsSource = @(@($UI.lbRoots.Items | ForEach-Object { [string]$_ }) + $p | Select-Object -Unique)
    $UI.txtRootAdd.Text = ''
})
$UI.btnRootBrowse.Add_Click({
    $fb = New-Object HomeTools.FolderDialog
    $fb.Description = 'Pick the NAS folder that holds your film shelves'
    $fb.ShowNewFolderButton = $false
    if ($fb.ShowDialog() -eq 'OK') { $UI.txtRootAdd.Text = $fb.SelectedPath }
})
$UI.btnRootRemove.Add_Click({
    $sel = $UI.lbRoots.SelectedItem; if (-not $sel) { return }
    $UI.lbRoots.ItemsSource = @($UI.lbRoots.Items | Where-Object { $_ -ne $sel } | ForEach-Object { [string]$_ })
})
$UI.btnPlayerBrowse.Add_Click({
    $d = New-Object Microsoft.Win32.OpenFileDialog
    $d.Filter = 'Programs|*.exe'; $d.Title = 'Choose your video player'
    if ($d.ShowDialog($Window)) { $UI.txtPlayer.Text = $d.FileName }
})
$UI.btnPlayerDetect.Add_Click({
    $z = Find-ZoomPlayer
    if ($z) { $UI.txtPlayer.Text = $z; Status "Found Zoom Player: $z" } else { Tell "I couldn't find Zoom Player in the usual places — use Browse… to point at zplayer.exe." }
})
$UI.btnTmdbTest.Add_Click({
    $k = $UI.pwTmdb.Password.Trim(); if (-not $k) { Tell 'Paste your TMDb key first.'; return }
    $Window.Cursor = [Windows.Input.Cursors]::Wait
    try { $r = PH-Tmdb $k '/movie/603' @{ language = $Settings.Language }; if ($r -and $r.title) { Tell "TMDb is happy — test lookup returned ‘$($r.title)’." } else { Tell 'TMDb answered, but oddly. Check the key.' 'Warning' } }
    catch { Tell ("TMDb said no:`n" + $_.Exception.Message) 'Warning' }
    finally { $Window.Cursor = $null }
})
$UI.btnTmdbGetKey.Add_Click({
    Tell "Your browser will open TMDb's API page.`n`n1. Sign in, or create a free account (the Join button).`n2. Under Settings → API, create a key if you don't have one — choose Developer / personal use.`n3. Copy either the API Key or the longer API Read Access Token and paste it here, then press Test."
    Open-Url 'https://www.themoviedb.org/settings/api'
})
$UI.btnSeerrTest.Add_Click({
    $Settings.SeerrUrl = Normalize-ServiceUrl $UI.txtSeerrUrl.Text; $UI.txtSeerrUrl.Text = $Settings.SeerrUrl
    $Settings.SeerrKey = $UI.pwSeerr.Password.Trim()
    Test-Seerr
})
$UI.btnRadarrTest.Add_Click({
    $Settings.RadarrUrl = Normalize-ServiceUrl $UI.txtRadarrUrl.Text; $UI.txtRadarrUrl.Text = $Settings.RadarrUrl; $Settings.RadarrKey = $UI.pwRadarr.Password.Trim()
    Test-Radarr
})
$UI.btnRadarrLoad.Add_Click({
    $Settings.RadarrUrl = Normalize-ServiceUrl $UI.txtRadarrUrl.Text; $UI.txtRadarrUrl.Text = $Settings.RadarrUrl; $Settings.RadarrKey = $UI.pwRadarr.Password.Trim()
    [void](Load-RadarrOptions)
})
$UI.btnSaveSettings.Add_Click({ $changed = Save-SettingsUi; Refresh-Everything; if ($changed -and (Ask 'Your NAS folders changed. Rescan now?')) { Start-Scan } })
$UI.btnSaveScan.Add_Click({ [void](Save-SettingsUi); Start-Scan })
$UI.btnOpenData.Add_Click({ Start-Process explorer.exe -ArgumentList ('"' + $DataDir + '"') })
$UI.btnUnhide.Add_Click({ $Settings.HiddenShelves = @(); Save-Settings; Refresh-Everything; Status 'All shelves are visible again.' })
$UI.txtAbout.Text = $AboutText
$UI.btnAbout.Add_Click({ Show-About })

