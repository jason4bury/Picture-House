# Picture House, part 18 of 20: About, and the utilities (restore, move to another PC, printable list).
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.

# =====================================================================================
#  About — what Picture House is, and who and what made it possible
# =====================================================================================
$AboutDialogXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="About Picture House" Width="560" SizeToContent="Height" WindowStartupLocation="CenterOwner" Background="#F3EEE4" FontFamily="Segoe UI" FontSize="13" ResizeMode="NoResize">
  <Window.Resources><!--COMBOSTYLES--></Window.Resources>
  <DockPanel>
    <Border DockPanel.Dock="Top" Background="#173F3E" Padding="26,22,26,22">
      <StackPanel>
        <TextBlock Text="Picture House" FontFamily="Georgia" FontStyle="Italic" FontSize="34" Foreground="#F6EBD9"/>
        <TextBlock x:Name="aVersion" Foreground="#C9F6EBD9" FontSize="14" Margin="0,4,0,0"/>
      </StackPanel>
    </Border>
    <StackPanel Margin="26,18,26,22">
      <TextBlock TextWrapping="Wrap" LineHeight="20" Foreground="#2E2924"
                 Text="A film library for the shelves on your NAS — posters, cast and crew, collections, Tonight's Pick, awards, upgrades and your year in film, all from your PC. Your films stay where they are; Picture House only reads them."/>
      <TextBlock Text="CREDITS" FontSize="10.5" FontWeight="Bold" Foreground="#7B7266" Margin="0,18,0,8"/>
      <Grid>
        <Grid.ColumnDefinitions><ColumnDefinition Width="130"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
        <Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>
        <TextBlock Text="Created by" Foreground="#7B7266" Margin="0,0,0,8"/>
        <TextBlock Grid.Column="1" Text="Jason Rhodes" FontWeight="SemiBold" Margin="0,0,0,8"/>
        <TextBlock Grid.Row="1" Text="Built with" Foreground="#7B7266" Margin="0,0,0,8"/>
        <TextBlock Grid.Row="1" Grid.Column="1" TextWrapping="Wrap" Margin="0,0,0,8" Text="Claude, by Anthropic — written together with Claude"/>
        <TextBlock Grid.Row="2" Text="Film information" Foreground="#7B7266" Margin="0,0,0,8"/>
        <StackPanel Grid.Row="2" Grid.Column="1" Margin="0,0,0,8">
          <TextBlock TextWrapping="Wrap" Text="Posters, plots, cast and crew, collections and people from The Movie Database (TMDb)."/>
          <TextBlock TextWrapping="Wrap" FontSize="11.5" Foreground="#7B7266" Margin="0,2,0,0" Text="This product uses the TMDB API but is not endorsed or certified by TMDB."/>
        </StackPanel>
        <TextBlock Grid.Row="3" Text="Awards" Foreground="#7B7266" Margin="0,0,0,8"/>
        <TextBlock Grid.Row="3" Grid.Column="1" TextWrapping="Wrap" Margin="0,0,0,8" Text="Oscar, BAFTA and Golden Globe data from Wikidata (free to use, CC0)."/>
        <TextBlock Grid.Row="4" Text="Works with" Foreground="#7B7266" Margin="0,0,0,8"/>
        <TextBlock Grid.Row="4" Grid.Column="1" TextWrapping="Wrap" Margin="0,0,0,8" Text="Radarr and Seerr for finding and downloading films; Zoom Player (or your own player) for watching them."/>
        <TextBlock Grid.Row="5" Text="Made with" Foreground="#7B7266" Margin="0,0,0,8"/>
        <TextBlock Grid.Row="5" Grid.Column="1" TextWrapping="Wrap" Margin="0,0,0,8" Text="Windows PowerShell and WPF, Georgia and Segoe UI type, Segoe Fluent Icons."/>
        <TextBlock Grid.Row="6" Text="Your data" Foreground="#7B7266" Margin="0,0,0,8"/>
        <TextBlock Grid.Row="6" Grid.Column="1" TextWrapping="Wrap" x:Name="aData" Margin="0,0,0,8"/>
        <TextBlock Grid.Row="7" Text="Licence" Foreground="#7B7266"/>
        <TextBlock Grid.Row="7" Grid.Column="1" TextWrapping="Wrap" Text="MIT licence  ·  Copyright (c) 2026 Jason Rhodes"/>
      </Grid>
      <WrapPanel Margin="0,16,0,0">
        <Button x:Name="aTmdb" Content="TMDb ↗" Style="{StaticResource PHDlgGhost}" Margin="0,0,6,6"/>
        <Button x:Name="aWiki" Content="Wikidata ↗" Style="{StaticResource PHDlgGhost}" Margin="0,0,6,6"/>
        <Button x:Name="aRepo" Content="Picture House on GitHub ↗" Style="{StaticResource PHDlgGhost}" Margin="0,0,6,6"/>
      </WrapPanel>
      <DockPanel Margin="0,10,0,0">
        <Button x:Name="aClose" DockPanel.Dock="Right" Content="Close" Style="{StaticResource PHDlgPrimary}" IsCancel="True" IsDefault="True"/>
        <Button x:Name="aHistory" Content="Version history…" Style="{StaticResource PHDlgGhost}" HorizontalAlignment="Left"/>
      </DockPanel>
    </StackPanel>
  </DockPanel>
</Window>
'@
function Show-About {
    [xml]$dx = $AboutDialogXaml.Replace('<!--COMBOSTYLES-->', $ComboStyles + $DialogStyles)
    $dx = [xml](Convert-PHColour $dx.OuterXml)
    $dw = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $dx))
    $dw.Add_SourceInitialized({ Set-PHTitleBar $this })
    $dw.Owner = $Window
    $dw.FindName('aVersion').Text = "Version $AppVersion  ·  Windows PowerShell $($PSVersionTable.PSVersion.Major).$($PSVersionTable.PSVersion.Minor)"
    $dw.FindName('aData').Text = "Everything Picture House stores is in $DataDir"
    $dw.FindName('aTmdb').Add_Click({ Open-Url 'https://www.themoviedb.org/' })
    $dw.FindName('aWiki').Add_Click({ Open-Url 'https://www.wikidata.org/' })
    $dw.FindName('aRepo').Add_Click({ Open-Url 'https://github.com/jason4bury/Picture-House' })
    $dw.FindName('aClose').Add_Click({ $Script:AboutWin.Close() })
    $dw.FindName('aHistory').Add_Click({ $Script:AboutWin.Close(); Select-Tab 'Settings'; try { $UI.spSettingsAbout.BringIntoView() } catch { Write-Verbose ('scrolling is only a nicety' + ': ' + $_.Exception.Message) } })
    $Script:AboutWin = $dw
    [void]$dw.ShowDialog()
    $Script:AboutWin = $null
}

# =====================================================================================
#  Utilities (1.3.1): Restore from backup, Move to my other PC, Printable list
#  Everything here works on Picture House's own data folder — never on the NAS.
# =====================================================================================
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$Script:DataFileInfo = [ordered]@{
    'userdata.json'        = 'Your watched history, ratings, notes, favourites and watchlist'
    'settings.json'        = 'Settings — NAS folders, keys, video player, hidden shelves'
    'library.json'         = 'Film list from the last scan'
    'metadata.json'        = 'Film info from TMDb'
    'collections.json'     = 'Collections'
    'radarr-picks.json'    = 'Copies you picked for Radarr'
    'radarr-upcoming.json' = 'Coming soon list'
    'awards.json'          = 'Award winners and nominees'
    'people-index.json'    = 'People (who is an actor or director)'
    'people.json'          = 'People (older format)'
    'resolutions.json'     = 'Picture quality readings'
}
# settings that belong to one PC (window size and so on) — never copied between PCs
$Script:PerPcSettings = @('WinW2', 'WinH2', 'WinMax2', 'WinCustom', 'UiZoom', 'DetailOpen', 'LastScan')
$Script:KeySettings   = @('TmdbKey', 'RadarrKey', 'SeerrKey')

function Get-DataLabel([string]$name) {
    $l = $Script:DataFileInfo[$name.ToLowerInvariant()]
    if ($l) { return $l }
    return "Other data ($name)"
}

# Only plain top-level .json names are ever taken out of a zip (no folders, no ..\ tricks)
function Get-ZipJsonEntries($zip) {
    return @($zip.Entries | Where-Object { $_.Name -and ($_.FullName -eq $_.Name) -and ($_.Name -match '^[\w\-. ]+\.json$') -and $_.Name -notmatch '\.\.' })
}
function Expand-ZipJson([string]$zipPath, [string]$dest, [string[]]$only) {
    if (-not (Test-Path -LiteralPath $dest)) { [void](New-Item -ItemType Directory -Path $dest -Force) }
    $zip = [IO.Compression.ZipFile]::OpenRead($zipPath)
    try {
        $out = @()
        foreach ($e in (Get-ZipJsonEntries $zip)) {
            if ($only -and ($only -notcontains $e.Name)) { continue }
            $target = Join-Path $dest $e.Name
            [IO.Compression.ZipFileExtensions]::ExtractToFile($e, $target, $true)
            $out += [pscustomobject]@{ Name = $e.Name; Size = [long]$e.Length; When = $e.LastWriteTime.LocalDateTime; Path = $target }
        }
        return , $out
    } finally { $zip.Dispose() }
}
function New-TempFolder([string]$tag) {
    $d = Join-Path ([IO.Path]::GetTempPath()) ("PictureHouse-$tag-" + [guid]::NewGuid().ToString('N').Substring(0, 8))
    [void](New-Item -ItemType Directory -Path $d -Force)
    return $d
}
function Remove-TempFolder([string]$d) {
    if ($d -and $d.StartsWith([IO.Path]::GetTempPath()) -and (Test-Path -LiteralPath $d)) { Remove-Item -LiteralPath $d -Recurse -Force -ErrorAction SilentlyContinue }
}

# Counts that make a backup easy to recognise: films, watched, rated, notes, watchlist, favourites
function Get-UserCounts($user) {
    $c = @{ Watched = 0; Rated = 0; Notes = 0; Watchlist = 0; Fav = 0 }
    if (-not $user) { return $c }
    foreach ($k in @($user.Keys)) {
        $u = $user[$k]; if (-not ($u -is [Collections.IDictionary])) { continue }
        if ($u['Watched']) { $c.Watched++ }
        if ([int]$u['MyRating'] -gt 0) { $c.Rated++ }
        if ([string]$u['Notes']) { $c.Notes++ }
        if ($u['Watchlist']) { $c.Watchlist++ }
        if ($u['Fav']) { $c.Fav++ }
    }
    return $c
}
function Get-DataSummary([string]$dir) {
    $s = Get-UserCounts (PH-LoadJson (Join-Path $dir 'userdata.json'))
    $s.Films = -1
    $lib = PH-LoadJson (Join-Path $dir 'library.json')
    if ($lib) { $s.Films = @($lib['Films'] | Where-Object { $_ }).Count }
    return $s
}
function Get-CurrentSummary {
    $s = Get-UserCounts $Script:User
    $s.Films = $Script:Lib.Count
    return $s
}

# A quiet copy of the current data, made before anything is replaced — so a restore or import can be undone
function New-SafetyBackup([string]$why) {
    Save-Settings; Save-User; Save-Meta
    $dir = Join-Path $DataDir 'Backups'
    if (-not (Test-Path -LiteralPath $dir)) { [void](New-Item -ItemType Directory -Path $dir -Force) }
    $files = @(Get-ChildItem -LiteralPath $DataDir -File -Filter '*.json' | ForEach-Object { $_.FullName })
    if ($files.Count -eq 0) { return '' }
    $zip = Join-Path $dir ("$why " + (Get-Date).ToString('yyyy-MM-dd HHmm') + '.zip')
    if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip -Force }
    Compress-Archive -LiteralPath $files -DestinationPath $zip -CompressionLevel Optimal
    # keep the newest 5 of each kind
    Get-ChildItem -LiteralPath $dir -Filter "$why *.zip" -File | Sort-Object LastWriteTime -Descending | Select-Object -Skip 5 |
        Remove-Item -Force -ErrorAction SilentlyContinue
    Write-Log "Safety backup saved: $zip"
    return $zip
}

# Close and start again, without saving over the files that were just put back
function Restart-PictureHouse {
    foreach ($j in @($Script:Jobs)) { $j.Sync.Cancel = $true }
    $Script:NoSaveOnClose = $true
    $Script:RestartOnClose = $true
    $Window.Close()
}
function Start-PictureHouseAgain {
    # Start a new copy the way you normally start it: the "Picture House" shortcut beside the script
    # (a release; made by "Picture House.cmd"), else Start-PictureHouse.cmd (the repo), else PowerShell hidden.
    try {
        $lnk = Join-Path $Base 'Picture House.lnk'
        $cmd = Join-Path (Split-Path -Parent $Base) 'Start-PictureHouse.cmd'
        if (Test-Path -LiteralPath $lnk) { Start-Process -FilePath $lnk }
        elseif (Test-Path -LiteralPath $cmd) { Start-Process -FilePath $cmd -WindowStyle Hidden }
        else {
            $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
            Start-Process -FilePath $ps -WindowStyle Hidden -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA', '-File', "`"$Script:PHMainScript`"")
        }
        Write-Log 'Restarting Picture House.'
    } catch { Write-Log "Couldn't restart: $($_.Exception.Message)" }
}

# A small dialog in the app's style; $body is the XAML between the header and the buttons
function New-UtilDialog([string]$title, [string]$heading, [int]$width, [string]$body, [string]$okText) {
    $x = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="#TITLE#" Width="#WIDTH#" SizeToContent="Height" WindowStartupLocation="CenterOwner" Background="#F3EEE4" FontFamily="Segoe UI" FontSize="13" ResizeMode="NoResize">
  <Window.Resources><!--COMBOSTYLES-->
    <Style TargetType="CheckBox"><Setter Property="Margin" Value="0,5,0,0"/><Setter Property="Foreground" Value="#2B2620"/></Style>
  </Window.Resources>
  <DockPanel>
  <!--HEADER-->
  <StackPanel Margin="22,16,22,22">
    #BODY#
    <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Margin="0,18,0,0">
      <Button Content="Cancel" Style="{StaticResource PHDlgGhost}" Margin="0,0,8,0" IsCancel="True"/>
      <Button x:Name="uOk" Content="#OK#" Style="{StaticResource PHDlgPrimary}" IsDefault="True"/>
    </StackPanel>
  </StackPanel>
  </DockPanel>
</Window>
'@
    $enc = { param($t) [Security.SecurityElement]::Escape([string]$t) }
    $x = $x.Replace('#TITLE#', (& $enc $title)).Replace('#WIDTH#', [string]$width).Replace('#OK#', (& $enc $okText)).Replace('#BODY#', $body)
    [xml]$dx = $x.Replace('<!--COMBOSTYLES-->', $ComboStyles + $DialogStyles).Replace('<!--HEADER-->', (New-DialogHeader (& $enc $heading)))
    $dx = [xml](Convert-PHColour $dx.OuterXml)
    $dw = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $dx))
    $dw.Add_SourceInitialized({ Set-PHTitleBar $this })
    $dw.Owner = $Window
    $dw.FindName('uOk').Add_Click({ param($s, $e) [Windows.Window]::GetWindow($s).DialogResult = $true })
    return $dw
}
function New-TextLine([string]$text, [string]$color = '#2B2620', [double]$size = 13, [string]$weight = 'Normal', [string]$margin = '0,0,0,0') {
    $t = New-Object Windows.Controls.TextBlock
    $t.Text = $text; $t.TextWrapping = 'Wrap'; $t.FontSize = $size; $t.FontWeight = $weight
    $t.Foreground = (New-Object Windows.Media.BrushConverter).ConvertFromString($color)
    $t.Margin = (New-Object Windows.ThicknessConverter).ConvertFromString($margin)
    return $t
}
# "Now" vs "In the backup" table
function New-CompareGrid([string]$leftHead, $left, [string]$rightHead, $right) {
    $g = New-Object Windows.Controls.Grid
    foreach ($w in 150, 120, 120) { $cd = New-Object Windows.Controls.ColumnDefinition; $cd.Width = (New-Object Windows.GridLength $w); $g.ColumnDefinitions.Add($cd) }
    $rows = @(@('', $leftHead, $rightHead), @('Films', $left.Films, $right.Films), @('Watched', $left.Watched, $right.Watched),
              @('Rated', $left.Rated, $right.Rated), @('Notes', $left.Notes, $right.Notes), @('Watchlist', $left.Watchlist, $right.Watchlist),
              @('Favourites', $left.Fav, $right.Fav))
    $r = 0
    foreach ($row in $rows) {
        $g.RowDefinitions.Add((New-Object Windows.Controls.RowDefinition))
        for ($c = 0; $c -lt 3; $c++) {
            $v = $row[$c]; if ($v -is [int] -and $v -lt 0) { $v = '—' }
            $t = New-TextLine ([string]$v) $(if ($r -eq 0 -or $c -eq 0) { '#7B7266' } else { '#2B2620' }) $(if ($r -eq 0) { 11.5 } else { 13 }) $(if ($r -gt 0 -and $c -gt 0) { 'SemiBold' } else { 'Normal' }) '0,2,0,2'
            [Windows.Controls.Grid]::SetRow($t, $r); [Windows.Controls.Grid]::SetColumn($t, $c)
            [void]$g.Children.Add($t)
        }
        $r++
    }
    $b = New-Object Windows.Controls.Border
    $b.Background = (New-Object Windows.Media.BrushConverter).ConvertFromString((Convert-PHColour '#FFFCF6')); $b.BorderBrush = (New-Object Windows.Media.BrushConverter).ConvertFromString((Convert-PHColour '#E2D9C9'))
    $b.BorderThickness = 1; $b.CornerRadius = 8; $b.Padding = (New-Object Windows.Thickness 14, 8, 14, 8); $b.Margin = (New-Object Windows.Thickness 0, 10, 0, 6)
    $b.Child = $g
    return $b
}

# =====================================================================================
#  Restore from backup
# =====================================================================================
function Restore-PictureHouse {
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Title = 'Choose a Picture House backup'
    $dlg.Filter = 'Picture House backup (*.zip)|*.zip'
    $dlg.InitialDirectory = [Environment]::GetFolderPath('MyDocuments')
    if (-not $dlg.ShowDialog($Window)) { return }
    $zipPath = $dlg.FileName
    $tmp = New-TempFolder 'restore'
    try {
        try { $got = Expand-ZipJson $zipPath $tmp $null }
        catch { Tell ("That file can't be opened as a backup:`n" + $_.Exception.Message) 'Warning'; return }
        if (Test-Path -LiteralPath (Join-Path $tmp 'transfer.json')) {
            Tell "That file was made with ‘Send to my other PC’.`n`nUse ‘Bring in from my other PC’ instead — it merges your watched history rather than replacing it."
            return
        }
        $got = @($got | Where-Object { $_.Name -ne 'transfer.json' })
        if ($got.Count -eq 0) { Tell "There's no Picture House data in that file." 'Warning'; return }
        $made = ($got | Sort-Object When -Descending | Select-Object -First 1).When

        $dw = New-UtilDialog 'Restore from backup' 'Restore from backup' 560 @'
    <TextBlock x:Name="uFile" FontWeight="SemiBold" FontSize="15" TextWrapping="Wrap"/>
    <TextBlock x:Name="uWhen" Foreground="#7B7266" Margin="0,2,0,0"/>
    <ContentControl x:Name="uCompare"/>
    <TextBlock Text="Put back" Foreground="#7B7266" Margin="0,8,0,0"/>
    <StackPanel x:Name="uParts" Margin="0,0,0,4"/>
    <TextBlock Foreground="#7B7266" FontSize="12" TextWrapping="Wrap" Margin="0,10,0,0"
               Text="Your data as it is now is saved first (in Backups, in the data folder), so you can go back. Picture House then restarts to load the backup. Nothing on the NAS is touched."/>
'@ 'Restore and restart'
        $dw.FindName('uFile').Text = [IO.Path]::GetFileName($zipPath)
        $dw.FindName('uWhen').Text = 'Backup made ' + $made.ToString('dddd d MMMM yyyy, HH:mm') + '  ·  ' + (Format-Size ((Get-Item -LiteralPath $zipPath).Length))
        $dw.FindName('uCompare').Content = (New-CompareGrid 'NOW' (Get-CurrentSummary) 'IN THE BACKUP' (Get-DataSummary $tmp))
        $boxes = @()
        foreach ($name in @($Script:DataFileInfo.Keys) + @($got | ForEach-Object { $_.Name.ToLowerInvariant() } | Where-Object { -not $Script:DataFileInfo.Contains($_) })) {
            $f = @($got | Where-Object { $_.Name -ieq $name }); if (-not $f.Count) { continue }
            $cb = New-Object Windows.Controls.CheckBox
            $cb.Content = (Get-DataLabel $name); $cb.IsChecked = $true; $cb.Tag = $f[0].Name
            if ($name -eq 'settings.json') { $cb.ToolTip = "Untick to keep this PC's settings (NAS folders, keys, player) as they are." }
            [void]$dw.FindName('uParts').Children.Add($cb); $boxes += $cb
        }
        if (-not $dw.ShowDialog()) { return }
        $pick = @($boxes | Where-Object { $_.IsChecked } | ForEach-Object { [string]$_.Tag })
        if ($pick.Count -eq 0) { Tell 'Nothing was ticked, so nothing was restored.'; return }

        $Window.Cursor = [Windows.Input.Cursors]::Wait
        $safe = ''
        try {
            $safe = New-SafetyBackup 'Before restore'
            foreach ($n in $pick) { Copy-Item -LiteralPath (Join-Path $tmp $n) -Destination (Join-Path $DataDir $n) -Force }
            Write-Log ("Restored from backup $zipPath : " + ($pick -join ', '))
        } catch { $Window.Cursor = $null; Tell ("The restore didn't finish:`n" + $_.Exception.Message + "`n`nYour data from before is in:`n" + $safe) 'Warning'; return }
        $Window.Cursor = $null
        Tell ("Backup restored.`n`nPicture House will now restart to load it.`n`nIf you change your mind, your data from before is saved in:`n" + (Join-Path $DataDir 'Backups') + "`n" + [IO.Path]::GetFileName($safe))
        Restart-PictureHouse
    } finally { Remove-TempFolder $tmp }
}

# =====================================================================================
#  Move to my other PC: send (export) and bring in (import, merging watched history)
# =====================================================================================
function Export-ForOtherPc {
    Save-Settings; Save-User; Save-Meta
    $c = Get-CurrentSummary
    $dw = New-UtilDialog 'Send to my other PC' 'Send to my other PC' 560 @'
    <TextBlock Text="Make one file to open in Picture House on your other PC (Utilities → Bring in from my other PC)." Foreground="#5B5348" TextWrapping="Wrap"/>
    <TextBlock Text="Include" Foreground="#7B7266" Margin="0,12,0,0"/>
    <CheckBox x:Name="uUser" IsChecked="True"/>
    <CheckBox x:Name="uSet" IsChecked="True" Content="Settings — NAS folders, video player, folders to ignore, hidden shelves, Radarr choices"/>
    <CheckBox x:Name="uKeys" IsChecked="True" Content="API keys (TMDb, Radarr, Seerr)"/>
    <CheckBox x:Name="uLib" IsChecked="False" Content="Film list and film info — saves the other PC a rescan and download (bigger file)"/>
    <TextBlock Foreground="#7B7266" FontSize="12" TextWrapping="Wrap" Margin="0,10,0,0"
               Text="Window size and other things that belong to this PC stay here. If you include the keys, keep the file private — don't share it or put it anywhere public."/>
'@ 'Save the file…'
    $dw.FindName('uUser').Content = "Watched history, ratings, notes, favourites and watchlist  ($($c.Watched) watched, $($c.Rated) rated)"
    $dw.FindName('uSet').Add_Checked({ param($s, $e) [Windows.Window]::GetWindow($s).FindName('uKeys').IsEnabled = $true })
    $dw.FindName('uSet').Add_Unchecked({ param($s, $e) $k = [Windows.Window]::GetWindow($s).FindName('uKeys'); $k.IsChecked = $false; $k.IsEnabled = $false })
    if (-not $dw.ShowDialog()) { return }
    $wantUser = [bool]$dw.FindName('uUser').IsChecked; $wantSet = [bool]$dw.FindName('uSet').IsChecked
    $wantKeys = [bool]$dw.FindName('uKeys').IsChecked; $wantLib = [bool]$dw.FindName('uLib').IsChecked
    if (-not ($wantUser -or $wantSet -or $wantLib)) { Tell 'Nothing was ticked, so there is nothing to send.'; return }

    $sd = New-Object Microsoft.Win32.SaveFileDialog
    $sd.FileName = 'Picture House for my other PC ' + (Get-Date).ToString('yyyy-MM-dd') + '.zip'
    $sd.Filter = 'Zip file|*.zip'; $sd.InitialDirectory = [Environment]::GetFolderPath('MyDocuments')
    if (-not $sd.ShowDialog($Window)) { return }
    $tmp = New-TempFolder 'send'
    $Window.Cursor = [Windows.Input.Cursors]::Wait
    try {
        $parts = @()
        if ($wantUser) { Copy-Item -LiteralPath $Files.User -Destination (Join-Path $tmp 'userdata.json') -ErrorAction SilentlyContinue; $parts += 'user' }
        if ($wantSet) {
            $s = @{}; foreach ($k in @($Settings.Keys)) { if ($Script:PerPcSettings -notcontains $k) { $s[$k] = $Settings[$k] } }
            if (-not $wantKeys) { foreach ($k in $Script:KeySettings) { $s.Remove($k) } } else { $parts += 'keys' }
            PH-SaveJson $s (Join-Path $tmp 'settings.json'); $parts += 'settings'
        }
        if ($wantLib) {
            foreach ($n in 'library.json', 'metadata.json', 'collections.json', 'awards.json', 'people-index.json') {
                $p = Join-Path $DataDir $n; if (Test-Path -LiteralPath $p) { Copy-Item -LiteralPath $p -Destination (Join-Path $tmp $n) }
            }
            $parts += 'library'
        }
        PH-SaveJson @{ Kind = 'PictureHouseTransfer'; Version = 1; App = $AppVersion; From = $env:COMPUTERNAME; Made = (Get-Date).ToString('s'); Parts = $parts } (Join-Path $tmp 'transfer.json')
        Get-ChildItem -LiteralPath $tmp -Filter '*.bak' -File | Remove-Item -Force -ErrorAction SilentlyContinue
        if (Test-Path -LiteralPath $sd.FileName) { Remove-Item -LiteralPath $sd.FileName -Force }
        Compress-Archive -Path (Join-Path $tmp '*.json') -DestinationPath $sd.FileName -CompressionLevel Optimal
        Write-Log "Saved a file for the other PC: $($sd.FileName) ($($parts -join ', '))"
        Show-Toast 'Ready for your other PC' ("Saved " + [IO.Path]::GetFileName($sd.FileName) + "`nOn the other PC: Utilities → Bring in from my other PC.") 'ok' 10
    } catch { Tell ("The file couldn't be made:`n" + $_.Exception.Message) 'Warning' }
    finally { $Window.Cursor = $null; Remove-TempFolder $tmp }
}

# Merge the other PC's watched history into this one: nothing you've done on either PC is lost
function Merge-UserData($mine, $theirs) {
    $out = @{}; $n = @{ NewFilms = 0; Watched = 0; Rated = 0; Notes = 0; Lists = 0 }
    if ($mine) { foreach ($k in @($mine.Keys)) { $out[$k] = $mine[$k] } }
    if (-not $theirs) { return @{ Data = $out; Counts = $n } }
    foreach ($k in @($theirs.Keys)) {
        $t = $theirs[$k]; if (-not ($t -is [Collections.IDictionary])) { continue }
        $m = $out[$k]
        if (-not ($m -is [Collections.IDictionary])) {
            $out[$k] = $t; $n.NewFilms++
            if ($t['Watched']) { $n.Watched++ }; if ([int]$t['MyRating'] -gt 0) { $n.Rated++ }; if ([string]$t['Notes']) { $n.Notes++ }
            if ($t['Watchlist'] -or $t['Fav']) { $n.Lists++ }
            continue
        }
        $u = @{}; foreach ($x in @($m.Keys)) { $u[$x] = $m[$x] }
        if ($t['Watched'] -and -not $u['Watched']) { $u['Watched'] = $true; $n.Watched++ }
        foreach ($d in 'WatchedOn', 'LastPlayed', 'ListAdded') {
            if ((PH-Date $t[$d]) -gt (PH-Date $u[$d])) { $u[$d] = $t[$d] }
        }
        if ([int]$t['PlayCount'] -gt [int]$u['PlayCount']) { $u['PlayCount'] = [int]$t['PlayCount'] }
        if ([int]$t['MyRating'] -gt 0 -and [int]$u['MyRating'] -le 0) { $u['MyRating'] = [int]$t['MyRating']; $n.Rated++ }
        $tn = ([string]$t['Notes']).Trim(); $un = ([string]$u['Notes']).Trim()
        if ($tn -and -not $un) { $u['Notes'] = $tn; $n.Notes++ }
        elseif ($tn -and $un -and -not $un.Contains($tn) -and -not $tn.Contains($un)) { $u['Notes'] = $un + "`r`n`r`n" + $tn; $n.Notes++ }
        elseif ($tn -and $tn.Length -gt $un.Length -and $tn.Contains($un)) { $u['Notes'] = $tn; $n.Notes++ }
        if ($t['Fav'] -and -not $u['Fav']) { $u['Fav'] = $true; $n.Lists++ }
        if ($t['Watchlist'] -and -not $u['Watchlist'] -and -not $u['Watched']) { $u['Watchlist'] = $true; $n.Lists++ }
        $out[$k] = $u
    }
    return @{ Data = $out; Counts = $n }
}

function Import-FromOtherPc {
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Title = 'Choose the file from your other PC'
    $dlg.Filter = 'Picture House file (*.zip)|*.zip'
    $dlg.InitialDirectory = [Environment]::GetFolderPath('MyDocuments')
    if (-not $dlg.ShowDialog($Window)) { return }
    $zipPath = $dlg.FileName
    $tmp = New-TempFolder 'bring'
    try {
        try { [void](Expand-ZipJson $zipPath $tmp $null) }
        catch { Tell ("That file can't be opened:`n" + $_.Exception.Message) 'Warning'; return }
        $man = PH-LoadJson (Join-Path $tmp 'transfer.json')
        if (-not $man -or [string]$man['Kind'] -ne 'PictureHouseTransfer') {
            Tell "That isn't a file made with ‘Send to my other PC’.`n`nIf it's a backup, use ‘Restore from backup’ instead."
            return
        }
        $parts = @($man['Parts'])
        $from = [string]$man['From']; $made = PH-Date $man['Made']
        $theirUser = PH-LoadJson (Join-Path $tmp 'userdata.json')
        $merge = Merge-UserData $Script:User $theirUser
        $mc = $merge.Counts

        $dw = New-UtilDialog 'Bring in from my other PC' 'Bring in from my other PC' 580 @'
    <TextBlock x:Name="uFrom" FontWeight="SemiBold" FontSize="15" TextWrapping="Wrap"/>
    <TextBlock x:Name="uWhen" Foreground="#7B7266" Margin="0,2,0,0"/>
    <TextBlock Text="Bring in" Foreground="#7B7266" Margin="0,12,0,0"/>
    <CheckBox x:Name="uUser" Content="Watched history, ratings, notes, favourites and watchlist"/>
    <TextBlock x:Name="uUserNote" Foreground="#5B5348" FontSize="12" TextWrapping="Wrap" Margin="22,2,0,4"/>
    <CheckBox x:Name="uSet" Content="Settings — NAS folders, video player, folders to ignore, hidden shelves, Radarr choices"/>
    <CheckBox x:Name="uKeys" Content="API keys (TMDb, Radarr, Seerr)"/>
    <CheckBox x:Name="uLib" Content="Film list and film info (replaces this PC's)"/>
    <TextBlock Foreground="#7B7266" FontSize="12" TextWrapping="Wrap" Margin="0,10,0,0"
               Text="Nothing you've done on this PC is lost: a film watched on either PC stays watched, and your data as it is now is saved first (in Backups, in the data folder). Picture House then restarts. Nothing on the NAS is touched."/>
'@ 'Bring in and restart'
        $dw.FindName('uFrom').Text = $(if ($from) { "From $from" } else { 'From your other PC' })
        $dw.FindName('uWhen').Text = $(if ($made -gt [datetime]::MinValue) { 'Made ' + $made.ToString('dddd d MMMM yyyy, HH:mm') } else { '' })
        $bits = @()
        if ($mc.Watched) { $bits += "$($mc.Watched) more watched" }
        if ($mc.Rated) { $bits += "$($mc.Rated) more rated" }
        if ($mc.Notes) { $bits += "$($mc.Notes) notes" }
        if ($mc.Lists) { $bits += "$($mc.Lists) favourites / watchlist" }
        $dw.FindName('uUserNote').Text = $(if ($bits.Count) { 'Adds ' + ($bits -join ', ') + ' — merged with this PC''s.' } else { 'This PC already has everything in it — nothing new to add.' })
        $map = @{ uUser = 'user'; uSet = 'settings'; uKeys = 'keys'; uLib = 'library' }
        foreach ($n in @($map.Keys)) {
            $cb = $dw.FindName($n); $has = ($parts -contains $map[$n])
            $cb.IsChecked = $has; $cb.IsEnabled = $has
            if (-not $has) { $cb.Content = [string]$cb.Content + '  (not in the file)'; $cb.Opacity = 0.6 }
        }
        if (-not ($parts -contains 'user')) { $dw.FindName('uUserNote').Visibility = 'Collapsed' }
        if (-not $dw.ShowDialog()) { return }
        $doUser = [bool]$dw.FindName('uUser').IsChecked; $doSet = [bool]$dw.FindName('uSet').IsChecked
        $doKeys = [bool]$dw.FindName('uKeys').IsChecked; $doLib = [bool]$dw.FindName('uLib').IsChecked
        if (-not ($doUser -or $doSet -or $doKeys -or $doLib)) { Tell 'Nothing was ticked, so nothing was brought in.'; return }

        $Window.Cursor = [Windows.Input.Cursors]::Wait
        $safe = ''
        try {
            $safe = New-SafetyBackup 'Before import'
            if ($doUser) { PH-SaveJson $merge.Data $Files.User }
            if ($doSet -or $doKeys) {
                $theirs = PH-LoadJson (Join-Path $tmp 'settings.json')
                if ($theirs) {
                    $new = @{}; foreach ($k in @($Settings.Keys)) { $new[$k] = $Settings[$k] }
                    foreach ($k in @($theirs.Keys)) {
                        if ($Script:PerPcSettings -contains $k) { continue }
                        $isKey = ($Script:KeySettings -contains $k)
                        if ($isKey -and -not $doKeys) { continue }
                        if (-not $isKey -and -not $doSet) { continue }
                        if ($k -eq 'PlayerPath' -and $theirs[$k] -and -not (Test-Path -LiteralPath ([string]$theirs[$k]))) { continue }   # their player isn't installed here
                        $new[$k] = $theirs[$k]
                    }
                    PH-SaveJson $new $Files.Settings
                }
            }
            if ($doLib) {
                foreach ($n in 'library.json', 'metadata.json', 'collections.json', 'awards.json', 'people-index.json') {
                    $p = Join-Path $tmp $n; if (Test-Path -LiteralPath $p) { Copy-Item -LiteralPath $p -Destination (Join-Path $DataDir $n) -Force }
                }
            }
            Write-Log ("Brought in from $from ($zipPath): " + (@($(if ($doUser) { 'watched history' }), $(if ($doSet) { 'settings' }), $(if ($doKeys) { 'keys' }), $(if ($doLib) { 'film list' })) | Where-Object { $_ }) -join ', ')
        } catch { $Window.Cursor = $null; Tell ("That didn't finish:`n" + $_.Exception.Message + "`n`nYour data from before is in:`n" + (Join-Path $DataDir 'Backups')) 'Warning'; return }
        $Window.Cursor = $null
        Tell "Done.`n`nPicture House will now restart to load what you brought in."
        Restart-PictureHouse
    } finally { Remove-TempFolder $tmp }
}

# =====================================================================================
#  Printable list — a tidy page of a shelf or the whole collection (print it or save as PDF)
# =====================================================================================
function Show-PrintList {
    $all = (Get-VisibleViews).ToArray()
    if ($all.Count -eq 0) { Tell 'There are no films yet — rescan the NAS first.'; return }
    $dw = New-UtilDialog 'Printable list' 'Printable list' 560 @'
    <TextBlock Text="Which films" Foreground="#7B7266"/>
    <ComboBox x:Name="uShelf" Margin="0,4,0,10"/>
    <Grid>
      <Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="14"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>
      <StackPanel>
        <TextBlock Text="Show" Foreground="#7B7266"/>
        <ComboBox x:Name="uWhich" Margin="0,4,0,10"/>
      </StackPanel>
      <StackPanel Grid.Column="2">
        <TextBlock Text="Sort by" Foreground="#7B7266"/>
        <ComboBox x:Name="uSort" Margin="0,4,0,10"/>
      </StackPanel>
    </Grid>
    <TextBlock Text="On each line" Foreground="#7B7266"/>
    <WrapPanel>
      <CheckBox x:Name="uYear" Content="Year" IsChecked="True" Margin="0,5,16,0"/>
      <CheckBox x:Name="uTime" Content="Running time" IsChecked="True" Margin="0,5,16,0"/>
      <CheckBox x:Name="uDir" Content="Director" Margin="0,5,16,0"/>
      <CheckBox x:Name="uQual" Content="Quality" Margin="0,5,16,0"/>
      <CheckBox x:Name="uMine" Content="My rating" Margin="0,5,16,0"/>
    </WrapPanel>
    <CheckBox x:Name="uGroup" Content="Group by shelf" IsChecked="True" Margin="0,10,0,0"/>
    <CheckBox x:Name="uTick" Content="Tick boxes to mark off (films you've watched are ticked)" IsChecked="True"/>
    <CheckBox x:Name="uCols" Content="Two columns — fits more on a page" IsChecked="True"/>
    <TextBlock x:Name="uCount" Foreground="#C8432B" FontWeight="SemiBold" Margin="0,12,0,0"/>
    <TextBlock Foreground="#7B7266" FontSize="12" TextWrapping="Wrap" Margin="0,4,0,0"
               Text="The list opens in your web browser. Press Print there — choose ‘Microsoft Print to PDF’ or ‘Save as PDF’ for a PDF."/>
'@ 'Make the list'
    $shelves = @('Whole collection') + @($all | ForEach-Object { $_.Shelf } | Where-Object { $_ } | Sort-Object -Unique)
    $cS = $dw.FindName('uShelf'); $cS.ItemsSource = $shelves; $cS.SelectedIndex = 0
    $cW = $dw.FindName('uWhich'); $cW.ItemsSource = @('All films', 'Not watched yet', 'Watched', 'Watchlist', 'Favourites'); $cW.SelectedIndex = 0
    $cO = $dw.FindName('uSort'); $cO.ItemsSource = @('Title A–Z', 'Year (oldest first)', 'Year (newest first)', 'My rating', 'Recently added', 'Running time'); $cO.SelectedIndex = 0
    $Script:PrintDlg = @{ Win = $dw; All = $all }
    $count = {
        $d = $Script:PrintDlg; $w = $d.Win
        $n = (Select-PrintFilms $d.All ([string]$w.FindName('uShelf').SelectedItem) ([string]$w.FindName('uWhich').SelectedItem)).Count
        $w.FindName('uCount').Text = $(if ($n -eq 1) { '1 film' } else { "$n films" })
        $w.FindName('uGroup').IsEnabled = ([string]$w.FindName('uShelf').SelectedItem -eq 'Whole collection')
        $w.FindName('uOk').IsEnabled = ($n -gt 0)
    }
    $Script:PrintDlg.Count = $count
    $cS.Add_SelectionChanged({ & $Script:PrintDlg.Count }); $cW.Add_SelectionChanged({ & $Script:PrintDlg.Count })
    & $count
    $ok = $dw.ShowDialog()
    $Script:PrintDlg = $null
    if (-not $ok) { return }
    $opt = @{
        Shelf = [string]$cS.SelectedItem; Which = [string]$cW.SelectedItem; Sort = [string]$cO.SelectedItem
        Year = [bool]$dw.FindName('uYear').IsChecked; Time = [bool]$dw.FindName('uTime').IsChecked; Dir = [bool]$dw.FindName('uDir').IsChecked
        Qual = [bool]$dw.FindName('uQual').IsChecked; Mine = [bool]$dw.FindName('uMine').IsChecked
        Group = ([bool]$dw.FindName('uGroup').IsChecked -and [string]$cS.SelectedItem -eq 'Whole collection')
        Tick = [bool]$dw.FindName('uTick').IsChecked; Cols = [bool]$dw.FindName('uCols').IsChecked
    }
    try { Export-PrintList $all $opt } catch { Tell ("The list couldn't be made:`n" + $_.Exception.Message) 'Warning' }
}
function Select-PrintFilms($all, [string]$shelf, [string]$which) {
    $out = New-Object Collections.Generic.List[object]
    foreach ($v in $all) {
        if ($shelf -and $shelf -ne 'Whole collection' -and $v.Shelf -ne $shelf) { continue }
        $keep = $true
        if ($which -eq 'Not watched yet') { $keep = -not $v.Watched }
        elseif ($which -eq 'Watched') { $keep = [bool]$v.Watched }
        elseif ($which -eq 'Watchlist') { $keep = [bool]$v.Watchlist }
        elseif ($which -eq 'Favourites') { $keep = [bool]$v.Fav }
        if ($keep) { $out.Add($v) }
    }
    return , $out
}
function Get-PrintSorted($list, [string]$sort) {
    $l = @(foreach ($x in $list) { $x })
    if ($sort -eq 'Year (oldest first)') { return @($l | Sort-Object @{ e = { if ($_.Year -gt 0) { $_.Year } else { 9999 } } }, SortTitle) }
    if ($sort -eq 'Year (newest first)') { return @($l | Sort-Object @{ e = { $_.Year }; Descending = $true }, SortTitle) }
    if ($sort -eq 'My rating')           { return @($l | Sort-Object @{ e = { $_.MyRating }; Descending = $true }, SortTitle) }
    if ($sort -eq 'Recently added')      { return @($l | Sort-Object @{ e = { $_.Added }; Descending = $true }, SortTitle) }
    if ($sort -eq 'Running time')        { return @($l | Sort-Object @{ e = { $_.Runtime }; Descending = $true }, SortTitle) }
    return @($l | Sort-Object SortTitle, Year)
}
function Export-PrintList($all, $opt) {
    $films = Select-PrintFilms $all $opt.Shelf $opt.Which
    $enc = { param($t) [Net.WebUtility]::HtmlEncode([string]$t) }
    $name = $(if ($opt.Shelf -eq 'Whole collection') { 'My films' } else { ($opt.Shelf -split ' › ')[-1] })
    if ($opt.Which -ne 'All films') { $name += ' — ' + $opt.Which.ToLowerInvariant() }
    $groups = @()
    if ($opt.Group) {
        foreach ($g in @($films | Group-Object Shelf | Sort-Object { ([string]$_.Name).ToLowerInvariant() })) { $groups += , @($g.Name, (Get-PrintSorted $g.Group $opt.Sort)) }
    } else { $groups += , @('', (Get-PrintSorted $films $opt.Sort)) }
    $sb = New-Object Text.StringBuilder
    foreach ($g in $groups) {
        $head = [string]$g[0]; $rows = @($g[1])
        [void]$sb.Append('<section>')
        if ($head) { [void]$sb.Append('<h2>' + (& $enc $head) + '<span>' + $rows.Count + '</span></h2>') }
        [void]$sb.Append('<ol>')
        foreach ($v in $rows) {
            $bits = @()
            if ($opt.Year -and $v.Year -gt 0) { $bits += [string]$v.Year }
            if ($opt.Time -and $v.Runtime -gt 0) { $bits += $v.RuntimeText }
            if ($opt.Dir -and @($v.DirectorNames).Count) { $bits += (@($v.DirectorNames) | Select-Object -First 2) -join ', ' }
            if ($opt.Qual -and $v.Res) { $bits += $v.Res }
            if ($opt.Mine -and $v.MyRating -gt 0) { $bits += ('★' * [int]$v.MyRating) }
            $tick = ''
            if ($opt.Tick) { $tick = '<i class="box' + $(if ($v.Watched) { ' on' } else { '' }) + '"></i>' }
            [void]$sb.Append('<li>' + $tick + '<b>' + (& $enc $v.Title) + '</b>' + $(if ($bits.Count) { '<em>' + (& $enc ($bits -join '  ·  ')) + '</em>' } else { '' }) + '</li>')
        }
        [void]$sb.Append('</ol></section>')
    }
    $sub = $(if ($films.Count -eq 1) { '1 film' } else { "$($films.Count) films" }) + '  ·  ' + (Get-Date).ToString('d MMMM yyyy')
    $html = $PrintListHtml.Replace('#TITLE#', (& $enc $name)).Replace('#SUB#', (& $enc $sub)).Replace('#BODY#', $sb.ToString()).Replace('#COLS#', $(if ($opt.Cols) { '2' } else { '1' }))
    $dir = Join-Path $DataDir 'Exports'
    $safeName = ($name -replace '[\\/:*?"<>|]', '-')
    $path = Join-Path $dir ("Picture House list - $safeName " + (Get-Date).ToString('yyyy-MM-dd') + '.html')
    [IO.File]::WriteAllText($path, $html, (New-Object Text.UTF8Encoding $false))
    Write-Log "Printable list saved: $path"
    Start-Process -FilePath $path
    Show-Toast 'Your list is ready' ("Opened in your browser — press Print, or choose Save as PDF.`n" + [IO.Path]::GetFileName($path)) 'ok' 8
}
$PrintListHtml = @'
<!DOCTYPE html><html lang="en-GB"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>#TITLE# — Picture House</title>
<style>
:root{--ink:#2B2620;--muted:#7B7266;--line:#E2D9C9;--teal:#173F3E;--red:#C8432B;--paper:#FFFCF6}
*{box-sizing:border-box}
body{margin:0;background:#F3EEE4;color:var(--ink);font:13px/1.45 "Segoe UI",system-ui,sans-serif}
.page{max-width:900px;margin:24px auto;background:var(--paper);padding:34px 42px 40px;border-radius:10px;box-shadow:0 2px 14px rgba(0,0,0,.08)}
header{display:flex;align-items:flex-end;justify-content:space-between;border-bottom:2px solid var(--teal);padding-bottom:10px;margin-bottom:16px}
.brand{font-size:10px;letter-spacing:.35em;color:var(--muted)}
h1{font:italic 30px/1.1 Georgia,serif;margin:4px 0 0;color:var(--teal)}
.sub{color:var(--muted);margin-top:4px}
button{background:var(--red);color:#fff;border:0;border-radius:18px;padding:8px 18px;font:600 13px "Segoe UI",sans-serif;cursor:pointer}
.cols{column-count:#COLS#;column-gap:34px}
section{margin:0 0 14px}
h2{font:600 12px "Segoe UI",sans-serif;letter-spacing:.12em;text-transform:uppercase;color:var(--teal);margin:0 0 4px;padding-bottom:3px;border-bottom:1px solid var(--line);break-after:avoid}
h2 span{float:right;color:var(--muted);letter-spacing:0;font-weight:400}
ol{list-style:none;margin:0;padding:0}
li{padding:2px 0;break-inside:avoid;display:flex;align-items:baseline;gap:7px;flex-wrap:wrap}
li b{font-weight:600}
li em{font-style:normal;color:var(--muted);font-size:11.5px}
.box{flex:none;width:11px;height:11px;border:1.4px solid #8E8578;border-radius:2px;position:relative;top:1px}
.box.on{background:var(--teal);border-color:var(--teal)}
.box.on:after{content:"";position:absolute;left:3px;top:0;width:3px;height:7px;border:solid #fff;border-width:0 1.6px 1.6px 0;transform:rotate(45deg)}
footer{margin-top:18px;color:var(--muted);font-size:11px;text-align:right}
@media print{
  body{background:#fff}
  .page{margin:0;max-width:none;box-shadow:none;border-radius:0;padding:0}
  button{display:none}
  @page{margin:14mm 12mm}
  .box.on{-webkit-print-color-adjust:exact;print-color-adjust:exact}
}
</style></head><body><div class="page">
<header><div><div class="brand">P I C T U R E &nbsp; H O U S E</div><h1>#TITLE#</h1><div class="sub">#SUB#</div></div>
<button onclick="window.print()">Print / Save as PDF</button></header>
<div class="cols">#BODY#</div>
<footer>Made with Picture House</footer>
</div></body></html>
'@

