# Picture House, part 15 of 20: Back up, Start again, Clear settings and the Settings tab.
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.
[Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseDeclaredVarsMoreThanAssignments', 'AboutText', Justification = 'Used by a later part')]
param()

# =====================================================================================
#  Back up: everything you'd miss (not the picture cache, which can be re-downloaded)
# =====================================================================================
function Backup-PictureHouse {
    $dlg = New-Object Microsoft.Win32.SaveFileDialog
    $dlg.FileName = 'Picture House backup ' + (Get-Date).ToString('yyyy-MM-dd') + '.zip'
    $dlg.Filter = 'Zip file|*.zip'; $dlg.InitialDirectory = [Environment]::GetFolderPath('MyDocuments')
    if (-not $dlg.ShowDialog($Window)) { return }
    Save-Settings; Save-User; Save-Meta
    $files = @(Get-ChildItem -LiteralPath $DataDir -File | Where-Object { $_.Extension -in '.json', '.log' } | ForEach-Object { $_.FullName })
    if ($files.Count -eq 0) { Tell 'There is nothing to back up yet.'; return }
    $Window.Cursor = [Windows.Input.Cursors]::Wait
    try {
        if (Test-Path -LiteralPath $dlg.FileName) { Remove-Item -LiteralPath $dlg.FileName -Force }
        Compress-Archive -LiteralPath $files -DestinationPath $dlg.FileName -CompressionLevel Optimal
        $kb = [math]::Round((Get-Item -LiteralPath $dlg.FileName).Length / 1KB)
        Status "Backup saved: $($dlg.FileName) ($kb KB)"
        Tell ("Backup saved:`n$($dlg.FileName)`n`nTo put it back later: Utilities → Restore from backup.")
    } catch { Tell ("The backup didn't work:`n" + $_.Exception.Message) 'Warning' }
    finally { $Window.Cursor = $null }
}

# =====================================================================================
#  Start again: wipe Picture House's own data (never the NAS), keep settings
# =====================================================================================
function Clear-AllData {
    if ($Script:Jobs.Count -gt 0) { Tell 'Picture House is busy (see the bottom-right of the window). Let it finish, or press Cancel, then try again.'; return }
    $msg = "Clear all of Picture House's data?`n`n" +
           "This removes the film list, film info, posters, collections, people, the Coming soon list — and your watched history, ratings, notes and watchlist.`n`n" +
           "Kept: your settings (NAS folders, keys, player), exported files and the log.`n`n" +
           "Nothing on the NAS is touched — no films or folders are deleted."
    if (-not (Ask $msg)) { return }
    $ans = Show-PHMessage "Make a backup first?`n`nWith a backup you can put everything back later with Restore from backup." 'Warning' @('Back up, then clear', 'Clear without a backup', "Don't clear anything")
    if ($ans -eq "Don't clear anything") { return }
    if ($ans -eq 'Back up, then clear') {
        Backup-PictureHouse
        if (-not (Ask 'Backup done. Clear all data now?')) { return }
    }
    $Window.Cursor = [Windows.Input.Cursors]::Wait
    try {
        Hide-BigPoster
        # Picture House's own data files only — never anything outside the data folder
        $keep = @('settings.json', 'settings.json.bak', 'picture-house.log', 'picture-house.log.old', 'launch.log')
        Get-ChildItem -LiteralPath $DataDir -File -ErrorAction SilentlyContinue | Where-Object { $keep -notcontains $_.Name } |
            ForEach-Object { Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue }
        foreach ($sub in 'posters', 'thumbs', 'backdrops', 'people') {
            $d = Join-Path $CacheDir $sub
            if (Test-Path -LiteralPath $d) { Get-ChildItem -LiteralPath $d -File -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue }
        }
        Get-ChildItem -LiteralPath $CacheDir -File -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
        # and forget it all in memory
        $Script:Lib = @{}; $Script:Shelves = @(); $Script:ScanErrors = @()
        $Script:Meta = @{}; $Script:MatchFail = @{}; $Script:User = @{}; $Script:Colls = @{}
        $Script:PeopleCache = @{}; $Script:PersonDept = $null; $Script:PersonWorks = $null; $Script:Awards = @{ Checked = ''; Ids = @(); Films = @{}; Lists = @{} }; $Script:RadarrMovies = $null; $Script:YearData = $null; $Script:PeopleIndex = $null; $Script:Upcoming = @(); $Script:UpcomingViews = @(); $Script:UpcomingChecked = ''
        $Script:HealthRows = @(); $Script:RadarrRows = @(); $Script:PickSkip = @(); $Script:PickKey = $null
        $Script:CurKey = $null; $Script:CurShelf = @{ Kind = 'smart'; Id = 'all' }
        $Settings.LastScan = ''
        Save-Settings
        Write-Log 'All data cleared by the user (settings kept, NAS untouched).'
    } catch { Tell ("Something went wrong while clearing:`n" + $_.Exception.Message) 'Warning' }
    finally { $Window.Cursor = $null }
    Set-DetailOpen $false
    $UI.icPeopleFilms.ItemsSource = $null; $UI.icPersonMore.ItemsSource = $null; $UI.lbPeople.ItemsSource = $null
    $UI.txtPersonName.Text = 'Pick someone'; $UI.txtPersonInfo.Text = ''; Reset-PersonDetails; $UI.ibPerson.ImageSource = $null
    $UI.icParts.ItemsSource = $null; $UI.lbColls.ItemsSource = $null
    $UI.dgHealth.ItemsSource = $null; $UI.wpHealthSummary.Children.Clear()
    Reset-PickCard
    Refresh-Everything
    Status "All data cleared — press ‘Rescan the NAS’ (or ‘Save and rescan’) to start again."
    Tell "All data cleared.`n`nPress ‘Rescan the NAS’ in the left rail when you're ready to start again."
}

# =====================================================================================
#  Clear settings: back to first-run settings (your films, info and watched history are kept)
# =====================================================================================
function Clear-AllSettings {
    if ($Script:Jobs.Count -gt 0) { Tell 'Picture House is busy (see the bottom-right of the window). Let it finish, or press Cancel, then try again.'; return }
    $msg = "Reset all settings to how they were when Picture House was first installed?`n`n" +
           "This forgets your NAS folders, TMDb / Radarr / Seerr addresses and keys, video player, folders to ignore, hidden shelves and quality profile.`n`n" +
           "Kept: your film list, film info, posters, collections, and your watched history, ratings and notes.`n`n" +
           "Nothing on the NAS is touched."
    if (-not (Ask $msg)) { return }
    if (-not (Ask "Are you sure? You'll need to enter your NAS folder and API keys again.")) { return }
    $fresh = New-DefaultSettings
    $fresh.LastScan = $Settings.LastScan
    foreach ($k in @($Settings.Keys)) { [void]$Settings.Remove($k) }
    foreach ($k in @($fresh.Keys)) { $Settings[$k] = $fresh[$k] }
    $Settings.WinMax2 = $true
    $Script:RadarrProfiles = @(); $UI.cbRadarrProfile.ItemsSource = $null
    Set-IgnoreNames
    Save-Settings
    Write-Log 'Settings reset by the user (data kept, NAS untouched).'
    Load-SettingsUi
    Refresh-Everything
    Select-Tab 'Settings'
    Status 'Settings reset — add your NAS film folder and API keys, then press Save.'
}

function Export-HealthCsv {
    if (-not $Script:HealthRows.Count) { Tell 'Run the checks first.'; return }
    $dlg = New-Object Microsoft.Win32.SaveFileDialog
    $dlg.FileName = 'Picture House health ' + (Get-Date).ToString('yyyy-MM-dd') + '.csv'
    $dlg.Filter = 'CSV file|*.csv'; $dlg.InitialDirectory = (Join-Path $DataDir 'Exports')
    if (-not $dlg.ShowDialog($Window)) { return }
    @($UI.dgHealth.ItemsSource) | Select-Object Issue, Film, Shelf, Detail, Path | Export-Csv -LiteralPath $dlg.FileName -NoTypeInformation -Encoding UTF8
    Status "Saved $($dlg.FileName)"
}

function Export-HtmlCatalogue {
    $ans = Show-PHMessage "Make a web catalogue of your films.`n`nPut the poster pictures inside the file? It then works offline, but the file is bigger. Otherwise the posters load from TMDb when you're online." 'Question' @('Put posters in the file', 'Load posters from TMDb', 'Cancel')
    if ($ans -eq 'Cancel') { return }
    $embed = ($ans -eq 'Put posters in the file')
    Status 'Building the web catalogue…'
    $Window.Cursor = [Windows.Input.Cursors]::Wait
    try {
        $visAll = Get-VisibleViews
        $films = foreach ($v in ($visAll | Sort-Object SortTitle)) {
            $m = $Script:Meta[$v.Key]; $img = ''
            if ($embed -and $v.Poster -and (Test-Path -LiteralPath $v.Poster)) { $img = 'data:image/jpeg;base64,' + [Convert]::ToBase64String([IO.File]::ReadAllBytes($v.Poster)) }
            elseif ($m -and $m['PosterPath']) { $img = 'https://image.tmdb.org/t/p/w342' + $m['PosterPath'] }
            @{ t = $v.Title; y = $v.Year; s = $v.Shelf; c = $v.ShelfBrush; g = $v.GenreText; r = $v.Rating; rt = $v.RuntimeText; q = $v.Res; o = $v.Overview
               d = ($v.DirectorNames -join ', '); a = (@($v.CastNames | Select-Object -First 6) -join ', '); w = $v.Watched; f = $v.Fav; p = $img; tm = $v.TmdbId }
        }
        $json = PH-ConvertToJson @($films)
        $json = $json.Replace('</', '<\/')
        $html = $CatalogueTemplate.Replace('__DATA__', $json).Replace('__DATE__', (Get-Date).ToString('d MMMM yyyy')).Replace('__COUNT__', ('{0:N0} film{1}' -f @($films).Count, $(if (@($films).Count -eq 1) { '' } else { 's' })))
        $out = Join-Path (Join-Path $DataDir 'Exports') ('Picture House catalogue ' + (Get-Date).ToString('yyyy-MM-dd') + '.html')
        [IO.File]::WriteAllText($out, $html, (New-Object Text.UTF8Encoding $false))
        Status "Web catalogue saved: $out"
        Start-Process $out
    } catch { Tell ("Couldn't build the catalogue:`n" + $_.Exception.Message) 'Warning' }
    finally { $Window.Cursor = $null }
}

$CatalogueTemplate = @'
<!doctype html>
<html lang="en-GB"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Picture House — film catalogue</title>
<style>
:root{--paper:#F3EEE4;--card:#FFFCF6;--ink:#1F1B16;--muted:#7B7266;--line:#E2D9C9;--accent:#C8432B;--teal:#173F3E;--cream:#F6EBD9}
*{box-sizing:border-box}body{margin:0;background:var(--paper);color:var(--ink);font:14px/1.45 "Segoe UI",system-ui,sans-serif}
header{background:var(--teal);color:var(--cream);padding:26px 32px 22px}
h1{font:italic 34px Georgia,serif;margin:0}header p{margin:4px 0 0;opacity:.7;font-size:13px}
.bar{display:flex;flex-wrap:wrap;gap:10px;padding:16px 32px;position:sticky;top:0;background:var(--paper);border-bottom:1px solid var(--line);z-index:2}
input,select{font:inherit;padding:8px 12px;border:1px solid var(--line);border-radius:8px;background:var(--card)}input{flex:1;min-width:220px}
.chips{display:flex;flex-wrap:wrap;gap:6px;padding:12px 32px 0}.chip{border:1px solid var(--line);background:var(--card);border-radius:16px;padding:4px 12px;cursor:pointer;font-size:13px}
.chip.on{background:var(--ink);color:var(--cream);border-color:var(--ink)}.chip i{display:inline-block;width:8px;height:8px;border-radius:2px;margin-right:6px}
#count{padding:10px 32px 0;color:var(--muted)}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(150px,1fr));gap:22px;padding:18px 32px 40px}
.film{cursor:pointer}.post{position:relative;aspect-ratio:2/3;border-radius:5px;overflow:hidden;box-shadow:0 4px 12px rgba(0,0,0,.18);display:flex;align-items:center;justify-content:center;color:var(--cream);font:17px Georgia,serif;text-align:center;padding:10px;transition:transform .15s}
.film:hover .post{transform:translateY(-4px)}.post img{position:absolute;inset:0;width:100%;height:100%;object-fit:cover}
.post .strip{position:absolute;left:0;right:0;bottom:0;height:4px}.post .seen{position:absolute;top:6px;right:6px;background:var(--teal);color:var(--cream);border-radius:50%;width:22px;height:22px;font:bold 12px sans-serif;display:flex;align-items:center;justify-content:center}
.film b{display:block;margin-top:8px;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}.film small{color:var(--muted)}
dialog{border:0;border-radius:12px;max-width:720px;width:92%;padding:0;background:var(--card)}dialog::backdrop{background:rgba(20,16,12,.55)}
.dl{display:flex;gap:22px;padding:24px}.dl img{width:180px;border-radius:6px;align-self:flex-start}.dl h2{font:28px Georgia,serif;margin:0 0 6px}
.dl .m{color:var(--muted);margin-bottom:12px}
.acts{display:flex;flex-wrap:wrap;gap:8px;margin-top:16px}
.pill{display:inline-flex;align-items:center;gap:6px;padding:7px 15px;border-radius:17px;font:600 13px "Segoe UI",sans-serif;text-decoration:none;cursor:pointer;border:1px solid var(--line);background:var(--card);color:var(--ink);transition:background .15s,border-color .15s}
.pill:hover{background:#ECE3D2;border-color:#D8CCB7}.pill .ic{font-size:11px;opacity:.6}
.pill.tmdb .ic{opacity:1;color:#01B4E4}.pill:focus{outline:none}.pill:focus-visible{outline:2px solid #E7B7AC;outline-offset:2px}.pill.close{background:var(--accent);border-color:var(--accent);color:#fff;margin-left:auto}.pill.close:hover{background:#A3341F}
@media(max-width:560px){.dl{flex-direction:column}.dl img{width:140px}.bar,.grid,.chips,#count{padding-left:16px;padding-right:16px}}
</style></head><body>
<header><h1>Picture House</h1><p>__COUNT__ · catalogue made __DATE__</p></header>
<div class="bar"><input id="q" placeholder="Search titles, people, genres…"><select id="sort"><option value="t">Title A–Z</option><option value="y">Newest first</option><option value="o">Oldest first</option><option value="r">Best rated</option></select><select id="seen"><option value="">Watched or not</option><option value="n">Not watched</option><option value="y">Watched</option></select></div>
<div class="chips" id="chips"></div><div id="count"></div><div class="grid" id="grid"></div>
<dialog id="dlg"><div class="dl" id="dlb"></div></dialog>
<script>
const F=__DATA__;let shelf='';const $=s=>document.querySelector(s);
const esc=s=>String(s??'').replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
const shelves=[...new Set(F.map(f=>f.s.split(' › ')[0]))].sort();
$('#chips').innerHTML='<span class="chip on" data-s="">All shelves</span>'+shelves.map(s=>{const c=F.find(f=>f.s.split(' › ')[0]===s).c;return `<span class="chip" data-s="${esc(s)}"><i style="background:${c}"></i>${esc(s)}</span>`}).join('');
$('#chips').onclick=e=>{const c=e.target.closest('.chip');if(!c)return;shelf=c.dataset.s;document.querySelectorAll('.chip').forEach(x=>x.classList.toggle('on',x===c));draw()};
function draw(){const q=$('#q').value.toLowerCase().split(/\s+/).filter(Boolean),so=$('#sort').value,se=$('#seen').value;
let L=F.filter(f=>(!shelf||f.s.split(' › ')[0]===shelf)&&(!se||(se==='y')===!!f.w)&&q.every(t=>[f.t,f.y,f.s,f.g,f.d,f.a].join(' ').toLowerCase().includes(t)));
const st=t=>t.toLowerCase().replace(/^(the|a|an)\s+/,'');
L.sort(so==='y'?(a,b)=>b.y-a.y:so==='o'?(a,b)=>(a.y||9999)-(b.y||9999):so==='r'?(a,b)=>b.r-a.r:(a,b)=>st(a.t).localeCompare(st(b.t)));
$('#count').textContent=L.length+' film'+(L.length===1?'':'s');
$('#grid').innerHTML=L.map(f=>`<div class="film" data-i="${F.indexOf(f)}"><div class="post" style="background:${f.c}">${esc(f.t)}${f.p?`<img loading="lazy" src="${f.p}" alt="">`:''}<div class="strip" style="background:${f.c}"></div>${f.w?'<div class="seen">✓</div>':''}</div><b title="${esc(f.t)}">${esc(f.t)}</b><small>${[f.y||'',f.rt].filter(Boolean).join(' · ')}</small></div>`).join('')}
$('#grid').onclick=e=>{const d=e.target.closest('.film');if(!d)return;const f=F[d.dataset.i];
$('#dlb').innerHTML=`${f.p?`<img src="${f.p}" alt="">`:''}<div><h2>${esc(f.t)}</h2><div class="m">${[f.y,f.rt,f.q,f.r?'★ '+f.r.toFixed(1):'',f.s].filter(Boolean).map(esc).join(' · ')}</div><div class="m">${esc(f.g)}</div><p>${esc(f.o)}</p>${f.d?`<p><b>Director:</b> ${esc(f.d)}</p>`:''}${f.a?`<p><b>Starring:</b> ${esc(f.a)}</p>`:''}<div class="acts">${f.tm?`<a class="pill tmdb" href="https://www.themoviedb.org/movie/${f.tm}" target="_blank" rel="noopener"><span class="ic">●</span>TMDb<span class="ic">↗</span></a>`:''}<a class="pill" href="https://www.youtube.com/results?search_query=${encodeURIComponent(f.t+' '+(f.y||'')+' trailer')}" target="_blank" rel="noopener"><span class="ic">▶</span>Trailer<span class="ic">↗</span></a><button class="pill close" autofocus onclick="dlg.close()">Close</button></div></div>`;$('#dlg').showModal()};
$('#dlg').onclick=e=>{if(e.target.id==='dlg')e.target.close()};['q','sort','seen'].forEach(i=>$('#'+i).oninput=draw);draw();
</script></body></html>
'@

# =====================================================================================
#  Settings tab
# =====================================================================================
function Load-SettingsUi {
    $UI.lbRoots.ItemsSource = @($Settings.Roots)
    $UI.chkUseNfo.IsChecked = [bool]$Settings.UseNfo
    $UI.txtExts.Text = [string]$Settings.Extensions
    $UI.txtIgnore.Text = [string]$Settings.IgnoreFolders
    $UI.txtPlayer.Text = [string]$Settings.PlayerPath
    $UI.chkWatchedOnPlay.IsChecked = [bool]$Settings.WatchedOnPlay
    switch ([string]$Settings.Look) { 'Dark' { $UI.rbLookDark.IsChecked = $true } 'System' { $UI.rbLookSystem.IsChecked = $true } default { $UI.rbLookLight.IsChecked = $true } }
    $UI.pwTmdb.Password = [string]$Settings.TmdbKey
    $UI.txtLang.Text = [string]$Settings.Language; $UI.txtRegion.Text = [string]$Settings.Region
    $UI.chkAutoFetch.IsChecked = [bool]$Settings.AutoFetch
    $UI.txtRadarrUrl.Text = [string]$Settings.RadarrUrl; $UI.pwRadarr.Password = [string]$Settings.RadarrKey
    $UI.txtSeerrUrl.Text = [string]$Settings.SeerrUrl; $UI.pwSeerr.Password = [string]$Settings.SeerrKey
    # keep the full profile list (remembered between runs); only 'Load quality profiles' refreshes it
    if (@($UI.cbRadarrProfile.Items).Count -eq 0) {
        $list = @($Script:RadarrProfiles)
        if ($list.Count -eq 0 -and $Settings.RadarrProfileName) { $list = @([pscustomobject]@{ Id = [int]$Settings.RadarrProfileId; Name = [string]$Settings.RadarrProfileName }) }
        if ($list.Count) {
            $UI.cbRadarrProfile.ItemsSource = $list
            $hit = @($list | Where-Object { $_.Id -eq [int]$Settings.RadarrProfileId }); if ($hit.Count) { $UI.cbRadarrProfile.SelectedItem = $hit[0] } else { $UI.cbRadarrProfile.SelectedIndex = 0 }
        }
    }
    $UI.txtWelcome.Visibility = $(if (@($Settings.Roots).Count -eq 0) { 'Visible' } else { 'Collapsed' })
}

function Save-SettingsUi {
    $oldRoots = (@($Settings.Roots) -join '|')
    $Settings.Roots = @($UI.lbRoots.Items | ForEach-Object { [string]$_ })
    $Settings.UseNfo = [bool]$UI.chkUseNfo.IsChecked
    $Settings.Extensions = $UI.txtExts.Text.Trim()
    $oldIgnore = [string]$Settings.IgnoreFolders
    $Settings.IgnoreFolders = (@($UI.txtIgnore.Text -split '[,;]' | ForEach-Object { $_.Trim() } | Where-Object { $_ }) -join ', ')
    $UI.txtIgnore.Text = $Settings.IgnoreFolders
    if ($oldIgnore -ne $Settings.IgnoreFolders) { $n = Remove-IgnoredFromLibrary; if ($n) { Status "Removed $n film(s) inside ignored folders." } }
    $Settings.PlayerPath = $UI.txtPlayer.Text.Trim().Trim('"')
    $Settings.WatchedOnPlay = [bool]$UI.chkWatchedOnPlay.IsChecked
    $lookWas = [string]$Settings.Look
    $Settings.Look = $(if ($UI.rbLookDark.IsChecked) { 'Dark' } elseif ($UI.rbLookSystem.IsChecked) { 'System' } else { 'Light' })
    $Settings.TmdbKey = $UI.pwTmdb.Password.Trim()
    $Settings.Language = $(if ($UI.txtLang.Text.Trim()) { $UI.txtLang.Text.Trim() } else { Get-DefaultLanguage })
    $Settings.Region = $(if ($UI.txtRegion.Text.Trim()) { $UI.txtRegion.Text.Trim().ToUpperInvariant() } else { Get-DefaultRegion })
    $Settings.AutoFetch = [bool]$UI.chkAutoFetch.IsChecked
    $Settings.RadarrUrl = Normalize-ServiceUrl $UI.txtRadarrUrl.Text; $UI.txtRadarrUrl.Text = $Settings.RadarrUrl
    $Settings.RadarrKey = $UI.pwRadarr.Password.Trim()
    $Settings.SeerrUrl = Normalize-ServiceUrl $UI.txtSeerrUrl.Text; $UI.txtSeerrUrl.Text = $Settings.SeerrUrl
    $Settings.SeerrKey = $UI.pwSeerr.Password.Trim()
    if ($UI.cbRadarrProfile.SelectedItem) { $Settings.RadarrProfileId = [int]$UI.cbRadarrProfile.SelectedItem.Id; $Settings.RadarrProfileName = [string]$UI.cbRadarrProfile.SelectedItem.Name }
    Save-Settings
    $UI.txtWelcome.Visibility = $(if (@($Settings.Roots).Count -eq 0) { 'Visible' } else { 'Collapsed' })
    Status $(if ($lookWas -ne $Settings.Look) { 'Settings saved. The new look is used the next time Picture House starts.' } else { 'Settings saved.' })
    return ($oldRoots -ne (@($Settings.Roots) -join '|'))
}

function Find-ZoomPlayer {
    $c = @("$env:ProgramFiles\Zoom Player\zplayer.exe", "${env:ProgramFiles(x86)}\Zoom Player\zplayer.exe",
           "$env:ProgramFiles\Inmatrix\Zoom Player\zplayer.exe", "${env:ProgramFiles(x86)}\Inmatrix\Zoom Player\zplayer.exe",
           "$env:ProgramFiles\Zoom Player MAX\zplayer.exe", "${env:ProgramFiles(x86)}\Zoom Player MAX\zplayer.exe")
    foreach ($p in $c) { if ($p -and (Test-Path -LiteralPath $p)) { return $p } }
    try {
        $reg = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\App Paths\zplayer.exe', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\App Paths\zplayer.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($reg -and $reg.'(default)' -and (Test-Path -LiteralPath $reg.'(default)')) { return $reg.'(default)' }
    } catch { Write-Verbose ('Carried on after a small problem' + ': ' + $_.Exception.Message) }   # probing: Zoom Player may not be installed
    return $null
}

$AboutText = @"
Picture House $AppVersion — a film library for the shelves on your NAS.

New in 1.14 (28 December 2026)
•  Behind the scenes only: each place that quietly steps past a small problem now says what it was. Nothing works differently.

New in 1.13 (27 December 2026)
•  Help has a new look, like Download Queue Board's: buttons along the top for each topic, a big title for the page, headings in red, and bullets and numbers. The wording is the same, just grouped into pages.

New in 1.12 (26 December 2026)
•  Easier-to-see scrollbars in the light look: the scrollbar handle is darker, so it stands out from the page.

New in 1.11 (26 December 2026)
•  Small problems that used to pass silently, such as a picture that won't load or Radarr not answering a question, are now written to the log (Utilities → Open the log).

New in 1.10 (25 December 2026)
•  A Clear button beside the search box, the People search box and the Fix match search box (Esc does the same in the first two).

New in 1.09 (25 December 2026)
•  Help now names every button and filter, such as the decade and era buttons, Clear filters and the Settings tick boxes.

New in 1.08 (25 December 2026)
•  About has a Picture House on GitHub button, for the app's page, releases and changelog.

New in 1.07 (13 December 2026)
•  Choosing a folder opens Windows' own Explorer-style folder window instead of the old Browse For Folder tree.

New in 1.06 (1 December 2026)
•  Help has a Look section, and Getting started covers the film info language and Folders to ignore.

New in 1.05 (23 November 2026)
•  Folders to ignore starts empty on a new install (it used to list Intros and Seerr). Saved settings keep their list.

New in 1.04 (21 November 2026)
•  Film info in your own language to begin with: a new install takes the TMDb language and region from Windows. Both can still be changed in Settings.

New in 1.03 (19 November 2026)
•  A dark look for evenings: Settings → Look chooses Light (the cream look), Dark, or the same as Windows. The teal header, red buttons and shelf colours stay; the paper, cards and text go dark, with a dark title bar. A new look is used the next time Picture House starts.

New in 1.02 (18 November 2026)
•  Messages and questions now come up in Picture House's own look (cream window, teal header, red and cream buttons) instead of Windows' plain grey box. They sit over whichever Picture House window is open, and you can select and copy their text.
•  Clear all data asks about a backup with plain buttons: "Back up, then clear", "Clear without a backup" or "Don't clear anything". The web catalogue asks "Put posters in the file" or "Load posters from TMDb", and can be cancelled.

New in 1.01 (16 November 2026)
•  No exe any more. Antivirus programs kept flagging the exe as a threat by mistake, so Picture House now comes as its script with a "Picture House.cmd" that makes a shortcut (in its folder and the Start menu) and starts it without a console window.
•  The taskbar button shows Picture House's own icon, sharp at every size, and pinning it pins Picture House.
•  Restart after a restore or import uses that shortcut.
•  Your data stays where it is, in %APPDATA%\Picture House.

New in 1.00 (7 November 2026)
•  Version numbers start again at 1.00 for the first release on GitHub.
•  Your data has moved to %APPDATA%\Picture House. The old Data folder beside the app is copied across automatically the first time and renamed "Data (moved to AppData)" — nothing is deleted.
•  Move to shelf with a loose file now only takes that film's own extras (subtitles, .nfo, artwork). Before, a film named without a year (e.g. Airplane) could take another film that starts with the same name (Airplane.II.1982.mkv) with it. If a move fails half-way, the files already moved are put back.
•  The About window shows the copyright and MIT licence.
•  Restart after a restore or import finds Start-PictureHouse.cmd in the new folder layout.
•  Messages and help now say where the data folder is, instead of "Data\…".

Earlier versions (1.0.0 to 1.3.1) are listed in docs\HISTORY-before-1.00.md in the repository.

What's in Picture House
•  Shelves come straight from your NAS folders, including sub-shelves, DVD/Blu-ray folder rips, ISOs and CD1/CD2 films.
•  Poster wall that stays quick with thousands of films; group by shelf, decade, letter or genre; or switch to a sortable list.
•  Film info from .nfo files already on the NAS, or from TMDb — posters, backdrops, cast, crew, certificates, trailers.
•  Watched, favourites, watchlist, star ratings, notes and play history (kept on this PC, not the NAS).
•  Collections: see which films in a series you own, which are missing, and send them to Radarr or Seerr. Also every Oscar Best Picture and BAFTA Best Film winner.
•  Tonight's Pick: roll a 3D dice for a film, narrowed by shelf, length, era and where from, with three runners-up.
•  People: browse by actor or director, with how complete your collection of each person's films is.
•  Coming soon, Award winners, Health checks, Upgrades & duplicates (you choose the copy) and Stats with Year in review.
•  Utilities: web catalogue, printable list, CSV and health report exports; back up and restore; move your data to another PC.

Data folder: $DataDir
"@

