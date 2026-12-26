# Picture House, part 5 of 20: small helpers and the film "view" objects.
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.

# =====================================================================================
#  Small helpers
# =====================================================================================
$Palette = @('#C8432B', '#2A7F7A', '#D9902F', '#5B6FB0', '#8E4C8F', '#3E8E4F', '#B5576B', '#3F86B0', '#9C7A3C', '#6B5B95', '#D06A3A', '#2F6F8F', '#7A8B2E', '#A0522D')
# Fixed colours for Jason's genre shelves (any other folder name gets the next unused palette colour)
$ShelfColours = @{
    'action'      = '#C8432B'   # red
    'animated'    = '#E08A2E'   # orange
    'comedy'      = '#D4A72C'   # mustard
    'comic book'  = '#7B4FA6'   # purple
    'documentary' = '#2A7F7A'   # teal
    'drama'       = '#3F6FB0'   # blue
    'fantasy'     = '#3E8E4F'   # green
    'horror'      = '#7A1F2B'   # blood red
    'mum'         = '#C9608A'   # rose
    'mystery'     = '#4A5568'   # slate
    'sci-fi'      = '#1F9BB5'   # cyan
}
$Script:ShelfColourCache = @{}
function Get-ShelfColor([string]$name) {
    if (-not $name) { return '#7B7266' }
    $top = (($name -split ' › ')[0]).Trim().ToLowerInvariant()
    if ($ShelfColours.ContainsKey($top)) { return $ShelfColours[$top] }
    if ($Script:ShelfColourCache.ContainsKey($top)) { return $Script:ShelfColourCache[$top] }
    # unknown shelf: take a palette colour nobody else is using, so shelves never share a colour
    $used = @($ShelfColours.Values) + @($Script:ShelfColourCache.Values)
    $free = @($Palette | Where-Object { $used -notcontains $_ })
    if ($free.Count -eq 0) { $free = $Palette }
    $h = 0
    foreach ($c in $top.ToCharArray()) { $h = ($h * 31 + [int]$c) % 1000003 }
    $pick = $free[$h % $free.Count]
    $Script:ShelfColourCache[$top] = $pick
    return $pick
}
function Format-Runtime([int]$m) { if ($m -le 0) { return '' }; $h = [math]::Floor($m / 60); $mm = $m % 60; if ($h -gt 0) { return "{0}h {1:00}m" -f $h, $mm }; return "$($m)m" }
function Format-Size([double]$b) {
    if ($b -ge 1TB) { return ('{0:N2} TB' -f ($b / 1TB)) }
    if ($b -ge 1GB) { return ('{0:N1} GB' -f ($b / 1GB)) }
    if ($b -ge 1MB) { return ('{0:N0} MB' -f ($b / 1MB)) }
    return ''
}
function Get-Initials([string]$n) { if (-not $n) { return '' }; $p = @($n -split '\s+' | Where-Object { $_ }); if ($p.Count -ge 2) { return ($p[0][0].ToString() + $p[-1][0].ToString()).ToUpper() }; return $n.Substring(0, [math]::Min(2, $n.Length)).ToUpper() }
function Get-SortTitle([string]$t) { if (-not $t) { return '' }; return ([regex]::Replace($t, '^(?i)(the|a|an)\s+', '')).ToLowerInvariant() }
function Status([string]$t) { $UI.txtStatus.Text = $t }
# Ask a Yes/No question, or tell something with an OK button, in Picture House's own message box (Show-PHMessage)
function Ask([string]$msg, $owner = $null) { return ((Show-PHMessage $msg 'Question' @('Yes', 'No') $owner) -eq 'Yes') }
function Tell([string]$msg, [string]$icon = 'Information', $owner = $null) { [void](Show-PHMessage $msg $icon @('OK') $owner) }
function Open-Url([string]$u) { try { Start-Process $u } catch { Tell "Couldn't open $u" 'Warning' } }

function Load-Bitmap([string]$path, [int]$w = 0) {
    if (-not $path) { return $null }
    try {
        $isWeb = $path -match '^https?://'
        if (-not $isWeb -and -not (Test-Path -LiteralPath $path)) { return $null }
        $bi = New-Object Windows.Media.Imaging.BitmapImage
        $bi.BeginInit()
        if (-not $isWeb) { $bi.CacheOption = [Windows.Media.Imaging.BitmapCacheOption]::OnLoad }
        $bi.CreateOptions = [Windows.Media.Imaging.BitmapCreateOptions]::IgnoreColorProfile
        $bi.UriSource = New-Object Uri $path
        if ($w -gt 0) { $bi.DecodePixelWidth = $w }
        $bi.EndInit()
        return $bi
    } catch { Write-Log "Couldn't load the picture ${path}: $($_.Exception.Message)"; return $null }
}

function Get-FromSource($src, [string]$flag) {
    $el = $src
    $guard = 0
    while ($el -and $guard -lt 60) {
        $guard++
        if ($el -is [Windows.FrameworkElement] -or $el -is [Windows.FrameworkContentElement]) {
            $dc = $el.DataContext
            if ($null -ne $dc -and $dc.PSObject.Properties[$flag] -and $dc.$flag) { return $dc }
        }
        if ($el -is [Windows.Media.Visual]) { $el = [Windows.Media.VisualTreeHelper]::GetParent($el) }
        elseif ($el -is [Windows.FrameworkContentElement]) { $el = $el.Parent }
        else { $el = $null }
    }
    return $null
}

# =====================================================================================
#  Film "view" objects — what the UI binds to
# =====================================================================================
function New-FilmView($rec) {
    $k = [string]$rec['Key']
    $m = $Script:Meta[$k]
    $u = $Script:User[$k]
    $title = [string]$rec['Title']; $year = [int]$rec['Year']
    $runtime = 0; $genres = @(); $rating = 0.0; $overview = ''; $dirs = @(); $cast = @(); $tmdb = [int]$rec['TmdbHint']; $imdb = [string]$rec['ImdbHint']
    $collId = 0; $collName = ''; $cert = ''; $tagline = ''; $poster = $null; $res = [string]$rec['Res']
    if ($rec['LocalThumb'] -and (Test-Path -LiteralPath $rec['LocalThumb'])) { $poster = [string]$rec['LocalThumb'] }
    $hasInfo = $false; $orig = ''
    if ($m) {
        if ($m['Title']) { $title = [string]$m['Title'] }
        if ([int]$m['Year'] -gt 0) { $year = [int]$m['Year'] }
        $runtime = [int]$m['Runtime']; $rating = [double]$m['Rating']; $overview = [string]$m['Overview']; $tagline = [string]$m['Tagline']
        $genres = @($m['Genres'] | Where-Object { $_ })
        $dirs = @($m['Directors'] | Where-Object { $_ }); $cast = @($m['Cast'] | Where-Object { $_ })
        if ([int]$m['TmdbId'] -gt 0) { $tmdb = [int]$m['TmdbId'] }
        if ($m['ImdbId']) { $imdb = [string]$m['ImdbId'] }
        $collId = [int]$m['CollectionId']; $collName = [string]$m['CollectionName']; $cert = [string]$m['Cert']
        if (-not $poster -and $m['PosterThumb'] -and (Test-Path -LiteralPath $m['PosterThumb'])) { $poster = [string]$m['PosterThumb'] }
        if ($m['Source'] -eq 'tmdb' -and $m['PosterThumb'] -and (Test-Path -LiteralPath $m['PosterThumb'])) { $poster = [string]$m['PosterThumb'] }
        if (-not $res -and [int]$m['Width'] -gt 0) { $res = PH-ResFromWidth ([int]$m['Width']) }
        $hasInfo = ([bool]$overview) -or ($m['Source'] -eq 'tmdb')
        $orig = [string]$m['OriginalTitle']
    }
    $watched = $false; $fav = $false; $list = $false; $my = 0; $lastPlayed = [datetime]::MinValue; $listAdded = [datetime]::MinValue
    if ($u) { $watched = [bool]$u['Watched']; $fav = [bool]$u['Fav']; $list = [bool]$u['Watchlist']; $my = [int]$u['MyRating']; $lastPlayed = PH-Date $u['LastPlayed']; $listAdded = PH-Date $u['ListAdded'] }
    $added = PH-Date $rec['Added']
    $shelf = [string]$rec['Shelf']
    $sub = @()
    if ($year -gt 0) { $sub += [string]$year }
    if ($runtime -gt 0) { $sub += (Format-Runtime $runtime) }
    if ($rating -gt 0) { $sub += ('★ {0:0.0}' -f $rating) }
    $dirNames = @($dirs | ForEach-Object { [string]$_['Name'] })
    $castNames = @($cast | ForEach-Object { [string]$_['Name'] })
    $search = (($title, $rec['Title'], $year, $shelf, ($genres -join ' '), ($dirNames -join ' '), ($castNames -join ' '), $collName, $orig) -join ' | ').ToLowerInvariant()
    $decade = 0; if ($year -gt 0) { $decade = [int]([math]::Floor($year / 10) * 10) }
    $stars = ''; if ($my -gt 0) { $stars = ('★' * $my) }
    $tip = $title; if ($year) { $tip += " ($year)" }; $tip += "`n$shelf"; if ($genres.Count) { $tip += "  ·  " + ($genres -join ', ') }
    return [pscustomobject]@{
        IsFilm = $true; Key = $k; Title = $title; SortTitle = (Get-SortTitle $title); Year = $year; YearText = $(if ($year) { [string]$year } else { '' })
        Shelf = $shelf; ShelfBrush = (Get-ShelfColor $shelf); Poster = $poster; Sub = ($sub -join '  ·  ')
        Runtime = $runtime; RuntimeText = (Format-Runtime $runtime); Genres = $genres; GenreText = ($genres -join ', ')
        Rating = $rating; RatingText = $(if ($rating -gt 0) { '{0:0.0}' -f $rating } else { '' })
        Res = $res; ResVis = 'Collapsed'   # quality tag not shown on posters (still used by filters, Stats and Health)
        Size = [double]$rec['Size']; SizeText = (Format-Size ([double]$rec['Size']))
        Added = $added; AddedText = $(if ($added -gt [datetime]::MinValue) { $added.ToString('dd MMM yyyy') } else { '' })
        Watched = $watched; WatchedText = $(if ($watched) { '✓' } else { '' }); WatchedVis = $(if ($watched) { 'Visible' } else { 'Collapsed' })
        Fav = $fav; FavVis = $(if ($fav) { 'Visible' } else { 'Collapsed' })
        Watchlist = $list; ListVis = $(if ($list) { 'Visible' } else { 'Collapsed' }); ListAdded = $listAdded
        MyRating = $my; MyStars = $stars; LastPlayed = $lastPlayed
        Overview = $overview; Tagline = $tagline; Cert = $cert; Directors = $dirs; DirectorNames = $dirNames; Cast = $cast; CastNames = $castNames
        TmdbId = $tmdb; ImdbId = $imdb; CollectionId = $collId; CollectionName = $collName
        HasInfo = $hasInfo; File = [string]$rec['File']; Path = [string]$rec['Path']; IsFolder = [bool]$rec['IsFolder']
        Decade = $decade; SearchText = $search; Tip = $tip
    }
}

$Script:AllViews = New-Object Collections.Generic.List[object]
$Script:ViewByKey = @{}
$Script:Filtered = New-Object Collections.Generic.List[object]
$Script:Rows = $null
$Script:RowIndex = @{}
$Script:PerRow = 0
$Script:Loading = $false
$Script:CurShelf = @{ Kind = 'smart'; Id = 'all' }
$Script:CurKey = $null
$Script:CtxKey = $null
$Script:Dirty = @{ Collections = $true; People = $true; Stats = $true; Health = $true }

function Rebuild-Views {
    $Script:AllViews = New-Object Collections.Generic.List[object]
    $Script:ViewByKey = @{}
    foreach ($rec in $Script:Lib.Values) {
        try { $v = New-FilmView $rec; $Script:AllViews.Add($v); $Script:ViewByKey[$v.Key] = $v }
        catch { Write-Log "View failed for $($rec['Key']): $($_.Exception.Message)" }
    }
    foreach ($k in @($Script:Dirty.Keys)) { $Script:Dirty[$k] = $true }
    Build-UpcomingViews
}

function Get-HiddenSet {
    $h = New-Object 'Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
    foreach ($s in @($Settings.HiddenShelves)) { [void]$h.Add([string]$s) }
    return , $h
}
function Test-Hidden([string]$shelf, $set) {
    if ($set.Count -eq 0) { return $false }
    if ($set.Contains($shelf)) { return $true }
    foreach ($h in $set) { if ($shelf.StartsWith($h + ' › ', [StringComparison]::OrdinalIgnoreCase)) { return $true } }
    return $false
}
function Get-VisibleViews {
    $set = Get-HiddenSet
    $out = New-Object Collections.Generic.List[object]
    foreach ($v in $Script:AllViews) { if (-not (Test-Hidden $v.Shelf $set)) { $out.Add($v) } }
    return , $out
}

# Replace one film's view everywhere it is shown, without resetting the scroll position
function Update-Film([string]$key) {
    $rec = $Script:Lib[$key]; if (-not $rec) { return }
    $v = New-FilmView $rec
    $old = $Script:ViewByKey[$key]
    $Script:ViewByKey[$key] = $v
    if ($old) {
        $i = $Script:AllViews.IndexOf($old); if ($i -ge 0) { $Script:AllViews[$i] = $v }
        $i = $Script:Filtered.IndexOf($old); if ($i -ge 0) { $Script:Filtered[$i] = $v }
    } else { $Script:AllViews.Add($v) }
    if ($Script:Rows -and $Script:RowIndex.ContainsKey($key)) {
        $ri = $Script:RowIndex[$key]
        if ($ri -lt $Script:Rows.Count) {
            $row = $Script:Rows[$ri]
            $items = @($row.Items | ForEach-Object { if ($_.Key -eq $key) { $v } else { $_ } })
            $Script:Rows[$ri] = [pscustomobject]@{ Header = $row.Header; HeaderSub = $row.HeaderSub; HeaderVis = $row.HeaderVis; Items = $items; Cols = $row.Cols }
        }
    }
    if ($UI.dgList.Visibility -eq 'Visible') { $UI.dgList.Items.Refresh() }
    if ($UI.icPeopleFilms.ItemsSource) {
        $src = @($UI.icPeopleFilms.ItemsSource)
        if (@($src | Where-Object { $_.Key -eq $key }).Count) { $UI.icPeopleFilms.ItemsSource = @($src | ForEach-Object { if ($_.Key -eq $key) { $v } else { $_ } }) }
    }
    foreach ($d in @('Stats', 'People', 'Collections', 'Health')) { $Script:Dirty[$d] = $true }
    if ($Script:CurKey -eq $key) { Show-Detail $key }
}

