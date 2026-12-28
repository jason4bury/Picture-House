# Picture House, part 20 of 20: Help, the keyboard and start-up and shut-down.
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.

# =====================================================================================
#  Help
# =====================================================================================
$HelpText = @'
=== Getting started
## Getting started
1. Settings → add the NAS folder that holds your film folders (e.g. \\NAS\video\Films) → Save and rescan.
2. Each folder inside it becomes a shelf in the left rail. Folders inside a shelf that don't hold a film of their own become sub-shelves.
3. Paste your TMDb key in Settings ("Get a free API key" opens the TMDb page where you make one), then press "Fetch missing film info" for posters, plots, cast and more. (If Radarr, Jellyfin or Plex already wrote .nfo files and poster.jpg beside your films, those are used straight away.)
4. Film info comes in the language and region Windows uses; Settings changes them.
5. Folders named in Settings → Folders to ignore (none to begin with) are skipped everywhere.

=== Films
## The poster wall
- Click a poster to open it in the film panel, which slides in on the right (✕ or the panel button hides it again); double-click to play it.
- Right-click a poster for everything else: watched, favourite, watchlist, open folder, fix match, move to another shelf.
- Sort, group (by shelf, decade, letter or genre) and filter with the controls above the wall. ▦ / ☰ switches between posters and a list.
- Unwatched, ♥ Favourites, ⌚ Watchlist and Missing info (films with no info from TMDb yet) show only those films; the genre, decade and quality boxes next to them narrow it further. Clear filters puts them all back.
- The search box looks through titles, years, genres, directors, cast and collection names. Clear (or Esc) empties it. Anyone whose name matches shows in a People strip above the films — click them to open their page.

## Film panel
- Click a cast member or director to open them in People, with their TMDb profile (photo, biography, birth date) and the other films of theirs you don't have yet — send any of those to Radarr or Seerr.
- The Actors list leaves out producers, writers and crew who only had a small part — TMDb says what each person is mainly known for.
- Those details are fetched automatically in the background (most-seen people first, refreshed every 90 days), so they're usually there before you click. Cancel in the bottom-right stops it; it carries on next time.
- Play, Watched, Favourite and Watchlist sit at the top of the film panel; More ▾ has the trailer, open folder, TMDb / IMDb, refresh info, fix match and move to shelf.
- Click the poster in the film panel to see it full size (Esc or a click closes it).
- Stars are your own rating (click the same star again to clear it). Notes save when you click away.
- Click a genre to filter by it, a director or cast member to open them in People, or the shelf badge to jump to that shelf.
- "Fix match…" lets you search TMDb yourself, or paste a TMDb ID / IMDb tt-number, when the automatic match is wrong. Clear empties its search box.
- "Move to shelf" moves the film's folder to a different shelf folder on the NAS (same share only — you confirm every move).

=== People and awards
## People — how complete are you?
- Each person shows how many of their films you have: "You have 6 of the 14 films they directed · 43%", with a bar. For actors it counts their better-known films (20+ votes on TMDb), leaving out documentaries and "Himself" cameos.
- The list shows the same "6 of 14" under each name. Sort → "Most complete" puts the people you're closest to finishing at the top (people with fewer than 3 films go to the bottom so a single film doesn't count as 100%).
- Actors and Directors switch the list; Sort → "Most films" puts the people you have the most films of at the top.
- The box above the list finds a person by name. Clear (or Esc) empties it.
- On a person's page, Read more shows the whole biography, and TMDb ↗ / IMDb ↗ open their page there.

## Award winners
- "Award winners" in the rail lists your films that won or were nominated for an Oscar, BAFTA or Golden Globe, grouped Oscar winners → BAFTA winners → Golden Globe winners → nominees. The film panel shows exactly which awards.
- Collections has two extra lists at the top: every Oscar Best Picture winner and every BAFTA Best Film winner — what you have in colour, the rest dimmed with + Radarr / Seerr buttons.
- The information comes from Wikidata (free, no key) and is re-checked every two weeks or when you add films.

## Collections
- Collections are checked against TMDb automatically (at start-up, after fetching film info, and when you open the tab). "Check TMDb" forces a full refresh. Missing films are dimmed with a red MISSING tag: send them to Radarr (you choose which genre folder it goes in) or to Seerr. With a Seerr API key in Settings the Seerr button requests the film straight away; without one it opens the film's Seerr page.

=== Tonight's pick
## Tonight's pick
- Pick a shelf, length, era and where from (unwatched, watchlist, favourites or anything), then click the dice. The count top-right shows how many films are in the hat. Watchlist, favourite and better-rated films get a few extra chances.
- Length: Any, Under 1h 40, Under 2h or A long one (2h+). Era: Any, Classic (before 1970), 70s, 80s, 90s, 2000s, 2010s or New (2020 on). From: Haven't watched, My watchlist, Favourites or Anything.
- ▶ Play it plays the pick, ⌚ Save to watchlist adds it to your watchlist, and Details opens it in the film panel.
- Reset choices (under the chips) puts every chip back to the start: any shelf, length and era, films you haven't watched.
- Rolling again means "not that one tonight" — it won't come up again until you change a filter.
- Under the pick, "Or maybe" shows three runners-up; click one to swap it in. Click the poster for the film panel.
- Right-click a shelf in the left rail → "Roll the dice on this shelf".

=== Stats
## Stats
- "★ Year in review" (next to the Stats title) picks a year: films watched, hours, favourite shelf and genre, busiest month, longest film, your top-rated, faces you saw most, and every film you watched in order. "Export as a web page" saves a shareable page. It uses the date you marked each film as watched.
- All time shows every year together; ★ Year in review shows one year.
- Number cards along the top, then charts. Hover over any slice, column or bar for the exact figures.
- Click a shelf slice or a "watched" bar to open that shelf, a decade column to filter by decade, or a quality slice to list those films.

=== Radarr
## Coming soon
- Appears in the rail once Radarr is set up: films Radarr is waiting for that aren't out yet, grouped by month, with their cinema / digital / disc dates and a countdown. Double-click one to open it in Radarr.
- The dates under each poster say whether it's in cinemas yet; hover for cinema, digital and disc dates.
- Their empty folders on the NAS are not counted as problems. Once a release date passes and the film still hasn't arrived, Health lists it as "Released — still missing".

## Upgrades & duplicates
- Below 1080p, Below 4K and Duplicates list the copies below that quality and the films you have more than once, best copy first.
- "Check with Radarr" shows what Radarr thinks of each copy — whether its quality profile would upgrade it or is happy as it is.
- Nothing happens on its own. "Choose a copy…" asks Radarr for every copy your indexers have and lists them with size, quality, seeders and age (only copies labelled English) — sort by largest (the default) or smallest, set a maximum size, hide ones Radarr would refuse. Pick one (double-click or "Download this one"), confirm, and only that copy is downloaded; Radarr swaps it in when it finishes.
- Copies you pick are followed under "YOUR PICKS" at the top of Upgrades (downloading — % with a bar, updated every 10 seconds while you're on that page, then swapped in). If Radarr finishes the download but holds it back (for example "not an upgrade"), a card pops up with "Import it anyway": one click imports that one file for that one film — your Radarr settings aren't changed. Radarr removes the old copy when it swaps. Stop following takes a pick off the list here (nothing changes in Radarr).
- Add to Radarr shows for a film Radarr isn't following yet. Adding a film to Radarr offers the same choice: pick the copy yourself, let Radarr pick, or don't search yet.
- Nothing is ever deleted — duplicates just get "Open folder". Details opens the film in the film panel.

=== Health
## Health
- Finds films with no info or poster, names without a year, wrong-looking matches, duplicates, SD copies, split files and loose files.
- "Run checks" looks again, and the box above the list shows one kind of problem at a time. "Export CSV" saves the list as a spreadsheet.
- "Export HTML report" saves a tidy, searchable web page of every issue (grouped, with counts) and opens it in your browser.
- "Compare with Radarr" lists films Radarr thinks are missing but are on the NAS, and films on the NAS Radarr isn't tracking.

=== Settings
## Radarr and Seerr (in Settings)
- Whenever you send something to Radarr or Seerr, a card pops up in the bottom-right saying what happened. After a search, Picture House watches Radarr for a minute or two and tells you whether it grabbed something (and which copy) or found nothing better.
- "Test Radarr" / "Test Seerr" check the address and API key. Test Radarr also lists its root folders with free space and any Radarr health warnings.
- "Load quality profiles" fills in the default download quality used when you send a film to Radarr.
- When you send a film to Radarr (+ Radarr in Collections) you're asked which folder (genre shelf) it should go in — there's no default, so it always lands where you choose.

## Settings
- Film folders on the NAS: type a folder and press Add, or Browse… to pick one; Remove selected takes the selected one off the list. Save settings keeps your changes; Save and rescan also rescans the NAS.
- "Read .nfo files and local artwork…" uses the .nfo files and posters that Radarr, Jellyfin or Plex left beside your films.
- Playing films: leave it blank to use Windows' usual player, or Browse… to choose one. Find Zoom Player fills it in when Zoom Player is installed. "Mark a film as watched when I press Play" does just that.
- TMDb: Test checks your key. "After a rescan, fetch info for new films automatically" saves pressing "Fetch missing film info".
- Settings → Look chooses Light (the cream look), Dark, or the same as Windows. The new look is used the next time Picture House starts.

## Keys
- Ctrl+F: search.
- F5: rescan.
- Esc: clear search.
- Ctrl+P: play the open film.

=== Utilities
## Utilities
- Export web catalogue, Export CSV (a spreadsheet) and Export health report save your library as files. Refresh all fetches every film's info again from TMDb. Show all hidden shelves brings back the shelves you've hidden, Open the log opens it in Notepad, and Open data folder opens the data folder.
- Printable list: pick a shelf (or the whole collection), what to show (all, not watched, watched, watchlist, favourites), how to sort and what each line shows (Group by shelf, Tick boxes to mark off and Two columns too), then press Make a list. It opens in your browser — press Print, or choose Save as PDF.
- Back up now saves your watched history, ratings, notes, settings and film info to one .zip.
- Restore…: choose a backup, compare it with what you have now, tick the parts to put back. Your current data is saved to the Backups folder first, then Picture House restarts with the backup.
- Move to my other PC: "Send to my other PC…" makes one file (watched history, ratings, notes, settings; keys and film list optional). On the other PC press "Bring in…" — it merges, so a film watched on either PC stays watched. Window size and other per-PC settings aren't copied, and a video player that isn't installed there is skipped. If you include the keys, keep the file private.

=== More
## About and version history
- The About button (next to Settings at the top) shows the version and credits. Its Version history… button opens the list in Settings, and Picture House on GitHub ↗ opens the app's page.
- Settings → Version history lists what changed in each version.

## Opening
- A small "Opening your film library…" card appears while Picture House loads — give it a few seconds rather than starting it again.
- If something stops it opening you'll get a message, and the reason is written to picture-house.log in the data folder.

## Start again
- Settings → Clear all data wipes what Picture House has stored (it offers a backup first) — your settings stay. Press "Rescan the NAS" afterwards.
- Settings → Clear settings resets every setting to first-run — your films, info and watched history stay.
- Neither ever deletes films or folders on the NAS.

## Where things live
Everything the app stores (settings and keys, cached posters, your ratings, logs and backups) is in %APPDATA%\Picture House — Utilities → Open data folder takes you there. Nothing is kept beside the app. The NAS is only read — apart from "Move to shelf".
'@
function Show-Help {
    <# Help, one page per topic (buttons along the top), in the app's own colours. -Topic opens a page, such as More. #>
    param([string]$Topic = 'Getting started')
    $res = $Window.Resources
    $w = New-Object Windows.Window
    $w.Title = "$AppName — help"; $w.Owner = $Window; $w.WindowStartupLocation = 'CenterOwner'; $w.ShowInTaskbar = $false
    $wa = [Windows.SystemParameters]::WorkArea
    $w.Width = [math]::Min(1100, $wa.Width * 0.95); $w.Height = [math]::Min(880, $wa.Height * 0.95)
    $w.Resources.MergedDictionaries.Add($res)
    $w.Background = $res['Paper']; $w.Foreground = $res['Ink']; $w.FontFamily = 'Segoe UI'; $w.FontSize = 14.5
    $dock = New-Object Windows.Controls.DockPanel; $dock.Margin = '28,20,28,18'
    $tabs = New-Object Windows.Controls.WrapPanel; $tabs.Margin = '0,0,0,14'
    [Windows.Controls.DockPanel]::SetDock($tabs, 'Top'); [void]$dock.Children.Add($tabs)
    $close = New-Object Windows.Controls.Button; $close.Content = 'Close'; $close.Style = $res['BtnPrimary']; $close.HorizontalAlignment = 'Right'; $close.Margin = '0,14,0,0'; $close.IsCancel = $true; $close.IsDefault = $true
    $close.Add_Click({ [Windows.Window]::GetWindow($this).Close() })
    [Windows.Controls.DockPanel]::SetDock($close, 'Bottom'); [void]$dock.Children.Add($close)
    $border = New-Object Windows.Controls.Border; $border.BorderBrush = $res['Line']; $border.BorderThickness = '0,1,0,0'; $border.Padding = '0,12,0,0'
    $scroll = New-Object Windows.Controls.ScrollViewer; $scroll.VerticalScrollBarVisibility = 'Auto'
    $hostPanel = New-Object Windows.Controls.StackPanel; $hostPanel.Margin = '0,0,14,0'; $hostPanel.MaxWidth = 880; $hostPanel.HorizontalAlignment = 'Left'
    $scroll.Content = $hostPanel; $border.Child = $scroll; [void]$dock.Children.Add($border)
    $w.Content = $dock
    [Windows.NameScope]::SetNameScope($w, (New-Object Windows.NameScope)); $w.RegisterName('HelpTabs', $tabs); $w.RegisterName('HelpHost', $hostPanel)
    $pages = [ordered]@{}
    $name = ''
    foreach ($line in ($HelpText -split "`r?`n")) {
        if ($line -match '^=== (.+)$') { $name = $Matches[1]; $pages[$name] = New-Object System.Collections.Generic.List[string]; continue }
        if ($name) { $pages[$name].Add($line) }
    }
    $state = @{ Res = $res; Pages = $pages; Host = $hostPanel; Scroll = $scroll; Buttons = @{} }
    $state.Show = {
        param($st, [string]$Page)
        $panel = $st.Host
        $panel.Children.Clear()
        foreach ($k in $st.Buttons.Keys) { $st.Buttons[$k].Style = $(if ($k -eq $Page) { $st.Res['BtnPrimary'] } else { $st.Res['BtnGhost'] }) }
        $title = New-Object Windows.Controls.TextBlock
        $title.Text = $Page; $title.FontFamily = 'Georgia'; $title.FontSize = 26; $title.Margin = '0,0,0,4'
        [void]$panel.Children.Add($title)
        foreach ($line in $st.Pages[$Page]) {
            if (-not $line.Trim()) { continue }
            $tb = New-Object Windows.Controls.TextBlock
            $tb.TextWrapping = 'Wrap'; $tb.LineHeight = 22
            if ($line -match '^## (.+)$') {
                $tb.Text = $Matches[1]; $tb.FontWeight = 'SemiBold'; $tb.FontSize = 16; $tb.Foreground = $st.Res['Accent']; $tb.Margin = '0,16,0,6'
                [void]$panel.Children.Add($tb); continue
            }
            $mark = ''
            if ($line -match '^(\d+)\. (.+)$') { $mark = "$($Matches[1])."; $line = $Matches[2] }
            elseif ($line -match '^- (.+)$') { $mark = [string][char]0x2022; $line = $Matches[1] }
            if ($mark) {
                $row = New-Object Windows.Controls.DockPanel
                $row.Margin = '6,2,0,4'
                $m = New-Object Windows.Controls.TextBlock
                $m.Text = $mark; $m.Width = 26; $m.Foreground = $st.Res['Accent']; $m.FontWeight = 'SemiBold'; $m.LineHeight = 22
                [Windows.Controls.DockPanel]::SetDock($m, 'Left')
                $tb.Text = $line
                [void]$row.Children.Add($m); [void]$row.Children.Add($tb)
                [void]$panel.Children.Add($row); continue
            }
            $tb.Text = $line; $tb.Margin = '0,0,0,6'
            [void]$panel.Children.Add($tb)
        }
        $st.Scroll.ScrollToTop()
    }
    foreach ($p in $pages.Keys) {
        $b = New-Object Windows.Controls.Button
        $b.Content = $p; $b.Margin = '0,0,8,8'; $b.MinWidth = 90; $b.Tag = @{ St = $state; Page = $p }
        $b.Add_Click({ & $this.Tag.St.Show $this.Tag.St $this.Tag.Page })
        $state.Buttons[$p] = $b
        [void]$tabs.Children.Add($b)
    }
    if (-not $pages.Contains($Topic)) { $Topic = @($pages.Keys)[0] }
    & $state.Show $state $Topic
    [void]$w.ShowDialog()
}
$UI.btnHelp.Add_Click({ Show-Help })

# =====================================================================================
#  Keyboard
# =====================================================================================
$Window.Add_PreviewKeyDown({
    param($s, $e)
    $ctrl = ([Windows.Input.Keyboard]::Modifiers -band [Windows.Input.ModifierKeys]::Control) -ne 0
    if ($ctrl -and $e.Key -eq 'F') { $UI.txtSearch.Focus(); $UI.txtSearch.SelectAll(); $e.Handled = $true }
    elseif ($e.Key -eq 'F5') { Start-Scan; $e.Handled = $true }
    elseif ($ctrl -and $e.Key -eq 'P' -and $Script:CurKey) { Invoke-Play $Script:CurKey; $e.Handled = $true }
    elseif ($e.Key -eq 'Escape' -and $UI.gridBigPoster.Visibility -eq 'Visible') { Hide-BigPoster; $e.Handled = $true }
    elseif ($e.Key -eq 'Escape' -and $UI.txtSearch.IsKeyboardFocused) { $UI.txtSearch.Text = ''; $e.Handled = $true }
})

# =====================================================================================
#  Start-up and shut-down
# =====================================================================================
# Open big — about 92% of the screen, centred — unless you've sized it yourself since 1.0.6
$wa = [Windows.SystemParameters]::WorkArea
$Script:DefaultW = [math]::Round($wa.Width * 0.92); $Script:DefaultH = [math]::Round($wa.Height * 0.92)
$w = $Script:DefaultW; $h = $Script:DefaultH
if ($Settings.WinCustom -and [int]$Settings.WinW2 -gt 900 -and [int]$Settings.WinH2 -gt 600) { $w = [math]::Min([int]$Settings.WinW2, $wa.Width); $h = [math]::Min([int]$Settings.WinH2, $wa.Height) }
$Window.WindowStartupLocation = 'Manual'
$Window.Width = $w; $Window.Height = $h
$Window.Left = $wa.Left + ($wa.Width - $w) / 2; $Window.Top = $wa.Top + ($wa.Height - $h) / 2
# Always open maximised (the size above is what you get if you un-maximise it)
$Window.WindowState = 'Maximized'


# Settings: three columns on wide screens, two on medium, one when narrow
function Set-SettingsCell($el, [int]$row, [int]$col, [bool]$gap) {
    [Windows.Controls.Grid]::SetRow($el, $row); [Windows.Controls.Grid]::SetColumn($el, $col)
    $el.Margin = New-Object Windows.Thickness 0, 0, $(if ($gap) { 18 } else { 0 }), 0
}
$UI.gridSettings.Add_SizeChanged({
    $w = $UI.gridSettings.ActualWidth
    $star = New-Object Windows.GridLength 1, ([Windows.GridUnitType]::Star); $zero = New-Object Windows.GridLength 0
    if ($w -ge 1700) {
        $UI.colSettings2.Width = $star; $UI.colSettings3.Width = $star
        Set-SettingsCell $UI.spSettingsLeft 0 0 $true; Set-SettingsCell $UI.spSettingsRight 0 1 $true; Set-SettingsCell $UI.spSettingsAbout 0 2 $false
    } elseif ($w -ge 980) {
        $UI.colSettings2.Width = $star; $UI.colSettings3.Width = $zero
        Set-SettingsCell $UI.spSettingsLeft 0 0 $true; Set-SettingsCell $UI.spSettingsRight 0 1 $false; Set-SettingsCell $UI.spSettingsAbout 1 1 $false
    } else {
        $UI.colSettings2.Width = $zero; $UI.colSettings3.Width = $zero
        Set-SettingsCell $UI.spSettingsLeft 0 0 $false; Set-SettingsCell $UI.spSettingsRight 1 0 $false; Set-SettingsCell $UI.spSettingsAbout 2 0 $false
    }
})

# Stats adapts to the space: 3 chart columns on wide layouts, fewer number cards per row when narrow
$UI.spStats.Add_SizeChanged({
    $w = $UI.spStats.ActualWidth
    $UI.ugCharts.Columns = $(if ($w -ge 1350) { 3 } else { 2 })
    $ug = $null
    try { $p = $UI.icStatCards.ItemContainerGenerator; if ($UI.icStatCards.Items.Count) { $c = $p.ContainerFromIndex(0); if ($c) { $ug = [Windows.Media.VisualTreeHelper]::GetParent($c) } } } catch { Write-Verbose ('layout nicety while resizing' + ': ' + $_.Exception.Message) }
    if ($ug -is [Windows.Controls.Primitives.UniformGrid]) { $ug.Columns = $(if ($w -lt 780) { 3 } else { 6 }) }
    # top lists: four across when wide, two when narrower
    try { if ($UI.icStatCharts.Items.Count) { $c2 = $UI.icStatCharts.ItemContainerGenerator.ContainerFromIndex(0); if ($c2) { $ug2 = [Windows.Media.VisualTreeHelper]::GetParent($c2); if ($ug2 -is [Windows.Controls.Primitives.UniformGrid]) { $ug2.Columns = $(if ($w -ge 1350) { 4 } else { 2 }) } } } } catch { Write-Verbose ('layout nicety while resizing' + ': ' + $_.Exception.Message) }
})
if (-not $Settings.PlayerPath) { $z = Find-ZoomPlayer; if ($z) { $Settings.PlayerPath = $z } }

function Select-AllFilms {
    $Script:CurShelf = @{ Kind = 'smart'; Id = 'all' }
    $Script:Loading = $true
    try {
        $UI.lbShelves.SelectedIndex = -1
        $hit = @($UI.lbSmart.Items | Where-Object { $_.Id -eq 'all' })
        if ($hit.Count) { $UI.lbSmart.SelectedItem = $hit[0] }
        if (-not $UI.navLibrary.IsChecked) { $UI.navLibrary.IsChecked = $true }
        $UI.tabs.SelectedIndex = 0
    } finally { $Script:Loading = $false }
    Apply-Filter
    if ($UI.lbWall.Items.Count) { $UI.lbWall.ScrollIntoView($UI.lbWall.Items[0]) }
}

$Window.Add_ContentRendered({
    Close-Splash
    try { $Window.Activate() | Out-Null } catch { Write-Verbose ('best effort' + ': ' + $_.Exception.Message) }   # make sure it comes to the front, not behind other windows
    Set-DetailOpen $false   # the panel slides in when you click a poster
    Refresh-Everything
    Select-AllFilms
    Start-UpcomingFetch
    Start-CollFetch -Auto
    Start-PeopleAuto
    Start-AwardsFetch -Auto
    $Script:PicksTimer.Start(); Start-PicksCheck
    try { Init-Dice } catch { Write-Log "Dice: $($_.Exception.Message)" }
    if ($Script:Lib.Count -eq 0) {
        if (@($Settings.Roots).Count -eq 0) { Select-Tab 'Settings'; Status 'Welcome to Picture House — add your NAS film folder to begin.' }
        else { Start-Scan }
    } else {
        $last = PH-Date $Settings.LastScan
        Status ("Ready. {0:N0} films on the shelves." -f $Script:Lib.Count)
        if ($last -lt (Get-Date).AddHours(-12)) { Start-Scan }
    }
})

$Window.Add_Closing({
    if ($Script:NoSaveOnClose) { foreach ($j in @($Script:Jobs)) { $j.Sync.Cancel = $true }; return }   # a restore or import just replaced the files — don't save over them
    try {
        if ($UI.txtNotes.IsKeyboardFocused -and $Script:CurKey) { $u = Get-User $Script:CurKey -Create; $u['Notes'] = $UI.txtNotes.Text }
        foreach ($j in @($Script:Jobs)) { $j.Sync.Cancel = $true }
        $Settings.WinMax2 = ($Window.WindowState -eq 'Maximized')
        if ($Window.WindowState -eq 'Normal') {
            $cw = [int]$Window.ActualWidth; $ch = [int]$Window.ActualHeight
            # only remember a size you chose yourself; otherwise keep opening at the big default
            $Settings.WinCustom = ([math]::Abs($cw - $Script:DefaultW) -gt 30 -or [math]::Abs($ch - $Script:DefaultH) -gt 30)
            $Settings.WinW2 = $cw; $Settings.WinH2 = $ch
        }
        Save-Settings; Save-User
        try { Save-PersonDepts } catch { Write-Log "Couldn't save the people index: $($_.Exception.Message)" }
        if ($Script:FetchStats.SinceSave -gt 0) { Save-Meta }
    } catch { Write-Log "Closing: $($_.Exception.Message)" }
})

Write-Log "Started $AppName $AppVersion (PowerShell $($PSVersionTable.PSVersion))"
try { [void]$Window.ShowDialog() }
catch { $ex = $_.Exception; while ($ex.InnerException) { $ex = $ex.InnerException }; Stop-Startup ("The window stopped unexpectedly: " + $ex.Message) }
foreach ($j in @($Script:Jobs)) { try { $j.PS.Stop(); $j.PS.Dispose(); $j.RS.Dispose() } catch { Write-Verbose ('closing down: nothing left to do' + ': ' + $_.Exception.Message) } }
if ($Script:RestartOnClose) { Start-PictureHouseAgain }
