# Picture House, part 6 of 20: background workers and scanning the NAS.
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.

# =====================================================================================
#  Background workers (scans and downloads never freeze the window)
# =====================================================================================
$Script:Jobs = New-Object Collections.ArrayList
$Script:JobTimer = New-Object Windows.Threading.DispatcherTimer
$Script:JobTimer.Interval = [TimeSpan]::FromMilliseconds(250)

function Start-BgJob([string]$Name, [scriptblock]$Work, [hashtable]$Params, [scriptblock]$OnItem, [scriptblock]$OnDone) {
    $sync = [hashtable]::Synchronized(@{ Status = "$Name…"; Pct = -1; Done = $false; Error = $null; Cancel = $false; Result = $null })
    $sync.Queue = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
    $rs = [runspacefactory]::CreateRunspace()
    $rs.ApartmentState = 'STA'; $rs.ThreadOptions = 'ReuseThread'
    $rs.Open()
    $ps = [PowerShell]::Create(); $ps.Runspace = $rs
    $runner = 'param($sync, $p, $shared, $work)
        try { . ([scriptblock]::Create($shared)); & ([scriptblock]::Create($work)) $sync $p }
        catch { $sync.Error = $_.Exception.Message }
        finally { $sync.Done = $true }'
    [void]$ps.AddScript($runner).AddArgument($sync).AddArgument($Params).AddArgument($SharedCode).AddArgument($Work.ToString())
    $job = @{ Name = $Name; Sync = $sync; PS = $ps; RS = $rs; Handle = $ps.BeginInvoke(); OnItem = $OnItem; OnDone = $OnDone }
    [void]$Script:Jobs.Add($job)
    Update-BusyUi
    if (-not $Script:JobTimer.IsEnabled) { $Script:JobTimer.Start() }
    return $job
}

function Pump-Jobs {
    foreach ($job in @($Script:Jobs)) {
        $item = $null; $n = 0
        while ($n -lt 100 -and $job.Sync.Queue.TryDequeue([ref]$item)) {
            $n++
            if ($job.OnItem) { try { & $job.OnItem $item } catch { Write-Log "OnItem ($($job.Name)): $($_.Exception.Message)" } }
        }
        if ($job.Sync.Done -and $job.Sync.Queue.IsEmpty) {
            try { [void]$job.PS.EndInvoke($job.Handle) } catch { Write-Verbose ('the worker''s own errors are in $job.Sync.Error, logged below' + ': ' + $_.Exception.Message) }
            try { $job.PS.Dispose(); $job.RS.Close(); $job.RS.Dispose() } catch { Write-Verbose ('disposing: nothing left to do' + ': ' + $_.Exception.Message) }
            $Script:Jobs.Remove($job)
            if ($job.Sync.Error) { Write-Log "$($job.Name): $($job.Sync.Error)" }
            if ($UI.txtStatus.Text.StartsWith([string]$job.Sync.Status)) { $UI.txtStatus.Text = '' }   # don't leave 'Getting…' behind
            if ($job.OnDone) { try { & $job.OnDone $job.Sync } catch { Write-Log "OnDone ($($job.Name)): $($_.Exception.ToString())"; Status "$($job.Name) hit a problem — see the log." } }
        }
    }
    Update-BusyUi
    if ($Script:Jobs.Count -eq 0) { $Script:JobTimer.Stop() }
}
$Script:JobTimer.Add_Tick({ Pump-Jobs })

# ---- Notifications: a card in the bottom-right that says what happened (click to close) ----
function Show-Toast([string]$title, [string]$text = '', [string]$kind = 'ok', [int]$seconds = 9, [string]$actionText = '', [scriptblock]$action = $null, $actionArg = $null) {
    # seconds 0 = stays until you click it; actionText/action add a button (e.g. "Import it anyway")
    try {
        $bg = switch ($kind) { 'warn' { '#8E2F1F' } 'wait' { '#2A4A6B' } default { '#173F3E' } }
        $icon = switch ($kind) { 'warn' { '!' } 'wait' { '…' } default { '✓' } }
        $bc = New-Object Windows.Media.BrushConverter
        $cream = $bc.ConvertFromString('#F6EBD9')
        $b = New-Object Windows.Controls.Border
        $b.Background = $bc.ConvertFromString($bg); $b.CornerRadius = New-Object Windows.CornerRadius 10
        $b.Padding = New-Object Windows.Thickness 16, 12, 16, 14; $b.Margin = New-Object Windows.Thickness 0, 10, 0, 0; $b.Cursor = [Windows.Input.Cursors]::Hand
        $b.Effect = New-Object Windows.Media.Effects.DropShadowEffect -Property @{ BlurRadius = 18; ShadowDepth = 4; Direction = 270; Opacity = 0.35 }
        $g = New-Object Windows.Controls.Grid
        $c0 = New-Object Windows.Controls.ColumnDefinition; $c0.Width = New-Object Windows.GridLength 34
        [void]$g.ColumnDefinitions.Add($c0); [void]$g.ColumnDefinitions.Add((New-Object Windows.Controls.ColumnDefinition))
        $ic = New-Object Windows.Controls.TextBlock; $ic.Text = $icon; $ic.FontSize = 20; $ic.FontWeight = [Windows.FontWeights]::Bold; $ic.Foreground = $cream; $ic.VerticalAlignment = 'Top'
        $sp = New-Object Windows.Controls.StackPanel; [Windows.Controls.Grid]::SetColumn($sp, 1)
        $t1 = New-Object Windows.Controls.TextBlock; $t1.Text = $title; $t1.FontFamily = 'Georgia'; $t1.FontSize = 16; $t1.Foreground = $cream; $t1.TextWrapping = 'Wrap'
        [void]$sp.Children.Add($t1)
        if ($text) { $t2 = New-Object Windows.Controls.TextBlock; $t2.Text = $text; $t2.FontSize = 12.5; $t2.Foreground = $cream; $t2.Opacity = 0.85; $t2.TextWrapping = 'Wrap'; $t2.Margin = New-Object Windows.Thickness 0, 4, 0, 0; [void]$sp.Children.Add($t2) }
        if ($actionText -and $action) {
            $btn = New-Object Windows.Controls.Button
            $btn.Content = $actionText; $btn.Margin = New-Object Windows.Thickness 0, 10, 0, 0; $btn.Padding = New-Object Windows.Thickness 14, 5, 14, 5
            $btn.HorizontalAlignment = 'Left'; $btn.Cursor = [Windows.Input.Cursors]::Hand; $btn.BorderThickness = New-Object Windows.Thickness 0
            $btn.Background = $bc.ConvertFromString('#F6EBD9'); $btn.Foreground = $bc.ConvertFromString('#1F1B16'); $btn.FontWeight = [Windows.FontWeights]::SemiBold
            $btn.Tag = @{ Action = $action; Arg = $actionArg }
            $btn.Add_Click({ $t = $this.Tag; try { & $t.Action $t.Arg } catch { Write-Log "Toast action: $($_.Exception.Message)" } })
            [void]$sp.Children.Add($btn)
        }
        [void]$g.Children.Add($ic); [void]$g.Children.Add($sp); $b.Child = $g
        $b.Add_MouseLeftButtonUp({ $UI.spToasts.Children.Remove($this) })
        [void]$UI.spToasts.Children.Add($b)
        while ($UI.spToasts.Children.Count -gt 4) { $UI.spToasts.Children.RemoveAt(0) }
        if ($seconds -gt 0) {
            $tm = New-Object Windows.Threading.DispatcherTimer; $tm.Interval = [TimeSpan]::FromSeconds([math]::Max(3, $seconds)); $tm.Tag = $b
            $tm.Add_Tick({ $this.Stop(); $UI.spToasts.Children.Remove($this.Tag) })
            $tm.Start()
        }
        Status ($title + $(if ($text) { ' — ' + $text } else { '' }))
    } catch { Status $title }
}

function Test-Busy([string]$name) { return (@($Script:Jobs | Where-Object { $_.Name -eq $name }).Count -gt 0) }

function Update-BusyUi {
    if ($Script:Jobs.Count -gt 0) {
        $j = $Script:Jobs[0]
        $fg = @($Script:Jobs | Where-Object { $_.Name -notin @('People', 'Awards', 'Depts', 'Picks') }); if ($fg.Count) { $j = $fg[0] }   # long background people job shows last
        $UI.bdBusy.Visibility = 'Visible'
        $label = switch ($j.Name) { 'Scan' { 'Scanning the NAS' } 'Fetch' { 'Fetching film info' } 'Collections' { 'Checking collections' } 'Upcoming' { 'Checking Radarr' } 'Person' { 'Getting person details' } 'People' { 'Getting cast & crew details' } 'Depts' { 'Sorting actors from producers' } 'Awards' { 'Checking awards' } 'RadarrWatch' { 'Waiting on Radarr' } 'RadarrList' { 'Asking Radarr' } 'Releases' { 'Asking your indexers' } 'Talking' { 'Talking to Radarr / Seerr' } 'Picks' { 'Checking your Radarr picks' } default { [string]$j.Name } }
        if ($Script:Jobs.Count -gt 1) { $label += "  (+$($Script:Jobs.Count - 1))" }
        $UI.txtBusyLabel.Text = $label
        $pct = [int]$j.Sync.Pct
        if ($pct -lt 0) { $UI.pbBusy.IsIndeterminate = $true; $UI.txtBusyPct.Text = '' }
        else { $UI.pbBusy.IsIndeterminate = $false; $UI.pbBusy.Value = [double]$pct; $UI.txtBusyPct.Text = "$pct%" }
        $extra = ''; if ($Script:Jobs.Count -gt 1) { $extra = "   (+$($Script:Jobs.Count - 1) more)" }
        Status ([string]$j.Sync.Status + $extra)
    } else {
        $UI.bdBusy.Visibility = 'Collapsed'
    }
    $UI.btnScan.IsEnabled = -not (Test-Busy 'Scan')
    $UI.btnMatchAll.IsEnabled = -not (Test-Busy 'Fetch')
}

# =====================================================================================
#  Talk to Radarr / Seerr in the background so the window never freezes while they answer.
#  Invoke-Async runs a script block on a worker (with Invoke-Radarr / Invoke-Seerr available),
#  then calls OnOk with whatever it returned, or OnFail with the error.
# =====================================================================================
$Script:AsyncFuncNames = @('Normalize-ServiceUrl', 'Get-HttpErrorDetail', 'Expand-JsonList', 'Invoke-Radarr', 'Invoke-Seerr',
                           'PH-JsonStr', 'PH-ToJson', 'PH-ConvertToJson')
$AsyncWork = {
    param($sync, $p)
    . ([scriptblock]::Create($p.Funcs))
    $Settings = $p.Settings
    $sync.Status = $p.Label
    $work = [scriptblock]::Create($p.Work)
    try { $sync.Result = @{ Value = (& $work $p.Vars) } }
    catch { $sync.Code = $_.Exception.Data['Code']; throw }
}
function Invoke-Async([string]$label, [scriptblock]$work, [hashtable]$vars, [scriptblock]$onOk, [scriptblock]$onFail) {
    if (-not $Script:AsyncFuncs) {
        $Script:AsyncFuncs = (@($Script:AsyncFuncNames | ForEach-Object { "function $_ {`n" + (Get-Item "function:$_").Definition + "`n}" }) -join "`n")
    }
    $snap = @{ RadarrUrl = $Settings.RadarrUrl; RadarrKey = $Settings.RadarrKey; SeerrUrl = $Settings.SeerrUrl; SeerrKey = $Settings.SeerrKey }
    $job = Start-BgJob 'Talking' $AsyncWork @{ Funcs = $Script:AsyncFuncs; Settings = $snap; Label = $label; Work = $work.ToString(); Vars = $(if ($vars) { $vars } else { @{} }) } $null ${function:On-AsyncDone}
    # callbacks get (result, vars) — PowerShell script blocks don't remember the caller's variables, so pass what they need in $vars
    $job.Sync.OnOk = $onOk; $job.Sync.OnFail = $onFail; $job.Sync.Vars = $(if ($vars) { $vars } else { @{} })
}
function On-AsyncDone($sync) {
    if ($sync.Error) {
        if ($sync.OnFail) { try { & $sync.OnFail ([string]$sync.Error) $sync.Vars $sync.Code } catch { Write-Log "Async fail handler: $($_.Exception.Message)" } }
        else { Tell ([string]$sync.Error) 'Warning' }
        return
    }
    if ($sync.OnOk) {
        $v = $null; if ($sync.Result) { $v = $sync.Result.Value }
        try { & $sync.OnOk $v $sync.Vars } catch { Write-Log "Async result handler: $($_.Exception.Message)"; Tell ("Something went wrong:`n" + $_.Exception.Message) 'Warning' }
    }
}

# =====================================================================================
#  Scanning the NAS
# =====================================================================================
$ScanWork = {
    param($sync, $p)
    $exts = @($p.Exts)
    $Global:PH_UserSkip = @($p.Ignore)
    $thumbDir = $p.ThumbDir
    $useNfo = [bool]$p.UseNfo
    $films = New-Object Collections.ArrayList
    $shelves = New-Object Collections.ArrayList
    $shelfSeen = @{}
    $errors = New-Object Collections.ArrayList
    $nfoMeta = @{}
    $failedRoots = New-Object Collections.ArrayList

    function Add-Shelf([string]$name, [string]$path, [string]$root, [int]$depth) {
        if ($shelfSeen.ContainsKey($name)) { return }
        $shelfSeen[$name] = $true
        [void]$shelves.Add(@{ Name = $name; Path = $path; Root = $root; Depth = $depth })
    }
    function Get-Files($di) { try { return , @($di.GetFiles()) } catch { [void]$errors.Add(@{ Type = 'Unreadable folder'; Path = $di.FullName; Shelf = ''; Detail = $_.Exception.Message }); return , @() } }
    function Get-Dirs($di) { try { return , @($di.GetDirectories() | Where-Object { -not (PH-IsSkipDir $_.Name) -and -not ($_.Attributes -band [IO.FileAttributes]::Hidden) }) } catch { <# no log in the scan worker; Get-Files lists an unreadable folder under Health #> return , @() } }
    function Test-Video($f) { return ($exts -contains $f.Extension.ToLowerInvariant()) }
    function Get-Videos($files) {
        return , @($files | Where-Object { (Test-Video $_) -and -not ($_.BaseName -match '(?i)(^|[\.\-_ ])sample([\.\-_ ]|$)' -and $_.Length -lt 500MB) -and -not ($_.BaseName -match '(?i)-(trailer|featurette|behindthescenes|deleted|interview|scene|short|other)$') })
    }
    function Get-PartGroups($vids) {
        $groups = @{}
        foreach ($v in $vids) {
            $b = $v.BaseName; $part = 1
            $m = [regex]::Match($b, '(?i)[ _\.\-\(\[]*(?:cd|dvd|part|pt|disc|disk)[ _\.\-]*([1-9])[\)\]]?$')
            if ($m.Success) { $part = [int]$m.Groups[1].Value; $b = $b.Substring(0, $m.Index) }
            $gk = $b.Trim().ToLowerInvariant()
            if (-not $groups.ContainsKey($gk)) { $groups[$gk] = @{ Base = $b.Trim(); Files = (New-Object Collections.ArrayList); Size = [long]0 } }
            [void]$groups[$gk].Files.Add(@{ Part = $part; File = $v })
            $groups[$gk].Size += $v.Length
        }
        $out = New-Object Collections.ArrayList
        foreach ($g in $groups.Values) {
            $sorted = @($g.Files | Sort-Object { $_.Part } | ForEach-Object { $_.File })
            [void]$out.Add(@{ Base = $g.Base; Files = $sorted; Size = $g.Size })
        }
        return , @($out | Sort-Object { $_.Size } -Descending)
    }
    function Find-Art($files, [string[]]$names) {
        foreach ($n in $names) {
            $hit = @($files | Where-Object { $_.Name -ieq $n } | Select-Object -First 1)
            if ($hit.Count) { return $hit[0].FullName }
        }
        return $null
    }
    # ---- real picture size, read from the file's own details (what Explorer shows under Properties > Details)
    $knownRes = $p.KnownRes; if (-not $knownRes) { $knownRes = @{} }
    $script:shell = $null; $script:nsCache = @{}; $script:probed = 0
    function Get-VideoRes([string]$file, [long]$size) {
        $k = $file.ToLowerInvariant() + '|' + $size
        if ($knownRes.ContainsKey($k)) { return [string]$knownRes[$k] }
        $res = ''
        if ($file -match '(?i)\.(mkv|webm|mk3d)$') {
            $mw = PH-MkvWidth $file
            if ($mw -gt 0) { $res = PH-ResFromWidth ([int]$mw); $knownRes[$k] = $res; return $res }
        }
        try {
            if (-not $script:shell) { $script:shell = New-Object -ComObject Shell.Application }
            $dir = [IO.Path]::GetDirectoryName($file)
            $ns = $script:nsCache[$dir]
            if (-not $ns) { $ns = $script:shell.Namespace($dir); $script:nsCache[$dir] = $ns }
            if ($ns) {
                $item = $ns.ParseName([IO.Path]::GetFileName($file))
                if ($item) {
                    $w = 0; $h = 0
                    try { $w = [int]$item.ExtendedProperty('System.Video.FrameWidth') } catch { Write-Verbose ('probing: no width from Windows' + ': ' + $_.Exception.Message) }
                    try { $h = [int]$item.ExtendedProperty('System.Video.FrameHeight') } catch { Write-Verbose ('probing: no height from Windows' + ': ' + $_.Exception.Message) }
                    if ($w -gt 0) { $res = PH-ResFromWidth $w }
                    elseif ($h -gt 0) { $res = $(if ($h -ge 1600) { '4K' } elseif ($h -ge 1000) { '1080p' } elseif ($h -ge 700) { '720p' } else { 'SD' }) }
                }
            }
        } catch { Write-Verbose ('Carried on after a small problem' + ': ' + $_.Exception.Message) }   # probing, once per video in the scan worker (no log): a blank is tried again next scan
        $script:probed++
        if ($res) { $knownRes[$k] = $res }   # blanks aren't remembered, so they're tried again next scan
        return $res
    }

    function Add-Record($rec, [string]$nfoPath, [string]$poster, [string]$fanart) {
        $rec.LocalPoster = $poster; $rec.LocalFanart = $fanart; $rec.Nfo = $nfoPath
        if ($poster) { $t = PH-MakeThumb $poster $thumbDir 260; if ($t) { $rec.LocalThumb = $t } }
        if ($useNfo -and $nfoPath) {
            $nm = PH-ReadNfo $nfoPath
            if ($nm) {
                if (-not $rec.Res -and $nm.Width -gt 0) { $rec.Res = PH-ResFromWidth $nm.Width }
                if (-not $rec.TmdbHint -and $nm.TmdbId) { $rec.TmdbHint = $nm.TmdbId }
                if (-not $rec.ImdbHint -and $nm.ImdbId) { $rec.ImdbHint = $nm.ImdbId }
                $nfoMeta[$rec.Key] = $nm
            }
        }
        if (-not $rec.Res -and -not $rec.Disc -and $rec.File) {
            $sync.Status = "Reading picture quality — $($rec.Title)"
            $r2 = Get-VideoRes ([string]$rec.File) ([long]$rec.Size)
            if ($r2) { $rec.Res = $r2; $rec.ResFrom = 'file' }
        }
        [void]$films.Add($rec)
        $sync.Status = "Scanning the NAS — $($films.Count) films found  ·  $($rec.Shelf)"
    }
    function New-Rec([string]$key, [string]$shelf, [string]$root) {
        return @{ Key = $key; Title = ''; Year = 0; Shelf = $shelf; Root = $root; Path = ''; File = ''; IsFolder = $false; Size = [long]0;
                  Added = ''; Ext = ''; Res = ''; Edition = ''; TmdbHint = 0; ImdbHint = ''; Parts = 1; PartFiles = @(); Disc = '';
                  LocalPoster = $null; LocalFanart = $null; LocalThumb = $null; Nfo = $null; Scanned = (Get-Date).ToString('s') }
    }

    function Add-FileFilm($group, $dirFiles, [string]$shelf, [string]$root) {
        $main = $group.Files[0]
        $rec = New-Rec $main.FullName.ToLowerInvariant() $shelf $root
        $pn = PH-ParseName $group.Base
        $rec.Title = $pn.Title; $rec.Year = $pn.Year; $rec.TmdbHint = $pn.Tmdb; $rec.ImdbHint = $pn.Imdb; $rec.Edition = $pn.Edition
        $rec.Path = $main.FullName; $rec.File = $main.FullName; $rec.Size = $group.Size
        $rec.Added = $main.CreationTime.ToString('s'); $rec.Ext = $main.Extension.TrimStart('.').ToUpperInvariant()
        $rec.Res = PH-GetRes $main.Name; $rec.Parts = $group.Files.Count; $rec.PartFiles = @($group.Files | ForEach-Object { $_.FullName })
        if ($main.Extension -ieq '.iso') { $rec.Disc = 'ISO' }
        $b = $group.Base; $mb = $main.BaseName
        $poster = Find-Art $dirFiles @("$mb-poster.jpg", "$b-poster.jpg", "$mb.jpg", "$b.jpg", "$mb-poster.png", "$mb.png", "$mb.tbn")
        $fanart = Find-Art $dirFiles @("$mb-fanart.jpg", "$b-fanart.jpg", "$mb-backdrop.jpg")
        $nfo = Find-Art $dirFiles @("$mb.nfo", "$b.nfo")
        Add-Record $rec $nfo $poster $fanart
    }

    function Add-FolderFilm($di, $files, $group, [string]$shelf, [string]$root, [string]$disc) {
        $rec = New-Rec $di.FullName.ToLowerInvariant() $shelf $root
        $pn = PH-ParseName $di.Name
        $rec.Path = $di.FullName; $rec.IsFolder = $true
        if ($disc) {
            $rec.Disc = $disc
            if ($disc -eq 'DVD') { $vt = Join-Path $di.FullName 'VIDEO_TS'; $rec.File = Join-Path $vt 'VIDEO_TS.IFO'; $rec.Res = 'SD'; $sub = $vt }
            else { $bd = Join-Path $di.FullName 'BDMV'; $rec.File = Join-Path $bd 'index.bdmv'; $rec.Res = '1080p'; $sub = $bd }
            $sz = [long]0
            try { foreach ($f in [IO.Directory]::EnumerateFiles($sub, '*', [IO.SearchOption]::AllDirectories)) { $sz += (New-Object IO.FileInfo $f).Length } } catch { Write-Verbose ('scan worker, no log: the size counts what could be read' + ': ' + $_.Exception.Message) }
            $rec.Size = $sz; $rec.Ext = $disc; $rec.Added = $di.CreationTime.ToString('s')
            if ($di.Name -match '(?i)(2160p|4k|uhd)') { $rec.Res = '4K' }
        } else {
            $main = $group.Files[0]
            $rec.File = $main.FullName; $rec.Size = $group.Size; $rec.Parts = $group.Files.Count
            $rec.PartFiles = @($group.Files | ForEach-Object { $_.FullName })
            $rec.Added = $main.CreationTime.ToString('s'); $rec.Ext = $main.Extension.TrimStart('.').ToUpperInvariant()
            $rec.Res = PH-GetRes ($di.Name + ' ' + $main.Name)
            if ($main.Extension -ieq '.iso') { $rec.Disc = 'ISO' }
            $pf = PH-ParseName $group.Base
            if (-not $pn.Year -and $pf.Year) { $pn.Year = $pf.Year }
            if (-not $pn.Tmdb -and $pf.Tmdb) { $pn.Tmdb = $pf.Tmdb }
            if (-not $pn.Imdb -and $pf.Imdb) { $pn.Imdb = $pf.Imdb }
            if (-not $pn.Edition -and $pf.Edition) { $pn.Edition = $pf.Edition }
        }
        $rec.Title = $pn.Title; $rec.Year = $pn.Year; $rec.TmdbHint = $pn.Tmdb; $rec.ImdbHint = $pn.Imdb; $rec.Edition = $pn.Edition
        $mb = ''; if ($group) { $mb = $group.Files[0].BaseName }
        $poster = Find-Art $files @('poster.jpg', 'poster.png', 'folder.jpg', 'folder.png', 'cover.jpg', 'movie.jpg', "$mb-poster.jpg", "$mb.jpg", "$mb-poster.png")
        if (-not $poster) { $hit = @($files | Where-Object { $_.Name -match '(?i)poster\.(jpe?g|png)$' } | Select-Object -First 1); if ($hit.Count) { $poster = $hit[0].FullName } }
        $fanart = Find-Art $files @('fanart.jpg', 'backdrop.jpg', 'background.jpg', 'fanart.png', "$mb-fanart.jpg", "$mb-backdrop.jpg")
        $nfo = Find-Art $files @('movie.nfo', "$mb.nfo")
        if (-not $nfo) { $hit = @($files | Where-Object { $_.Extension -ieq '.nfo' } | Select-Object -First 1); if ($hit.Count) { $nfo = $hit[0].FullName } }
        Add-Record $rec $nfo $poster $fanart
    }

    function Scan-Container($di, [string]$shelf, [int]$depth, [string]$root) {
        if ($sync.Cancel) { return }
        $files = Get-Files $di
        $loose = Get-PartGroups (Get-Videos $files)
        if ($loose.Count) { Add-Shelf $shelf $di.FullName $root ([math]::Max(0, $depth - 1)) }
        foreach ($g in $loose) { if ($sync.Cancel) { return }; Add-FileFilm $g $files $shelf $root }
        foreach ($sub in (Get-Dirs $di)) {
            if ($sync.Cancel) { return }
            $subName = $sub.Name
            $childName = $subName; if ($depth -gt 0) { $childName = "$shelf › $subName" }
            # DVD / Blu-ray folder rips
            $raw = @(); try { $raw = @($sub.GetDirectories()) } catch { Write-Verbose ('scan worker, no log: Get-Files below lists an unreadable folder under Health' + ': ' + $_.Exception.Message) }
            if (@($raw | Where-Object { $_.Name -ieq 'VIDEO_TS' }).Count) { Add-FolderFilm $sub (Get-Files $sub) $null $shelf $root 'DVD'; continue }
            if (@($raw | Where-Object { $_.Name -ieq 'BDMV' }).Count) { Add-FolderFilm $sub (Get-Files $sub) $null $shelf $root 'Blu-ray'; continue }
            $sf = Get-Files $sub
            $groups = Get-PartGroups (Get-Videos $sf)
            $hasYear = ($subName -match '[\(\[](19|20)\d{2}[\)\]]') -or ($subName -match '[\. ](19|20)\d{2}([\. ]|$)')
            if ($groups.Count -ge 1) {
                $isFilm = $hasYear -or $groups.Count -eq 1
                if (-not $isFilm -and $groups.Count -ge 2) {
                    $rest = [long]0; for ($i = 1; $i -lt $groups.Count; $i++) { $rest += $groups[$i].Size }
                    if ($groups[0].Size -gt (4 * $rest)) { $isFilm = $true }
                }
                if ($isFilm -and $depth -lt 6) { Add-FolderFilm $sub $sf $groups[0] $shelf $root ''; continue }
                Add-Shelf $childName $sub.FullName $root $depth
                Scan-Container $sub $childName ($depth + 1) $root
                continue
            }
            $subDirs = Get-Dirs $sub
            if ($subDirs.Count -eq 0) {
                if ($depth -eq 0) { Add-Shelf $childName $sub.FullName $root $depth }
                else { [void]$errors.Add(@{ Type = 'Folder with no film'; Path = $sub.FullName; Shelf = $shelf; Detail = 'No video files found' }) }
                continue
            }
            if ($hasYear) {
                # a film whose video sits one level down (e.g. "Film (2001)\1080p\film.mkv")
                $found = $false
                foreach ($sd in $subDirs) {
                    $g2 = Get-PartGroups (Get-Videos (Get-Files $sd))
                    if ($g2.Count) { Add-FolderFilm $sub $sf $g2[0] $shelf $root ''; $found = $true; break }
                }
                if ($found) { continue }
            }
            if ($depth -lt 6) { Add-Shelf $childName $sub.FullName $root $depth; Scan-Container $sub $childName ($depth + 1) $root }
        }
    }

    foreach ($root in @($p.Roots)) {
        if ($sync.Cancel) { break }
        $sync.Status = "Opening $root …"
        $di = New-Object IO.DirectoryInfo $root
        $ok = $false
        try { $ok = $di.Exists } catch { Write-Verbose ('$ok stays false, and the folder is listed as not reachable' + ': ' + $_.Exception.Message) }
        if (-not $ok) { [void]$failedRoots.Add($root); [void]$errors.Add(@{ Type = 'NAS folder not reachable'; Path = $root; Shelf = ''; Detail = 'Is the NAS on and the share available?' }); continue }
        $leaf = $di.Name; if (-not $leaf) { $leaf = $root }
        Scan-Container $di $leaf 0 $root
    }
    $sync.Result = @{ KnownRes = $knownRes; Films = $films.ToArray(); Shelves = $shelves.ToArray(); Errors = $errors.ToArray(); NfoMeta = $nfoMeta; FailedRoots = $failedRoots.ToArray(); Cancelled = [bool]$sync.Cancel }
}

$Files.ResCache = Join-Path $DataDir 'resolutions.json'
function Get-KnownRes {
    $h = @{}
    $j = PH-LoadJson $Files.ResCache
    if ($j) { foreach ($k in @($j.Keys)) { $h[$k] = [string]$j[$k] } }
    return $h
}

function Start-Scan {
    if (Test-Busy 'Scan') { return }
    if (@($Settings.Roots).Count -eq 0) { Tell 'Add your NAS film folder in Settings first.'; Select-Tab 'Settings'; return }
    $exts = @(([string]$Settings.Extensions) -split '[\s,;]+' | Where-Object { $_ } | ForEach-Object { $e = $_.ToLowerInvariant(); if (-not $e.StartsWith('.')) { $e = '.' + $e }; $e })
    [void](Start-BgJob 'Scan' $ScanWork @{ Roots = @($Settings.Roots); Exts = $exts; ThumbDir = (Join-Path $CacheDir 'thumbs'); UseNfo = [bool]$Settings.UseNfo; Ignore = @(Get-IgnoreNames); KnownRes = (Get-KnownRes) } $null ${function:On-ScanDone})
}

function Move-UserKey([string]$from, [string]$to) {
    if ($from -eq $to) { return }
    if ($Script:Meta.ContainsKey($from)) { $Script:Meta[$to] = $Script:Meta[$from]; $Script:Meta.Remove($from) }
    if ($Script:User.ContainsKey($from)) { $Script:User[$to] = $Script:User[$from]; $Script:User.Remove($from) }
    if ($Script:MatchFail.ContainsKey($from)) { $Script:MatchFail.Remove($from) }
}

function On-ScanDone($sync) {
    $r = $sync.Result
    if (-not $r) { Status ('Scan failed: ' + $sync.Error); Tell ("The scan stopped:`n`n" + $sync.Error) 'Warning'; return }
    if ($r.Cancelled) { Status 'Scan cancelled — the library was not changed.'; return }
    $old = $Script:Lib
    $new = @{}
    foreach ($f in $r.Films) { $new[[string]$f.Key] = $f }
    # keep films from NAS folders that could not be reached this time
    $failed = @($r.FailedRoots)
    if ($failed.Count) { foreach ($k in @($old.Keys)) { if ($failed -contains [string]$old[$k]['Root'] -and -not $new.ContainsKey($k)) { $new[$k] = $old[$k] } } }
    # carry info/ratings across for films that were moved or renamed outside the app
    $gone = @($old.Keys | Where-Object { -not $new.ContainsKey($_) })
    $added = @($new.Keys | Where-Object { -not $old.ContainsKey($_) })
    $moved = 0
    if ($gone.Count -and $added.Count) {
        $byLeaf = @{}
        foreach ($g in $gone) { $leaf = ([IO.Path]::GetFileName([string]$old[$g]['Path'])).ToLowerInvariant(); if ($leaf) { $byLeaf[$leaf] = $g } }
        foreach ($a in $added) {
            $leaf = ([IO.Path]::GetFileName([string]$new[$a]['Path'])).ToLowerInvariant()
            if ($byLeaf.ContainsKey($leaf)) { Move-UserKey $byLeaf[$leaf] $a; $byLeaf.Remove($leaf); $moved++ }
        }
    }
    foreach ($k in @($r.NfoMeta.Keys)) {
        $cur = $Script:Meta[$k]
        if (-not $cur -or $cur['Source'] -ne 'tmdb') { $Script:Meta[$k] = $r.NfoMeta[$k] }
    }
    $oldShelves = @($Script:Shelves)
    $Script:Lib = $new
    $Script:Shelves = @($r.Shelves)
    if ($failed.Count) { $Script:Shelves += @($oldShelves | Where-Object { $failed -contains [string]$_['Root'] }) }
    $Script:ScanErrors = @($r.Errors)
    if ($r.KnownRes) { PH-SaveJson $r.KnownRes $Files.ResCache }
    $Settings.LastScan = (Get-Date).ToString('s')
    Save-Lib; Save-Meta; Save-User; Save-Settings
    Refresh-Everything
    $newCount = @($added).Count - $moved; $goneCount = @($gone).Count - $moved
    $msg = "Scan complete — $($new.Count) films"
    if ($old.Count -gt 0) { $msg += " ($newCount new, $goneCount gone" + $(if ($moved) { ", $moved moved" } else { '' }) + ')' }
    if ($failed.Count) { $msg += "   ·   ⚠ couldn't reach: " + ($failed -join ', ') }
    Status $msg
    Start-UpcomingFetch
    if ($Settings.AutoFetch -and $Settings.TmdbKey) { Start-Fetch -OnlyMissing -Quiet }
}


