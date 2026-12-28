# Picture House, part 17 of 20: Choose a copy and Your picks.
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.

# =====================================================================================
#  Choose a copy — Radarr's interactive search, so you pick the download (size, quality, seeders) yourself
# =====================================================================================
$ReleasesWork = {
    param($sync, $p)
    $sync.Status = "Asking your indexers for copies of $($p.Title)…"
    $h = @{ 'X-Api-Key' = $p.Key; Accept = 'application/json' }
    $r = Invoke-RestMethod -Uri ($p.Url + "/api/v3/release?movieId=$($p.MovieId)") -Headers $h -TimeoutSec 240 -UseBasicParsing
    $out = New-Object Collections.ArrayList
    foreach ($x in $r) {
        if (-not $x -or -not $x.guid) { continue }
        $age = 0.0; try { $age = [double]$x.ageHours / 24.0 } catch { Write-Verbose ('probing: no ageHours' + ': ' + $_.Exception.Message) }
        if (-not $age) { try { $age = [double]$x.age } catch { Write-Verbose ('probing: no age' + ': ' + $_.Exception.Message) } }
        [void]$out.Add(@{
            Guid = [string]$x.guid; IndexerId = [int]$x.indexerId; Title = [string]$x.title; Size = [double]$x.size
            Quality = [string]$x.quality.quality.name; Res = [int]$x.quality.quality.resolution
            Seeders = $(if ($null -ne $x.seeders) { [int]$x.seeders } else { -1 }); Leechers = $(if ($null -ne $x.leechers) { [int]$x.leechers } else { -1 })
            Protocol = [string]$x.protocol; Indexer = [string]$x.indexer; AgeDays = $age
            Rejected = [bool]$x.rejected; Rejections = (@($x.rejections | ForEach-Object { if ($_ -is [string]) { $_ } else { [string]$_.reason } } | Where-Object { $_ }) -join '; ')
            Languages = (@($x.languages | ForEach-Object { [string]$_.name } | Where-Object { $_ }) -join ', ')
            Score = $(try { [int]$x.customFormatScore } catch { 0 })
        })
    }
    $sync.Result = $out.ToArray()
}

$ReleaseDialogXaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Choose a copy" Width="1080" Height="700" MinWidth="760" MinHeight="420" WindowStartupLocation="CenterOwner" Background="#F3EEE4" FontFamily="Segoe UI" FontSize="13">
  <Window.Resources><!--COMBOSTYLES--></Window.Resources>
  <DockPanel>
  <!--HEADER-->
  <DockPanel Margin="22,14,22,16">
    <StackPanel DockPanel.Dock="Top">
      <TextBlock x:Name="rTitle" FontWeight="SemiBold" FontSize="15" Margin="0,0,0,0" TextWrapping="Wrap"/>
      <TextBlock x:Name="rCurrent" Foreground="#7B7266" Margin="0,2,0,12" TextWrapping="Wrap"/>
      <WrapPanel Margin="0,0,0,10">
        <TextBlock Text="Sort" Foreground="#7B7266" VerticalAlignment="Center" Margin="0,0,6,6"/>
        <ComboBox x:Name="rSort" Width="170" Margin="0,0,14,6"/>
        <TextBlock Text="Up to" Foreground="#7B7266" VerticalAlignment="Center" Margin="0,0,6,6"/>
        <ComboBox x:Name="rMax" Width="110" Margin="0,0,14,6"/>
        <TextBlock Text="Quality" Foreground="#7B7266" VerticalAlignment="Center" Margin="0,0,6,6"/>
        <ComboBox x:Name="rQual" Width="130" Margin="0,0,14,6"/>
        <CheckBox x:Name="rHideRej" Content="Hide ones Radarr would refuse" VerticalAlignment="Center" Margin="0,0,14,6"/>
        <TextBlock x:Name="rCount" Foreground="#7B7266" VerticalAlignment="Center" Margin="0,0,0,6"/>
      </WrapPanel>
    </StackPanel>
    <DockPanel DockPanel.Dock="Bottom" Margin="0,12,0,0">
      <StackPanel DockPanel.Dock="Right" Orientation="Horizontal">
        <Button Content="Close" Style="{StaticResource PHDlgGhost}" Margin="0,0,8,0" IsCancel="True"/>
        <Button x:Name="rGo" Content="Download this one" Style="{StaticResource PHDlgPrimary}" IsEnabled="False"/>
      </StackPanel>
      <TextBlock x:Name="rPicked" Foreground="#173F3E" VerticalAlignment="Center" TextTrimming="CharacterEllipsis" Margin="0,0,12,0"/>
    </DockPanel>
    <Grid>
      <ListBox x:Name="rList" Background="#FFFCF6" BorderBrush="#E2D9C9" BorderThickness="1" HorizontalContentAlignment="Stretch"
               ScrollViewer.HorizontalScrollBarVisibility="Disabled" VirtualizingPanel.IsVirtualizing="True" VirtualizingPanel.ScrollUnit="Pixel">
        <ListBox.ItemTemplate>
          <DataTemplate>
            <Grid Margin="4,6" Opacity="{Binding Opac}">
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="112"/><ColumnDefinition Width="86"/><ColumnDefinition Width="110"/><ColumnDefinition Width="70"/><ColumnDefinition Width="130"/><ColumnDefinition Width="*"/>
              </Grid.ColumnDefinitions>
              <Border Background="{Binding QBrush}" CornerRadius="3" Padding="7,2" HorizontalAlignment="Left" VerticalAlignment="Top">
                <TextBlock Text="{Binding Quality}" Foreground="White" FontSize="11" FontWeight="Bold"/>
              </Border>
              <TextBlock Grid.Column="1" Text="{Binding SizeText}" FontWeight="Bold" FontSize="14" Foreground="{Binding SizeBrush}"/>
              <TextBlock Grid.Column="2" Text="{Binding PeersText}" Foreground="#4A433B"/>
              <TextBlock Grid.Column="3" Text="{Binding AgeText}" Foreground="#7B7266"/>
              <TextBlock Grid.Column="4" Text="{Binding Indexer}" Foreground="#7B7266" TextTrimming="CharacterEllipsis" Margin="0,0,8,0"/>
              <StackPanel Grid.Column="5">
                <TextBlock Text="{Binding Title}" TextTrimming="CharacterEllipsis" ToolTip="{Binding Title}"/>
                <TextBlock Text="{Binding Extra}" Foreground="#7B7266" FontSize="11.5" Visibility="{Binding ExtraVis}" TextTrimming="CharacterEllipsis"/>
                <TextBlock Text="{Binding RejectText}" Foreground="#C8432B" FontSize="11.5" Visibility="{Binding RejectVis}" TextWrapping="Wrap"/>
              </StackPanel>
            </Grid>
          </DataTemplate>
        </ListBox.ItemTemplate>
      </ListBox>
      <StackPanel x:Name="rLoading" HorizontalAlignment="Center" VerticalAlignment="Center" MaxWidth="520">
        <TextBlock x:Name="rLoadingText" FontFamily="Georgia" FontStyle="Italic" FontSize="19" Foreground="#7B7266" TextWrapping="Wrap" TextAlignment="Center"
                   Text="Asking your indexers for every available copy… this can take up to a minute."/>
        <ProgressBar IsIndeterminate="True" Height="4" Margin="40,16,40,0" Foreground="#173F3E" Background="#E2D9C9" BorderThickness="0"/>
      </StackPanel>
    </Grid>
  </DockPanel>
  </DockPanel>
</Window>
'@

$Script:RelDlg = $null
function Show-ReleasePicker([int]$movieId, [string]$label, [string]$current, [int]$tmdbId) {
    if ($movieId -le 0) { return }
    [xml]$dx = $ReleaseDialogXaml.Replace('<!--COMBOSTYLES-->', $ComboStyles + $DialogStyles).Replace('<!--HEADER-->', (New-DialogHeader 'Choose a copy'))
    $dx = [xml](Convert-PHColour $dx.OuterXml)
    $dw = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $dx))
    $dw.Add_SourceInitialized({ Set-PHTitleBar $this })
    $dw.Owner = $Window
    $d = @{ Win = $dw; MovieId = $movieId; Label = $label; TmdbId = $tmdbId; Items = $null; Loading = $true
            List = $dw.FindName('rList'); Go = $dw.FindName('rGo'); Picked = $dw.FindName('rPicked'); Count = $dw.FindName('rCount')
            Sort = $dw.FindName('rSort'); Max = $dw.FindName('rMax'); Qual = $dw.FindName('rQual'); HideRej = $dw.FindName('rHideRej')
            LoadPanel = $dw.FindName('rLoading'); LoadText = $dw.FindName('rLoadingText') }
    $Script:RelDlg = $d
    $dw.FindName('rTitle').Text = $label
    $dw.FindName('rCurrent').Text = $current + "   ·   Nothing downloads until you pick one and press ‘Download this one’."
    $d.Sort.ItemsSource = @('Largest first', 'Smallest first', 'Most seeders', 'Best quality', 'Newest first'); $d.Sort.SelectedIndex = 0
    $d.Max.ItemsSource = @('Any size', '2 GB', '4 GB', '6 GB', '8 GB', '12 GB', '20 GB', '40 GB'); $d.Max.SelectedIndex = 0
    $d.Qual.ItemsSource = @('Any quality', '720p or better', '1080p or better', '1080p only', '4K only'); $d.Qual.SelectedIndex = 0
    foreach ($c in @($d.Sort, $d.Max, $d.Qual)) { $c.Add_SelectionChanged({ Update-ReleaseList }) }
    $d.HideRej.Add_Click({ Update-ReleaseList })
    $d.List.Add_SelectionChanged({
        $x = $Script:RelDlg; if (-not $x) { return }
        $it = $x.List.SelectedItem
        $x.Go.IsEnabled = ($null -ne $it)
        $x.Picked.Text = $(if ($it) { "Picked: $($it.Quality)  ·  $($it.SizeText)  ·  $($it.Indexer)" } else { '' })
    })
    $d.List.Add_MouseDoubleClick({ if ($Script:RelDlg -and $Script:RelDlg.List.SelectedItem) { Invoke-ReleaseGrab } })
    $d.Go.Add_Click({ Invoke-ReleaseGrab })
    $dw.Add_Closed({ $Script:RelDlg = $null })
    [void](Start-BgJob 'Releases' $ReleasesWork @{ Url = (Normalize-ServiceUrl $Settings.RadarrUrl); Key = ([string]$Settings.RadarrKey).Trim(); MovieId = $movieId; Title = $label } $null ${function:On-ReleasesDone})
    [void]$dw.ShowDialog()
}

function On-ReleasesDone($sync) {
    $d = $Script:RelDlg; if (-not $d) { return }   # dialog already closed
    $d.Loading = $false
    if ($sync.Error -or $null -eq $sync.Result) {
        $d.LoadText.Text = "Radarr couldn't get the list of copies.`n`n" + [string]$sync.Error
        $d.LoadPanel.Children[1].Visibility = 'Collapsed'
        return
    }
    $d.Items = @($sync.Result)
    if ($d.Items.Count -eq 0) {
        $d.LoadText.Text = 'Your indexers didn''t find any copies of this film right now.'
        $d.LoadPanel.Children[1].Visibility = 'Collapsed'
        return
    }
    $d.LoadPanel.Visibility = 'Collapsed'
    Update-ReleaseList
}

function Get-ReleaseResRank($it) {
    $r = [int]$it['Res']
    if ($r -ge 2000) { return 4 }; if ($r -ge 1000) { return 3 }; if ($r -ge 700) { return 2 }; if ($r -gt 0) { return 1 }
    $q = [string]$it['Quality']
    if ($q -match '2160|4K|UHD') { return 4 }; if ($q -match '1080') { return 3 }; if ($q -match '720') { return 2 }
    return 1
}

function Update-ReleaseList {
    $d = $Script:RelDlg; if (-not $d -or -not $d.Items) { return }
    $maxGb = 0.0; if ([string]$d.Max.SelectedItem -match '^(\d+) GB') { $maxGb = [double]$Matches[1] }
    $q = [string]$d.Qual.SelectedItem
    $hide = [bool]$d.HideRej.IsChecked
    $d.NonEnglish = 0
    $rows = foreach ($it in $d.Items) {
        $rank = Get-ReleaseResRank $it
        if ($maxGb -gt 0 -and [double]$it['Size'] -gt $maxGb * 1GB) { continue }
        # (plain ifs: "continue" inside a PowerShell switch only leaves the switch)
        if ($q -eq '720p or better' -and $rank -lt 2) { continue }
        if ($q -eq '1080p or better' -and $rank -lt 3) { continue }
        if ($q -eq '1080p only' -and $rank -ne 3) { continue }
        if ($q -eq '4K only' -and $rank -ne 4) { continue }
        if ($hide -and $it['Rejected']) { continue }
        # English only: a copy must be labelled English (copies with no language label are left out too)
        $langs = @(([string]$it['Languages']) -split ',\s*' | Where-Object { $_ })
        if (-not ($langs -contains 'English')) { $Script:RelDlg.NonEnglish++; continue }
        $gb = [double]$it['Size'] / 1GB
        $peers = $(if ($it['Protocol'] -eq 'usenet') { 'Usenet' } elseif ([int]$it['Seeders'] -ge 0) { "$($it['Seeders']) seeders" } else { '' })
        $ageD = [double]$it['AgeDays']
        $ageT = $(if ($ageD -lt 1) { 'today' } elseif ($ageD -lt 60) { '{0:0} days' -f $ageD } elseif ($ageD -lt 730) { '{0:0} months' -f ($ageD / 30.4) } else { '{0:0} years' -f ($ageD / 365.25) })
        $extra = @(); if ($it['Languages']) { $extra += $it['Languages'] }; if ([int]$it['Score']) { $extra += "custom format score $($it['Score'])" }
        [pscustomobject]@{
            Guid = $it['Guid']; IndexerId = $it['IndexerId']; Title = $it['Title']; Size = [double]$it['Size']; Rank = $rank; Seeders = [int]$it['Seeders']; AgeDays = $ageD
            Quality = $(if ($it['Quality']) { $it['Quality'] } else { 'Unknown' })
            QBrush = @('#7B7266', '#C8432B', '#D9902F', '#3F86B0', '#3E8E4F')[$rank]
            SizeText = $(if ($gb -ge 1) { '{0:0.0} GB' -f $gb } else { '{0:0} MB' -f ($gb * 1024) })
            SizeBrush = $(if ($gb -le 4) { '#2A7F7A' } elseif ($gb -le 12) { '#1F1B16' } else { '#C8432B' })
            PeersText = $peers; AgeText = $ageT; Indexer = $it['Indexer']
            Extra = ($extra -join '  ·  '); ExtraVis = $(if ($extra.Count) { 'Visible' } else { 'Collapsed' })
            Rejected = [bool]$it['Rejected']; RejectText = $(if ($it['Rejected']) { 'Radarr would refuse this: ' + $it['Rejections'] } else { '' })
            RejectVis = $(if ($it['Rejected']) { 'Visible' } else { 'Collapsed' }); Opac = $(if ($it['Rejected']) { 0.6 } else { 1.0 })
        }
    }
    $rows = @($rows)
    $rows = switch ([string]$d.Sort.SelectedItem) {
        'Largest first' { @($rows | Sort-Object Size -Descending) }
        'Most seeders'  { @($rows | Sort-Object @{ e = { $_.Seeders }; d = $true }, Size) }
        'Best quality'  { @($rows | Sort-Object @{ e = { $_.Rank }; d = $true }, Size) }
        'Newest first'  { @($rows | Sort-Object AgeDays, Size) }
        'Smallest first' { @($rows | Sort-Object Size) }
        default         { @($rows | Sort-Object Size -Descending) }
    }
    $d.List.ItemsSource = $rows
    $d.Count.Text = "$($rows.Count) cop$(if ($rows.Count -eq 1) { 'y' } else { 'ies' })"
}

function Invoke-ReleaseGrab {
    $d = $Script:RelDlg; if (-not $d) { return }
    $it = $d.List.SelectedItem; if (-not $it) { return }
    $msg = "Download this copy of $($d.Label)?`n`n$($it.Title)`n$($it.Quality)  ·  $($it.SizeText)  ·  $($it.Indexer)$(if ($it.PeersText) { '  ·  ' + $it.PeersText })`n`n" +
           "Radarr sends it to your download client now, and swaps it in for your current copy when the download finishes."
    if ($it.Rejected) { $msg += "`n`nHeads up — Radarr would normally refuse this one: $($it.RejectText.Replace('Radarr would refuse this: ', ''))" }
    if (-not (Ask $msg $d.Win)) { return }
    $vars = @{ Guid = [string]$it.Guid; IndexerId = [int]$it.IndexerId; Release = [string]$it.Title; Label = $d.Label; MovieId = $d.MovieId; TmdbId = $d.TmdbId; Quality = $it.Quality; Size = $it.SizeText }
    $d.Win.Close()
    Show-Toast "Sending your pick to Radarr…" "$($vars.Quality)  ·  $($vars.Size)" 'wait' 5
    Invoke-Async "Sending your pick for $($vars.Label) to Radarr…" { param($v) [void](Invoke-Radarr 'POST' '/release' @{ guid = $v.Guid; indexerId = $v.IndexerId }); $true } $vars {
        param($r, $v)
        Write-Log "Radarr: you picked $($v.Release) ($($v.Size)) for $($v.Label)."
        Show-Toast "Sent to Radarr: $($v.Label)" "$($v.Quality)  ·  $($v.Size)`nI'll check it reached your download client." 'ok' 10
        $Script:RadarrActivity[[string]$v.TmdbId] = "You picked a $($v.Quality) copy ($($v.Size)) — sent to Radarr"
        if ($UI.navUpgrades.IsChecked) { Refresh-Upgrades }
        Add-Pick $v.MovieId $v.Label $v.TmdbId $v.Release $v.Quality $v.Size
        Start-RadarrWatch $v.MovieId 0 $v.Label $v.TmdbId 'grab'
    } { param($err) Tell ("Radarr didn't take that one.`n`n" + $err + "`n`n(The list goes stale after about half an hour — open Choose a copy again.)") 'Warning' }
}


# =====================================================================================
#  Your picks — copies you chose in "Choose a copy". Picture House follows each one until Radarr
#  swaps it in, and if Radarr holds it back (e.g. "not an upgrade") offers "Import it anyway".
# =====================================================================================
$Files.Picks = Join-Path $DataDir 'radarr-picks.json'
$Script:Picks = @{}
$j = PH-LoadJson $Files.Picks
if ($j) { foreach ($k in @($j.Keys)) { $Script:Picks[$k] = $j[$k] } }
Remove-Variable j -ErrorAction SilentlyContinue

function Save-Picks { PH-SaveJson $Script:Picks $Files.Picks }

function Add-Pick([int]$movieId, [string]$title, [int]$tmdbId, [string]$release, [string]$quality, [string]$size) {
    $Script:Picks[[string]$movieId] = @{ MovieId = $movieId; Title = $title; TmdbId = $tmdbId; Release = $release; Quality = $quality; Size = $size
                                         Picked = (Get-Date).ToUniversalTime().ToString('s'); State = 'sent'; Note = ''; DownloadId = ''; Warned = $false }
    Save-Picks
    Refresh-Picks
}

$PicksWork = {
    param($sync, $p)
    $sync.Status = 'Checking on the copies you picked…'
    $h = @{ 'X-Api-Key' = $p.Key; Accept = 'application/json' }
    $base = $p.Url + '/api/v3'
    $out = @{}
    # ask Radarr to re-read your download client first, so the % is up to the moment (Radarr otherwise refreshes about once a minute)
    if ($p.Refresh) {
        try { [void](Invoke-RestMethod -Method Post -Uri "$base/command" -Headers $h -Body '{"name":"RefreshMonitoredDownloads"}' -ContentType 'application/json' -TimeoutSec 20 -UseBasicParsing); Start-Sleep -Seconds 2 } catch { Write-Verbose ('worker, no log: optional; Radarr refreshes by itself within a minute' + ': ' + $_.Exception.Message) }
    }
    foreach ($pk in @($p.Picks)) {
        $mid = [int]$pk.MovieId
        $r = @{ State = ''; Note = ''; DownloadId = ''; Pct = -1 }
        try {
            $q = $null
            foreach ($x in (Invoke-RestMethod -Uri "$base/queue/details?movieId=$mid" -Headers $h -TimeoutSec 30 -UseBasicParsing)) { if ($x -and $x.title) { $q = $x; break } }
            if ($q) {
                $r.DownloadId = [string]$q.downloadId
                $ts = [string]$q.trackedDownloadState; $st = [string]$q.trackedDownloadStatus
                $msgs = @($q.statusMessages | ForEach-Object { @($_.messages) } | Where-Object { $_ } | Select-Object -Unique)
                if ([double]$q.size -gt 0) { $r.Pct = [int](100 * (1 - [double]$q.sizeleft / [double]$q.size)) }
                if ($ts -match 'failed' -or $st -eq 'error') { $r.State = 'failed'; $r.Note = ($msgs -join ' ') }
                elseif ($ts -in @('importPending', 'importBlocked') -or ($st -eq 'warning' -and [double]$q.sizeleft -le 0)) { $r.State = 'stuck'; $r.Note = ($msgs -join ' ') }
                elseif ($ts -eq 'importing') { $r.State = 'importing' }
                else { $r.State = 'downloading'; if ($st -eq 'warning') { $r.Note = ($msgs -join ' ') } }
            } else {
                $m = Invoke-RestMethod -Uri "$base/movie/$mid" -Headers $h -TimeoutSec 30 -UseBasicParsing
                $added = [datetime]::MinValue
                if ($m.movieFile -and $m.movieFile.dateAdded) {
                    if ($m.movieFile.dateAdded -is [datetime]) { $added = $m.movieFile.dateAdded.ToUniversalTime() }
                    else { [void][datetime]::TryParse([string]$m.movieFile.dateAdded, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AdjustToUniversal, [ref]$added) }
                }
                $picked = [datetime]::Parse([string]$pk.Picked, [Globalization.CultureInfo]::InvariantCulture)
                if ($added -gt $picked.AddMinutes(-2)) { $r.State = 'imported'; $r.Note = [string]$m.movieFile.quality.quality.name }
                else { $r.State = 'gone' }
            }
        } catch { $r.State = 'error'; $r.Note = $_.Exception.Message }
        $out[[string]$mid] = $r
    }
    $sync.Result = $out
}

function Start-PicksCheck {
    if (-not $Script:Picks.Count -or -not $Settings.RadarrUrl -or -not $Settings.RadarrKey) { return }
    if (Test-Busy 'Picks') { return }
    $active = @($Script:Picks.Values | Where-Object { [string]$_['State'] -in @('sent', 'downloading', 'importing') }).Count
    [void](Start-BgJob 'Picks' $PicksWork @{ Url = (Normalize-ServiceUrl $Settings.RadarrUrl); Key = ([string]$Settings.RadarrKey).Trim(); Picks = @($Script:Picks.Values); Refresh = ($active -gt 0) } $null ${function:On-PicksDone})
}

function On-PicksDone($sync) {
    if (-not $sync.Result) { return }
    $changed = $false
    foreach ($k in @($sync.Result.Keys)) {
        $pk = $Script:Picks[$k]; if (-not $pk) { continue }
        $r = $sync.Result[$k]
        if ($r.State -eq 'error') { continue }   # Radarr not reachable right now — try again later
        $old = [string]$pk['State']
        $pk['Note'] = $r.Note; if ($r.DownloadId) { $pk['DownloadId'] = $r.DownloadId }; $pk['Pct'] = $r.Pct
        $title = [string]$pk['Title']
        # (plain ifs: "continue" inside a PowerShell switch only leaves the switch)
        if ($r.State -eq 'stuck' -and $old -ne 'stuck') {
            Show-Toast "Radarr is holding back $title" ("The download finished, but Radarr won't swap it in by itself" + $(if ($r.Note) { ":`n$($r.Note)" } else { '.' })) 'warn' 0 'Import it anyway' { param($id) Invoke-ImportAnyway $id } ([int]$k)
        }
        if ($r.State -eq 'imported') {
            Show-Toast "$title has been upgraded" ("Radarr swapped in the copy you picked$(if ($r.Note) { " ($($r.Note))" }). Rescan the NAS to see it here.") 'ok' 15
            $Script:RadarrActivity[[string]$pk['TmdbId']] = "Upgraded to the $(if ($r.Note) { $r.Note } else { 'copy you picked' }) — rescan to see it"
            $Script:Picks.Remove($k); $changed = $true; continue
        }
        if ($r.State -eq 'failed') {
            Show-Toast "The download of $title failed" ($(if ($r.Note) { $r.Note } else { 'Look in Radarr → Activity for the reason.' }) + "`nOpen Choose a copy again to pick another.") 'warn' 0
            $Script:Picks.Remove($k); $changed = $true; continue
        }
        if ($r.State -eq 'gone') {
            # not in the queue and no new file: only give up after a while (it may not have reached the queue yet)
            $picked = PH-Date $pk['Picked']
            if ($old -in @('downloading', 'importing', 'stuck') -or $picked -lt (Get-Date).ToUniversalTime().AddHours(-6)) {
                Show-Toast "$title isn't in Radarr's queue any more" 'It was removed or failed — check Radarr → Activity → History.' 'wait' 15
                $Script:Picks.Remove($k); $changed = $true; continue
            }
        }
        if ($r.State -and $r.State -ne 'gone') { $pk['State'] = $r.State }
        $changed = $true
    }
    if ($changed) { Save-Picks }
    Refresh-Picks
    Set-PicksPace
}

function Invoke-ImportAnyway([int]$movieId) {
    $pk = $Script:Picks[[string]$movieId]; if (-not $pk) { return }
    $title = [string]$pk['Title']
    $msg = "Import the copy you picked for $title anyway?`n`n$($pk['Release'])`n$($pk['Quality'])  ·  $($pk['Size'])`n`n" +
           "Radarr will swap it in for your current copy — Radarr removes the old file (to its recycle bin, if you've set one in Radarr → Settings → Media Management).`n`n" +
           "Nothing else is changed — your Radarr settings stay as they are."
    if (-not (Ask $msg)) { return }
    Invoke-Async "Importing $title…" {
        param($v)
        $dl = $v.DownloadId
        if (-not $dl) { foreach ($x in @(Invoke-Radarr 'GET' "/queue/details?movieId=$($v.MovieId)" $null)) { if ($x -and $x.downloadId) { $dl = [string]$x.downloadId; break } } }
        if (-not $dl) { return @{ State = 'nodownload' } }
        $cands = @(Invoke-Radarr 'GET' ("/manualimport?downloadId=" + [uri]::EscapeDataString($dl) + "&filterExistingFiles=false") $null | Where-Object { $_ -and $_.path })
        # the film itself, not samples or extras: the biggest video file
        $f = @($cands | Where-Object { [string]$_.path -match '\.(mkv|mp4|avi|m4v|ts|m2ts|wmv|mov|iso)$' -and [string]$_.path -notmatch '(?i)[\\/._-]sample[\\/._-]' } | Sort-Object { [double]$_.size } -Descending | Select-Object -First 1)
        if (-not $f.Count) { return @{ State = 'nofile' } }
        $f = $f[0]
        $item = @{ path = [string]$f.path; movieId = $v.MovieId; downloadId = $dl; releaseGroup = [string]$f.releaseGroup }
        if ($f.folderName) { $item.folderName = [string]$f.folderName }
        if ($f.quality) { $item.quality = $f.quality }
        if ($f.languages) { $item.languages = @($f.languages) }
        if ($null -ne $f.indexerFlags) { $item.indexerFlags = [int]$f.indexerFlags }
        [void](Invoke-Radarr 'POST' '/command' @{ name = 'ManualImport'; importMode = 'auto'; files = @($item) })
        return @{ State = 'importing'; Path = [string]$f.path }
    } @{ MovieId = $movieId; DownloadId = [string]$pk['DownloadId']; Title = $title } {
        param($r, $v)
        $title = $v.Title
        if ($r.State -eq 'nodownload') { Tell "Radarr hasn't got that download in its queue any more, so there's nothing to import.`n`nCheck Radarr → Activity." 'Warning'; return }
        if ($r.State -eq 'nofile') { Tell "Radarr couldn't find the downloaded film file to import.`n`nIt may still be unpacking — try again in a minute, or use Radarr → Activity → Queue → Manual Import." 'Warning'; return }
        Write-Log "Radarr: import anyway for $title ($($r.Path))."
        $pk = $Script:Picks[[string]$v.MovieId]; if ($pk) { $pk['State'] = 'importing'; Save-Picks; Refresh-Picks }
        Show-Toast "Importing $title" 'Radarr is swapping it in now — I''ll tell you when it''s done.' 'wait' 10
        $Script:PicksTimer.Interval = [TimeSpan]::FromSeconds(20)   # check back soon
    } { param($err) Tell ("Radarr wouldn't import it.`n`n" + $err + "`n`nYou can still do it in Radarr → Activity → Queue → Manual Import.") 'Warning' }
}

function Remove-Pick([int]$movieId) { $Script:Picks.Remove([string]$movieId); Save-Picks; Refresh-Picks }

# the "Your picks" strip on the Upgrades page
function Refresh-Picks {
    $rows = foreach ($pk in @($Script:Picks.Values | Sort-Object { [string]$_['Picked'] } -Descending)) {
        $st = [string]$pk['State']; $pct = [int]$pk['Pct']
        $text = switch ($st) {
            'downloading' { 'Downloading' + $(if ($pct -ge 0) { " — $pct%" } else { '' }) }
            'stuck'       { 'Downloaded, but Radarr is holding it back' + $(if ($pk['Note']) { ': ' + $pk['Note'] } else { '' }) }
            'importing'   { 'Being swapped in…' }
            default       { 'Sent to Radarr — waiting for it to start' }
        }
        [pscustomobject]@{ Pct = [double][math]::Max(0, $pct); PctVis = $(if ($st -eq 'downloading' -and $pct -ge 0) { 'Visible' } else { 'Collapsed' })
                           Title = [string]$pk['Title']; Detail = "$($pk['Quality'])  ·  $($pk['Size'])  ·  $($pk['Release'])"; StateText = $text
                           StateBrush = $(if ($st -eq 'stuck') { '#C8432B' } else { $(if ($Script:PHDark) { '#8CC9C3' } else { '#173F3E' }) })
                           ImportTag = "import|$($pk['MovieId'])"; ImportVis = $(if ($st -eq 'stuck') { 'Visible' } else { 'Collapsed' }); ForgetTag = "forget|$($pk['MovieId'])" }
    }
    $rows = @($rows)
    $UI.icPicks.ItemsSource = $rows
    $UI.bdPicks.Visibility = $(if ($rows.Count) { 'Visible' } else { 'Collapsed' })
}

# check every few minutes while you have picks on the go
$Script:PicksTimer = New-Object Windows.Threading.DispatcherTimer
$Script:PicksTimer.Interval = [TimeSpan]::FromMinutes(2)
$Script:PicksTimer.Add_Tick({ Set-PicksPace; Start-PicksCheck })
function Set-PicksPace {
    # every 10 seconds while you're watching a download on the Upgrades page, every 2 minutes otherwise
    $active = @($Script:Picks.Values | Where-Object { [string]$_['State'] -in @('sent', 'downloading', 'importing') }).Count
    $fast = ($active -gt 0 -and $UI.navUpgrades.IsChecked -and $Window.IsActive)
    $Script:PicksTimer.Interval = $(if ($fast) { [TimeSpan]::FromSeconds(10) } else { [TimeSpan]::FromMinutes(2) })
}

