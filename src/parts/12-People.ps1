# Picture House, part 12 of 20: People and person details.
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.

# =====================================================================================
#  People
# =====================================================================================
$Script:PeopleIndex = $null
function Build-PeopleIndex {
    $actors = @{}; $dirs = @{}
    foreach ($v in (Get-VisibleViews)) {
        foreach ($c in $v.Cast) {
            $n = [string]$c['Name']; if (-not $n) { continue }
            if (-not $actors.ContainsKey($n)) { $actors[$n] = @{ Name = $n; Photo = $c['Photo']; Id = 0; Films = (New-Object Collections.ArrayList) } }
            if (-not $actors[$n].Photo -and $c['Photo']) { $actors[$n].Photo = $c['Photo'] }
            if (-not $actors[$n].Id -and [int]$c['Id'] -gt 0) { $actors[$n].Id = [int]$c['Id'] }
            [void]$actors[$n].Films.Add($v.Key)
        }
        foreach ($d in $v.Directors) {
            $n = [string]$d['Name']; if (-not $n) { continue }
            if (-not $dirs.ContainsKey($n)) { $dirs[$n] = @{ Name = $n; Photo = $d['Photo']; Id = 0; Films = (New-Object Collections.ArrayList) } }
            if (-not $dirs[$n].Photo -and $d['Photo']) { $dirs[$n].Photo = $d['Photo'] }
            if (-not $dirs[$n].Id -and [int]$d['Id'] -gt 0) { $dirs[$n].Id = [int]$d['Id'] }
            [void]$dirs[$n].Films.Add($v.Key)
        }
    }
    $Script:PeopleIndex = @{ Actors = $actors; Directors = $dirs }
    $Script:Dirty.People = $false
}

function Refresh-People {
    if ($Script:Dirty.People -or -not $Script:PeopleIndex) { Build-PeopleIndex }
    $src = $(if ($UI.rbDirectors.IsChecked) { $Script:PeopleIndex.Directors } else { $Script:PeopleIndex.Actors })
    $q = $UI.txtPeopleSearch.Text.Trim().ToLowerInvariant()
    $min = 1   # everyone is listed — actors and directors alike
    $actorsTab = -not $UI.rbDirectors.IsChecked
    $kind = $(if ($actorsTab) { 'Actors' } else { 'Directors' })
    Load-PersonDepts
    $Script:PeopleHidden = 0
    $rows = foreach ($p in $src.Values) {
        if ($p.Films.Count -lt $min) { continue }
        if ($actorsTab -and -not (Test-ActorOrDirector $p)) { $Script:PeopleHidden++; continue }   # producers, writers, crew who turn up in a cast list
        if ($q -and $p.Name.ToLowerInvariant().IndexOf($q) -lt 0) { continue }
        $ph = $p.Photo; if (-not $ph) { $ph = $null }
        $c = Get-PersonCompletion $p $kind
        $done = ''; $pct = -1; $tot = 0
        if ($c) { $done = "$($c.Have) of $($c.Total)  ·  $($c.Pct)%"; $pct = $c.Pct; $tot = $c.Total }
        [pscustomobject]@{ IsPerson = $true; Name = $p.Name; Count = $p.Films.Count; Photo = $ph; Initials = (Get-Initials $p.Name)
                           DoneText = $done; DoneVis = $(if ($done) { 'Visible' } else { 'Collapsed' }); Pct = $pct; Total = $tot }
    }
    if ($UI.rbPplDone.IsChecked) {
        # most complete first — only people with 3+ films count, so a single film doesn't read as "100%"
        $UI.lbPeople.ItemsSource = @($rows | Sort-Object @{ e = { if ($_.Total -ge 3) { $_.Pct } else { -1 } }; d = $true }, @{ e = { $_.Total }; d = $true }, Name)
    } else {
        $UI.lbPeople.ItemsSource = @($rows | Sort-Object @{ e = { $_.Count }; d = $true }, Name)
    }
}

function Show-Person([string]$name, [string]$kind = '') {
    if ($Script:Dirty.People -or -not $Script:PeopleIndex) { Build-PeopleIndex }
    if (-not $kind) { if ($Script:PeopleIndex.Actors.ContainsKey($name)) { $kind = 'Actors' } else { $kind = 'Directors' } }
    if ($kind -eq 'Directors' -and -not $Script:PeopleIndex.Directors.ContainsKey($name) -and $Script:PeopleIndex.Actors.ContainsKey($name)) { $kind = 'Actors' }
    $p = $Script:PeopleIndex[$kind][$name]
    if (-not $UI.navPeople.IsChecked) { Select-Tab 'People' }
    $Script:Loading = $true
    try {
        if ($kind -eq 'Directors') { $UI.rbDirectors.IsChecked = $true } else { $UI.rbActors.IsChecked = $true }
    } finally { $Script:Loading = $false }
    Refresh-People
    $hit = @($UI.lbPeople.Items | Where-Object { $_.Name -eq $name })
    if ($hit.Count) { $Script:Loading = $true; $UI.lbPeople.SelectedItem = $hit[0]; $UI.lbPeople.ScrollIntoView($hit[0]); $Script:Loading = $false }
    $Script:CurPerson = @{ Name = $name; Kind = $kind }
    Reset-PersonDetails
    if (-not $p) { $UI.txtPersonName.Text = $name; $UI.txtPersonInfo.Text = 'Not on any visible shelf'; $UI.icPeopleFilms.ItemsSource = $null; Request-PersonDetails $name 0 $kind; return }
    $films = @($p.Films | ForEach-Object { $Script:ViewByKey[$_] } | Where-Object { $_ } | Sort-Object Year)
    $UI.txtPersonName.Text = $name
    $role = $(if ($kind -eq 'Directors') { 'directed' } else { 'appears in' })
    $seen = @($films | Where-Object { $_.Watched }).Count
    $UI.txtPersonInfo.Text = "$role $($films.Count) of your films  ·  you've watched $seen"
    $UI.ibPerson.ImageSource = $(if ($p.Photo) { Load-Bitmap ([string]$p.Photo) 280 } else { $null })
    $UI.icPeopleFilms.ItemsSource = $films
    Update-PersonCompletion
    Request-PersonDetails $name ([int]$p.Id) $kind
}

# =====================================================================================
#  Person details from TMDb (photo, biography, other films) — cached in people.json in the data folder
# =====================================================================================
$Files.People = Join-Path $DataDir 'people.json'
$Script:PeopleCache = @{}
$j = PH-LoadJson $Files.People
if ($j) { foreach ($k in @($j.Keys)) { $Script:PeopleCache[$k] = $j[$k] } }
Remove-Variable j -ErrorAction SilentlyContinue

$PersonWork = {
    param($sync, $p)
    $sync.Status = "Getting details for $($p.Name) from TMDb…"
    $sync.Result = PH-PersonDetails $p
}

# Background: fetch details for everyone in your films, most-seen first, so People opens instantly
$PeopleAutoWork = {
    param($sync, $p)
    $list = @($p.List); $n = $list.Count; $i = 0
    foreach ($x in $list) {
        if ($sync.Cancel) { break }
        $i++
        $sync.Status = "Getting cast & crew details from TMDb  ·  $i of $n"
        $sync.Pct = [int](100 * $i / [math]::Max(1, $n))
        try {
            $r = PH-PersonDetails @{ Key = $p.Key; Lang = $p.Lang; Name = $x.Name; Id = [int]$x.Id; Dept = $x.Dept }
            if ($r) { $sync.Queue.Enqueue($r) }
        } catch { if ($_.Exception.Message -match '401') { $sync.Error = 'TMDb rejected the API key.'; break } }
        Start-Sleep -Milliseconds 80   # be gentle with TMDb
    }
}

$PeopleDir = Join-Path $CacheDir 'people'
if (-not (Test-Path -LiteralPath $PeopleDir)) { [void](New-Item -ItemType Directory -Path $PeopleDir -Force) }

function Get-PersonSlug([string]$name, [int]$id) {
    if ($id -gt 0) { return [string]$id }
    $s = [regex]::Replace($name.ToLowerInvariant().Trim(), '[\\/:*?"<>|\s.]+', '_').Trim('_')
    if (-not $s) { $s = [string]([Math]::Abs($name.GetHashCode())) }
    return 'n_' + $s
}

function Get-PersonCache([string]$name, [int]$id) {
    $ck = $(if ($id) { "id:$id" } else { "name:$($name.ToLowerInvariant())" })
    $c = $Script:PeopleCache[$ck]
    if (-not $c) {
        $c = PH-LoadJson (Join-Path $PeopleDir ((Get-PersonSlug $name $id) + '.json'))
        if ($c -and $c['Alias']) { $c = PH-LoadJson (Join-Path $PeopleDir ([string]$c['Alias'] + '.json')) }
        if ($c) { $Script:PeopleCache[$ck] = $c }
    }
    return $c
}

function Save-PersonCache($r) {
    if (-not $r) { return }
    try {
        $utf8 = New-Object Text.UTF8Encoding $false
        $nameFile = Join-Path $PeopleDir ((Get-PersonSlug ([string]$r.Name) 0) + '.json')
        if ($r.NotFound) {
            [IO.File]::WriteAllText($nameFile, (PH-ConvertToJson $r), $utf8)
            $Script:PeopleCache["name:$(([string]$r.Name).ToLowerInvariant())"] = $r
            return
        }
        [IO.File]::WriteAllText((Join-Path $PeopleDir ("$([int]$r.Id).json")), (PH-ConvertToJson $r), $utf8)
        Load-PersonDepts
        $pid2 = [string]([int]$r.Id)
        if ($r.Dept) { $Script:PersonDept[$pid2] = [string]$r.Dept }
        if ($null -ne $r.DirIds -or $null -ne $r.ActIds) { $Script:PersonWorks[$pid2] = @{ D = @($r.DirIds); A = @($r.ActIds) } }
        $Script:DeptsDirty = $true
        if (-not [int]$r.Asked) { [IO.File]::WriteAllText($nameFile, (PH-ConvertToJson @{ Alias = [int]$r.Id; Fetched = $r.Fetched }), $utf8) }
        $Script:PeopleCache["id:$($r.Id)"] = $r
        $Script:PeopleCache["name:$(([string]$r.Name).ToLowerInvariant())"] = $r
    } catch { Write-Log "Could not save person $($r.Name): $($_.Exception.Message)" }
}

# What TMDb says each person is mainly known for (Acting, Directing, Production, Writing…), read from the cached files
$Script:PersonDept = $null     # TMDb id -> what they're mainly known for (Acting, Directing, Production…)
$Script:PersonWorks = $null    # TMDb id -> @{ D = films they directed; A = films they acted in } (for "you have X of Y")
$Script:DeptsDirty = $false
$Files.Depts = Join-Path $DataDir 'people-index.json'
$DeptWork = {
    param($sync, $p)
    $sync.Status = 'Sorting actors from producers…'
    $d = @{}; $w = @{}
    $today = (Get-Date).ToString('yyyy-MM-dd')
    $files = [IO.Directory]::GetFiles($p.Dir, '*.json'); $n = $files.Count; $i = 0
    foreach ($f in $files) {
        if ($sync.Cancel) { break }
        $i++; if ($i % 50 -eq 0) { $sync.Pct = [int](100 * $i / [math]::Max(1, $n)) }
        $id = [IO.Path]::GetFileNameWithoutExtension($f)
        if ($id -notmatch '^\d+$') { continue }
        try {
            $j = [IO.File]::ReadAllText($f) | ConvertFrom-Json
            if ($j.Dept) { $d[$id] = [string]$j.Dept }
            if ($null -ne $j.DirIds -or $null -ne $j.ActIds) { $w[$id] = @{ D = @($j.DirIds | ForEach-Object { [int]$_ }); A = @($j.ActIds | ForEach-Object { [int]$_ }) } }
            else {
                # older files: work it out from the saved credits
                $cr = @($j.Credits | Where-Object { $_.Release -and [string]$_.Release -le $today })
                $w[$id] = @{ D = @($cr | Where-Object { ([string]$_.Role).StartsWith('Director') -and [int]$_.Votes -ge 5 } | ForEach-Object { [int]$_.Id })
                             A = @($cr | Where-Object { [string]$_.Role -ne 'Director' -and [int]$_.Votes -ge 20 -and -not ([string]$_.Role -match '(him|her)self') } | ForEach-Object { [int]$_.Id }) }
            }
        } catch { Write-Verbose ('Carried on after a small problem' + ': ' + $_.Exception.Message) }   # worker, no log: a damaged person file is skipped and fetched again later
    }
    $sync.Result = @{ Depts = $d; Works = $w }
}
function Load-PersonDepts {
    # one small index file, loaded instantly; if it's missing it's rebuilt in the background (never freezes the window)
    if ($null -ne $Script:PersonDept) { return }
    $j = PH-LoadJson $Files.Depts
    if ($j -and $j['Depts']) {
        $Script:PersonDept = $j['Depts']; $Script:PersonWorks = $j['Works']; if (-not $Script:PersonWorks) { $Script:PersonWorks = @{} }
        return
    }
    $Script:PersonDept = @{}; $Script:PersonWorks = @{}
    foreach ($k in @($Script:PeopleCache.Keys)) {
        $c = $Script:PeopleCache[$k]
        if ($k -like 'id:*' -and $c -and $c['Dept']) { $Script:PersonDept[$k.Substring(3)] = [string]$c['Dept'] }
    }
    if (-not (Test-Busy 'Depts')) { [void](Start-BgJob 'Depts' $DeptWork @{ Dir = $PeopleDir } $null ${function:On-DeptsDone}) }
}
function On-DeptsDone($sync) {
    $r = $sync.Result; if (-not $r) { return }
    foreach ($k in @($r.Depts.Keys)) { if (-not $Script:PersonDept.ContainsKey($k)) { $Script:PersonDept[$k] = $r.Depts[$k] } }
    foreach ($k in @($r.Works.Keys)) { if (-not $Script:PersonWorks.ContainsKey($k)) { $Script:PersonWorks[$k] = $r.Works[$k] } }
    Save-PersonDepts -Force
    if ($UI.navPeople.IsChecked) { Refresh-People; if ($Script:CurPerson) { Update-PersonCompletion } }
}
function Save-PersonDepts([switch]$Force) {
    if ($null -eq $Script:PersonDept -or -not ($Force -or $Script:DeptsDirty)) { return }
    PH-SaveJson @{ Depts = $Script:PersonDept; Works = $Script:PersonWorks } $Files.Depts
    $Script:DeptsDirty = $false
}

# "You have 6 of the 14 films they directed"
function Get-PersonCompletion($p, [string]$kind) {
    if (-not $p -or [int]$p.Id -le 0 -or -not $Script:PersonWorks) { return $null }
    $w = $Script:PersonWorks[[string]([int]$p.Id)]; if (-not $w) { return $null }
    $elig = @($(if ($kind -eq 'Directors') { $w['D'] } else { $w['A'] }))
    $set = New-Object 'Collections.Generic.HashSet[int]'
    foreach ($x in $elig) { [void]$set.Add([int]$x) }
    $have = 0
    foreach ($k in $p.Films) { $v = $Script:ViewByKey[$k]; if ($v -and $v.TmdbId -gt 0) { $have++; [void]$set.Add([int]$v.TmdbId) } }
    $total = $set.Count
    if ($total -le 0) { return $null }
    return @{ Have = $have; Total = $total; Pct = [int][math]::Round(100.0 * $have / $total) }
}
function Update-PersonCompletion {
    $UI.bdPersonDone.Visibility = 'Collapsed'
    if (-not $Script:CurPerson -or -not $Script:PeopleIndex) { return }
    Load-PersonDepts
    $kind = $Script:CurPerson.Kind
    $p = $Script:PeopleIndex[$kind][$Script:CurPerson.Name]
    $c = Get-PersonCompletion $p $kind
    if (-not $c) { return }
    $what = $(if ($kind -eq 'Directors') { "of the $($c.Total) films they directed" } else { "of their $($c.Total) better-known films" })
    $UI.txtPersonDone.Text = "You have $($c.Have) $what  ·  $($c.Pct)%"
    $UI.cdPersonDoneA.Width = New-Object Windows.GridLength ([double][math]::Max(0.001, $c.Pct)), ([Windows.GridUnitType]::Star)
    $UI.cdPersonDoneB.Width = New-Object Windows.GridLength ([double][math]::Max(0.001, 100 - $c.Pct)), ([Windows.GridUnitType]::Star)
    $UI.bdPersonDone.Visibility = 'Visible'
}
function Test-ActorOrDirector($p) {
    if ([int]$p.Id -le 0) { return $true }   # no TMDb id (from an .nfo) — nothing to check against
    $dept = $Script:PersonDept[[string]([int]$p.Id)]
    return (-not $dept -or $dept -eq 'Acting' -or $dept -eq 'Directing')
}

function Start-PeopleAuto {
    if (-not $Settings.TmdbKey -or $Script:Lib.Count -eq 0) { return }
    if ((Test-Busy 'People') -or (Test-Busy 'Scan') -or (Test-Busy 'Fetch')) { return }
    if ($Script:Dirty.People -or -not $Script:PeopleIndex) { Build-PeopleIndex }
    $fresh = (Get-Date).AddDays(-90)
    $have = New-Object 'Collections.Generic.HashSet[string]'
    foreach ($f in @(Get-ChildItem -LiteralPath $PeopleDir -Filter '*.json' -File -ErrorAction SilentlyContinue)) { if ($f.LastWriteTime -gt $fresh) { [void]$have.Add($f.BaseName) } }
    foreach ($k in @($Script:PeopleCache.Keys)) {
        $c = $Script:PeopleCache[$k]; if (-not $c -or (PH-Date $c['Fetched']) -lt $fresh) { continue }
        if ($k -like 'id:*') { [void]$have.Add($k.Substring(3)) } elseif ($k -like 'name:*') { [void]$have.Add((Get-PersonSlug $k.Substring(5) 0)) }
    }
    $todo = New-Object Collections.ArrayList
    foreach ($kind in 'Directors', 'Actors') {
        foreach ($p in $Script:PeopleIndex[$kind].Values) {
            $slug = Get-PersonSlug ([string]$p.Name) ([int]$p.Id)
            if ($have.Contains($slug)) { continue }
            if ([int]$p.Id -le 0 -and $have.Contains((Get-PersonSlug ([string]$p.Name) 0))) { continue }
            [void]$have.Add($slug)
            [void]$todo.Add(@{ Name = [string]$p.Name; Id = [int]$p.Id; Count = $p.Films.Count; Dept = $(if ($kind -eq 'Directors') { 'Directing' } else { 'Acting' }) })
        }
    }
    if ($todo.Count -eq 0) { return }
    $list = @($todo | Sort-Object @{ e = { $_.Count }; d = $true }, @{ e = { $_.Name } })
    $Script:PeopleAutoDone = 0
    Write-Log "People: fetching TMDb details for $($list.Count) people in the background."
    [void](Start-BgJob 'People' $PeopleAutoWork @{ Key = $Settings.TmdbKey; Lang = $Settings.Language; List = $list } ${function:On-PeopleAutoItem} ${function:On-PeopleAutoDone})
}

function On-PeopleAutoItem($r) {
    Save-PersonCache $r
    if (-not $r.NotFound) { $Script:PeopleAutoDone++ }
    if ($Script:CurPerson -and $Script:CurPerson.Name -eq $r.Name -and $UI.navPeople.IsChecked) {
        $UI.txtPersonLoading.Visibility = 'Collapsed'
        if ($r.NotFound) { $UI.txtPersonFacts.Text = "TMDb doesn't have a profile for $($r.Name)." } else { Show-PersonDetails $r }
    }
}

function On-PeopleAutoDone($sync) {
    if ($sync.Error) { Write-Log "People: $($sync.Error)" }
    if ($Script:PeopleAutoDone -gt 0) { Status "Cast & crew details ready for $($Script:PeopleAutoDone) people." }
    Save-PersonDepts
    if ($UI.navPeople.IsChecked -and $UI.rbActors.IsChecked) { Refresh-People }   # newly known producers etc. drop off the Actors list
}

function Reset-PersonDetails {
    $UI.txtPersonFacts.Text = ''; $UI.txtPersonBio.Text = ''; $UI.txtPersonBio.MaxHeight = 120
    $UI.btnBioMore.Visibility = 'Collapsed'; $UI.btnPersonTmdb.Visibility = 'Collapsed'; $UI.btnPersonImdb.Visibility = 'Collapsed'
    $UI.capPersonMore.Visibility = 'Collapsed'; $UI.icPersonMore.ItemsSource = $null; $UI.txtPersonLoading.Visibility = 'Collapsed'
    $UI.bdPersonDone.Visibility = 'Collapsed'
}

function Request-PersonDetails([string]$name, [int]$id, [string]$kind) {
    $ck = $(if ($id) { "id:$id" } else { "name:$($name.ToLowerInvariant())" })
    $c = Get-PersonCache $name $id
    if ($c -and (PH-Date $c['Fetched']) -gt (Get-Date).AddDays(-90)) {
        if ($c['NotFound']) { $UI.txtPersonFacts.Text = "TMDb doesn't have a profile for $name." } else { Show-PersonDetails $c }
        return
    }
    if ($c -and $c['NotFound']) { $c = $null }
    if (-not $Settings.TmdbKey) { return }
    $UI.txtPersonLoading.Visibility = 'Visible'
    $Script:PersonCacheKey = $ck
    [void](Start-BgJob 'Person' $PersonWork @{ Key = $Settings.TmdbKey; Lang = $Settings.Language; Name = $name; Id = $id; Dept = $(if ($kind -eq 'Directors') { 'Directing' } else { 'Acting' }) } $null ${function:On-PersonDone})
    if ($c) { Show-PersonDetails $c }
}

function On-PersonDone($sync) {
    $r = $sync.Result
    if (-not $r) { $UI.txtPersonLoading.Visibility = 'Collapsed'; if ($sync.Error) { Write-Log "Person: $($sync.Error)" }; return }
    Save-PersonCache $r
    if ($Script:CurPerson -and $Script:CurPerson.Name -eq $r.Name) {
        $UI.txtPersonLoading.Visibility = 'Collapsed'
        if ($r.NotFound) { $UI.txtPersonFacts.Text = "TMDb doesn't have a profile for $($r.Name)." } else { Show-PersonDetails $r }
    }
}

function Show-PersonDetails($d) {
    if (-not $d) { return }
    $facts = @()
    $dept = [string]$d['Dept']
    if ($dept) { $facts += $(switch ($dept) { 'Acting' { 'Actor' } 'Directing' { 'Director' } 'Writing' { 'Writer' } 'Production' { 'Producer' } default { $dept } }) }
    $born = PH-Date $d['Birthday']; $died = PH-Date $d['Deathday']
    if ($born -gt [datetime]::MinValue) {
        $end = $(if ($died -gt [datetime]::MinValue) { $died } else { Get-Date })
        $age = $end.Year - $born.Year; if ($end.DayOfYear -lt $born.DayOfYear) { $age-- }
        $b = 'Born ' + $born.ToString('d MMMM yyyy'); if ($d['Place']) { $b += ' in ' + $d['Place'] }
        if ($died -le [datetime]::MinValue) { $b += " (age $age)" }
        $facts += $b
        if ($died -gt [datetime]::MinValue) { $facts += ('Died ' + $died.ToString('d MMMM yyyy') + " (aged $age)") }
    } elseif ($d['Place']) { $facts += ('From ' + $d['Place']) }
    $UI.txtPersonFacts.Text = ($facts -join '   ·   ')
    if ($d['Photo'] -and -not $UI.ibPerson.ImageSource) { $UI.ibPerson.ImageSource = Load-Bitmap ([string]$d['Photo']) 280 }
    elseif ($d['Photo']) { $UI.ibPerson.ImageSource = Load-Bitmap ([string]$d['Photo']) 280 }
    $bio = [string]$d['Bio']
    # drop Wikipedia-style pronunciation guides, e.g. "(/ˈtʃuːətəl …/ CHOO-ə-tel …; born 10 July 1977)"
    $bio = [regex]::Replace($bio, '\s*\((?=[^)]*/[^/)]{2,}/)[^)]*\)', '', 'None', [TimeSpan]::FromSeconds(1))
    $bio = [regex]::Replace($bio, '\s+([,.;])', '$1')
    $UI.txtPersonBio.Text = $(if ($bio) { $bio } else { 'No biography on TMDb yet.' })
    $UI.txtPersonBio.MaxHeight = 120
    $UI.btnBioMore.Content = 'Read more'
    $UI.btnBioMore.Visibility = $(if ($bio.Length -gt 420) { 'Visible' } else { 'Collapsed' })
    $Script:PersonLinks = @{ Tmdb = [int]$d['Id']; Imdb = [string]$d['Imdb'] }
    $UI.btnPersonTmdb.Visibility = $(if ([int]$d['Id'] -gt 0) { 'Visible' } else { 'Collapsed' })
    $UI.btnPersonImdb.Visibility = $(if ($d['Imdb']) { 'Visible' } else { 'Collapsed' })
    # other films you don't have
    $owned = New-Object 'Collections.Generic.HashSet[int]'
    foreach ($v in $Script:AllViews) { if ($v.TmdbId -gt 0) { [void]$owned.Add([int]$v.TmdbId) } }
    $today = Get-Date
    $more = @(@($d['Credits']) | Where-Object { $_ -and -not $owned.Contains([int]$_['Id']) -and ([int]$_['Votes'] -ge 5 -or (PH-Date $_['Release']) -gt $today) } |
              Sort-Object { [double]$_['Popularity'] } -Descending | Select-Object -First 36 | Sort-Object { if ([int]$_['Year']) { -[int]$_['Year'] } else { -9999 } })
    $items = foreach ($c in $more) {
        $rel = PH-Date $c['Release']; $coming = ($rel -eq [datetime]::MinValue -or $rel -gt $today)
        $sub = $(if ([int]$c['Year']) { [string]$c['Year'] } else { 'Date unknown' }); if ($c['Role']) { $sub += '  ·  ' + $c['Role'] }
        [pscustomobject]@{ IsFilm = $false; Key = ''; Title = [string]$c['Title']; Sub = $sub; Poster = $c['Poster']; Opac = 1.0
            Status = $(if ($coming) { 'COMING' } else { '' }); StatusBrush = $(if ($coming) { '#7B7266' } else { 'Transparent' })
            MissingVis = 'Visible'; RadarrTag = "radarr|$([int]$c['Id'])|$([string]$c['Title'])|$([int]$c['Year'])"; SeerrTag = "seerr|$([int]$c['Id'])|$([string]$c['Title'])"; TmdbTag = "tmdb|$([int]$c['Id'])" }
    }
    $UI.icPersonMore.ItemsSource = @($items)
    $UI.capPersonMore.Text = 'MORE FILMS  ·  ' + @($items).Count + ' you don''t have'
    $UI.capPersonMore.Visibility = $(if (@($items).Count) { 'Visible' } else { 'Collapsed' })
    Update-PersonCompletion
}

