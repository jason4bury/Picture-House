# Picture House, part 1 of 20: the shared code loaded into the window and every background worker.
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.

# =====================================================================================
#  Shared code — loaded into the main window AND into every background worker
# =====================================================================================
$SharedCode = @'
try { [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12 } catch { <# older .NET already has TLS 1.2 on, or can't; requests say if they fail #> }

$Global:PH_SkipDirs = @('extras','featurettes','behind the scenes','deleted scenes','interviews','scenes','shorts',
                       'trailers','other','others','sample','samples','subs','subtitles','artwork','metadata',
                       'extrafanart','extrathumbs','specials','bonus','bonus features','video_ts','bdmv','certificate','audio_ts')

function PH-IsSkipDir([string]$name) {
    if ([string]::IsNullOrEmpty($name)) { return $true }
    $c = $name[0]
    if ($c -eq '@' -or $c -eq '.' -or $c -eq '#' -or $c -eq '$') { return $true }
    $low = $name.ToLowerInvariant()
    if ($Global:PH_UserSkip -and ($Global:PH_UserSkip -contains $low)) { return $true }
    return ($Global:PH_SkipDirs -contains $low)
}

function PH-IsJunkToken([string]$t) {
    return ($t -match '^(?i)(2160p|1080p|1080i|720p|576p|480p|4k|uhd|bluray|blu-ray|bdrip|brrip|webrip|web-dl|webdl|hdtv|dvdrip|dvdscr|remux|x264|x265|h264|h265|hevc|avc|xvid|divx|hdr|hdr10|dovi|aac|ac3|eac3|dts|dts-hd|atmos|truehd|proper|repack|unrated|remastered|imax|10bit|8bit|internal|limited)$')
}

function PH-ParseName([string]$name) {
    $r = @{ Title = $name; Year = 0; Tmdb = 0; Imdb = ''; Edition = '' }
    $n = $name
    if ($n -match '(?i)[\[\{]tmdb(?:id)?[-=](\d+)[\]\}]') { $r.Tmdb = [int]$Matches[1] }
    if ($n -match '(?i)(tt\d{7,9})') { $r.Imdb = $Matches[1].ToLowerInvariant() }
    if ($n -match '(?i)\{edition-([^\}]+)\}') { $r.Edition = $Matches[1] }
    $n = [regex]::Replace($n, '\{[^\}]*\}', ' ')
    $n = [regex]::Replace($n, '(?i)\[(?:tmdb|imdb)[^\]]*\]', ' ')
    $t = ''
    $m = [regex]::Match($n, '[\(\[]((?:19|20)\d{2})[\)\]]')
    if ($m.Success) {
        $r.Year = [int]$m.Groups[1].Value
        $t = $n.Substring(0, $m.Index)
        if ([string]::IsNullOrWhiteSpace($t)) { $t = $n.Substring($m.Index + $m.Length) }
        if ($t.Trim() -notmatch ' ') { $t = $t -replace '[\._]', ' ' } else { $t = $t -replace '_', ' ' }
    } else {
        $tokens = @([regex]::Split($n, '[\. _]+') | Where-Object { $_ -ne '' })
        $idx = -1
        for ($i = 1; $i -lt $tokens.Count; $i++) {
            if ($tokens[$i] -match '^(19|20)\d{2}$') { $idx = $i }
            elseif (PH-IsJunkToken $tokens[$i]) { break }
        }
        if ($idx -gt 0) {
            $r.Year = [int]$tokens[$idx]
            $t = ($tokens[0..($idx - 1)] -join ' ')
        } else {
            $keep = New-Object Collections.ArrayList
            foreach ($tk in $tokens) { if (PH-IsJunkToken $tk) { break }; [void]$keep.Add($tk) }
            if ($keep.Count -gt 0) { $t = ($keep -join ' ') } else { $t = $n }
        }
    }
    $t = [regex]::Replace($t, '\[[^\]]*\]', ' ')
    $t = [regex]::Replace($t, '\s+', ' ').Trim(' ', '-', '.', '_', ',')
    if ($t -match '^(.*), (The|A|An)$') { $t = $Matches[2] + ' ' + $Matches[1] }
    if ($t) { $r.Title = $t }
    return $r
}

function PH-GetRes([string]$s) {
    if ($s -match '(?i)(2160p|\b4k\b|\buhd\b)') { return '4K' }
    if ($s -match '(?i)1080[pi]') { return '1080p' }
    if ($s -match '(?i)720p') { return '720p' }
    if ($s -match '(?i)(576p|480p|dvdrip|\bdvd\b|xvid|divx|\bsd\b)') { return 'SD' }
    return ''
}

function PH-ResFromWidth([int]$w) {
    if ($w -ge 3000) { return '4K' }
    if ($w -ge 1800) { return '1080p' }
    if ($w -ge 1200) { return '720p' }
    if ($w -gt 0) { return 'SD' }
    return ''
}

function PH-NormTitle([string]$t) {
    if (-not $t) { return '' }
    $s = $t.ToLowerInvariant().Normalize([Text.NormalizationForm]::FormD)
    $s = [regex]::Replace($s, '\p{Mn}', '')
    $s = $s.Replace('&', ' and ')
    $s = [regex]::Replace($s, '[^a-z0-9]+', ' ').Trim()
    $s = [regex]::Replace($s, '^(the|a|an) ', '')
    return $s
}

function PH-Hash([string]$s) {
    $md5 = [Security.Cryptography.MD5]::Create()
    $b = $md5.ComputeHash([Text.Encoding]::UTF8.GetBytes($s))
    $md5.Dispose()
    return ([BitConverter]::ToString($b) -replace '-', '').ToLowerInvariant()
}

function PH-MakeThumb([string]$src, [string]$destDir, [int]$width) {
    try {
        $fi = New-Object IO.FileInfo $src
        if (-not $fi.Exists) { return $null }
        $dest = Join-Path $destDir ((PH-Hash ($src.ToLowerInvariant() + '|' + $fi.LastWriteTimeUtc.Ticks + '|' + $width)) + '.jpg')
        if (Test-Path -LiteralPath $dest) { return $dest }
        Add-Type -AssemblyName System.Drawing
        $bytes = [IO.File]::ReadAllBytes($src)
        $ms = New-Object IO.MemoryStream (, $bytes)
        $img = [Drawing.Image]::FromStream($ms)
        try {
            $w2 = $width; $h = [int]([double]$img.Height * $width / [math]::Max(1.0, [double]$img.Width))
            if ($img.Width -le $width) { $w2 = $img.Width; $h = $img.Height }
            $bmp = New-Object Drawing.Bitmap $w2, $h
            $g = [Drawing.Graphics]::FromImage($bmp)
            $g.InterpolationMode = [Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
            $g.PixelOffsetMode = [Drawing.Drawing2D.PixelOffsetMode]::HighQuality
            $g.DrawImage($img, 0, 0, $w2, $h)
            $g.Dispose()
            $enc = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object { $_.MimeType -eq 'image/jpeg' } | Select-Object -First 1
            $ep = New-Object Drawing.Imaging.EncoderParameters 1
            $ep.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality, [long]86)
            $bmp.Save($dest, $enc, $ep)
            $bmp.Dispose()
        } finally { $img.Dispose(); $ms.Dispose() }
        return $dest
    } catch { return $null }   # no log in the workers: the film just keeps the picture it had
}

# Picture width straight from an MKV file's header (Windows itself can't read MKV details)
function PH-MkvWidth([string]$path) {
    $fs = $null
    try {
        $fs = [IO.File]::Open($path, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
        $script:mkvFs = $fs
        function Read-EbmlId {
            $b = $script:mkvFs.ReadByte(); if ($b -lt 0) { return -1 }
            if ($b -band 0x80) { $len = 1 } elseif ($b -band 0x40) { $len = 2 } elseif ($b -band 0x20) { $len = 3 } elseif ($b -band 0x10) { $len = 4 } else { return -1 }
            $v = [long]$b
            for ($i = 1; $i -lt $len; $i++) { $v = ($v -shl 8) -bor $script:mkvFs.ReadByte() }
            return $v
        }
        function Read-EbmlSize {
            $b = $script:mkvFs.ReadByte(); if ($b -lt 0) { return -2 }
            $mask = 0x80; $len = 1
            while ($len -le 8 -and -not ($b -band $mask)) { $mask = $mask -shr 1; $len++ }
            if ($len -gt 8) { return -2 }
            $v = [long]($b -band ($mask - 1)); $allOnes = ($v -eq ($mask - 1))
            for ($i = 1; $i -lt $len; $i++) { $x = $script:mkvFs.ReadByte(); $v = ($v -shl 8) -bor $x; if ($x -ne 0xFF) { $allOnes = $false } }
            if ($allOnes) { return -1 }
            return $v
        }
        function Find-PixelWidth([long]$end) {
            while ($script:mkvFs.Position -lt $end) {
                $id = Read-EbmlId; $sz = Read-EbmlSize
                if ($id -lt 0 -or $sz -lt 0) { return 0 }
                if ($id -eq 0xAE -or $id -eq 0xE0) { $r = Find-PixelWidth ($script:mkvFs.Position + $sz); if ($r -gt 0) { return $r } }
                elseif ($id -eq 0xB0) { $v = [long]0; for ($i = 0; $i -lt $sz; $i++) { $v = ($v -shl 8) -bor $script:mkvFs.ReadByte() }; return $v }
                else { [void]$script:mkvFs.Seek($sz, [IO.SeekOrigin]::Current) }
            }
            return 0
        }
        if ((Read-EbmlId) -ne 0x1A45DFA3) { return 0 }
        $sz = Read-EbmlSize; if ($sz -lt 0) { return 0 }; [void]$fs.Seek($sz, [IO.SeekOrigin]::Current)
        if ((Read-EbmlId) -ne 0x18538067) { return 0 }
        $segSize = Read-EbmlSize
        $segEnd = $(if ($segSize -lt 0) { $fs.Length } else { $fs.Position + $segSize })
        for ($n = 0; $n -lt 64 -and $fs.Position -lt $segEnd; $n++) {
            $id = Read-EbmlId; $sz = Read-EbmlSize
            if ($id -lt 0 -or $sz -lt 0) { return 0 }
            if ($id -eq 0x1654AE6B) { return (Find-PixelWidth ($fs.Position + $sz)) }
            if ($id -eq 0x1F43B675) { return 0 }
            [void]$fs.Seek($sz, [IO.SeekOrigin]::Current)
        }
        return 0
    } catch { return 0 }   # probing: 0 means "not known", and the next way of finding the width is tried
    finally { if ($fs) { $fs.Dispose() } }
}

function PH-X($node, [string]$xpath) {
    if ($null -eq $node) { return '' }
    $n = $node.SelectSingleNode($xpath)
    if ($n) { return $n.InnerText.Trim() }
    return ''
}

function PH-NewMeta([string]$source) {
    return @{ Source = $source; TmdbId = 0; ImdbId = ''; Title = ''; OriginalTitle = ''; Tagline = ''; Overview = '';
              Runtime = 0; Rating = 0.0; Votes = 0; Release = ''; Year = 0; Genres = @(); Directors = @(); Writers = @();
              Cast = @(); Cert = ''; CollectionId = 0; CollectionName = ''; Trailer = ''; PosterPath = ''; BackdropPath = '';
              PosterThumb = ''; Backdrop = ''; Studio = ''; Country = ''; Width = 0; Fetched = (Get-Date).ToString('s') }
}

function PH-ReadNfo([string]$path) {
    try {
        $raw = [IO.File]::ReadAllText($path)
        $i = $raw.IndexOf('<movie'); if ($i -lt 0) { return $null }
        $j = $raw.LastIndexOf('</movie>'); if ($j -lt 0) { return $null }
        $x = New-Object Xml.XmlDocument
        $x.LoadXml($raw.Substring($i, $j - $i + 8))
        $m = $x.SelectSingleNode('/movie')
        $meta = PH-NewMeta 'nfo'
        $meta.Title = PH-X $m 'title'
        $meta.OriginalTitle = PH-X $m 'originaltitle'
        $meta.Tagline = PH-X $m 'tagline'
        $meta.Overview = PH-X $m 'plot'
        if (-not $meta.Overview) { $meta.Overview = PH-X $m 'outline' }
        $rt = PH-X $m 'runtime'; if ($rt -match '(\d+)') { $meta.Runtime = [int]$Matches[1] }
        $rv = PH-X $m "ratings/rating[@default='true']/value"
        if (-not $rv) { $rv = PH-X $m 'ratings/rating/value' }
        if (-not $rv) { $rv = PH-X $m 'rating' }
        $dv = 0.0; if ([double]::TryParse($rv, [Globalization.NumberStyles]::Float, [Globalization.CultureInfo]::InvariantCulture, [ref]$dv)) { $meta.Rating = [math]::Round($dv, 1) }
        $rel = PH-X $m 'premiered'; if (-not $rel) { $rel = PH-X $m 'releasedate' }
        $meta.Release = $rel
        $yr = PH-X $m 'year'
        if ($yr -match '^\d{4}$') { $meta.Year = [int]$yr } elseif ($rel -match '^(\d{4})') { $meta.Year = [int]$Matches[1] }
        $meta.Genres = @($m.SelectNodes('genre') | ForEach-Object { $_.InnerText.Trim() } | Where-Object { $_ })
        $meta.Directors = @($m.SelectNodes('director') | ForEach-Object { @{ Id = 0; Name = $_.InnerText.Trim(); Photo = $null } } | Select-Object -First 3)
        $meta.Writers = @($m.SelectNodes('credits') | ForEach-Object { $_.InnerText.Trim() } | Select-Object -First 3)
        $cast = New-Object Collections.ArrayList
        foreach ($a in $m.SelectNodes('actor')) {
            if ($cast.Count -ge 15) { break }
            $ph = PH-X $a 'thumb'; if (-not ($ph -match '^https?://')) { $ph = $null }
            [void]$cast.Add(@{ Id = 0; Name = (PH-X $a 'name'); Role = (PH-X $a 'role'); Photo = $ph })
        }
        $meta.Cast = $cast.ToArray()
        $t = PH-X $m "uniqueid[@type='tmdb']"; if (-not $t) { $t = PH-X $m 'tmdbid' }
        if ($t -match '^\d+$') { $meta.TmdbId = [int]$t }
        $im = PH-X $m "uniqueid[@type='imdb']"; if (-not $im) { $im = PH-X $m 'imdbid' }
        if (-not $im) { $id = PH-X $m 'id'; if ($id -match '^tt\d+') { $im = $id } elseif ($id -match '^\d+$' -and -not $meta.TmdbId) { $meta.TmdbId = [int]$id } }
        $meta.ImdbId = $im
        $setNode = $m.SelectSingleNode('set')
        if ($setNode) {
            $sn = PH-X $setNode 'name'; if (-not $sn) { $sn = $setNode.InnerText.Trim() }
            $meta.CollectionName = $sn
            $cid = $setNode.GetAttribute('tmdbcolid'); if ($cid -match '^\d+$') { $meta.CollectionId = [int]$cid }
        }
        $tr = PH-X $m 'trailer'; if ($tr -match 'videoid=([A-Za-z0-9_\-]{6,})') { $meta.Trailer = $Matches[1] }
        $cert = PH-X $m 'mpaa'; if ($cert -match ':') { $cert = ($cert -split ':')[-1] }
        $meta.Cert = ($cert -replace '(?i)^rated\s+', '').Trim()
        $meta.Studio = PH-X $m 'studio'
        $meta.Country = PH-X $m 'country'
        $w = PH-X $m 'fileinfo/streamdetails/video/width'; if ($w -match '^\d+$') { $meta.Width = [int]$w }
        return $meta
    } catch { return $null }   # no log in the workers: an unreadable .nfo is skipped and TMDb is used instead
}

function PH-Tmdb([string]$key, [string]$path, [hashtable]$q) {
    $pairs = New-Object Collections.ArrayList
    if ($q) { foreach ($k in $q.Keys) { $v = $q[$k]; if ($null -ne $v -and "$v" -ne '' -and "$v" -ne '0') { [void]$pairs.Add($k + '=' + [uri]::EscapeDataString([string]$v)) } } }
    $headers = @{ Accept = 'application/json' }
    if ($key -like 'eyJ*') { $headers['Authorization'] = 'Bearer ' + $key } else { [void]$pairs.Add('api_key=' + $key) }
    $url = 'https://api.themoviedb.org/3' + $path
    if ($pairs.Count) { $url += '?' + ($pairs -join '&') }
    for ($try = 0; $try -lt 3; $try++) {
        try { return (Invoke-RestMethod -Uri $url -Headers $headers -TimeoutSec 25 -UseBasicParsing) }
        catch {
            $code = 0; try { $code = [int]$_.Exception.Response.StatusCode } catch { <# no HTTP status: treated as a general failure below #> }
            if ($code -eq 429) { Start-Sleep -Seconds 2; continue }
            if ($code -eq 404) { return $null }
            if ($code -eq 401) { throw 'TMDb rejected the API key (401).' }
            if ($try -eq 2) { throw }
            Start-Sleep -Milliseconds 600
        }
    }
    return $null
}

function PH-ImgUrl($p, [string]$size) {
    if ($p) { return 'https://image.tmdb.org/t/p/' + $size + $p }
    return $null
}

function PH-Download([string]$url, [string]$dest) {
    if (Test-Path -LiteralPath $dest) { return $dest }
    try {
        $wc = New-Object Net.WebClient
        $wc.DownloadFile($url, $dest + '.part')
        $wc.Dispose()
        Move-Item -LiteralPath ($dest + '.part') -Destination $dest -Force
        return $dest
    } catch { return $null }   # no log in the workers: callers treat $null as "no picture" and try again later
}

function PH-TmdbSearch([string]$key, [string]$title, [int]$year, [string]$lang) {
    $res = @()
    if ($year -gt 0) {
        $r = PH-Tmdb $key '/search/movie' @{ query = $title; year = $year; language = $lang; include_adult = 'false' }
        if ($r) { $res = @($r.results) }
    }
    if ($res.Count -eq 0) {
        $r = PH-Tmdb $key '/search/movie' @{ query = $title; language = $lang; include_adult = 'false' }
        if ($r) { $res = @($r.results) }
    }
    return , $res
}

function PH-PickBest($results, [string]$title, [int]$year) {
    if (-not $results -or @($results).Count -eq 0) { return $null }
    $nt = PH-NormTitle $title
    $best = $null; $bestScore = -9999; $i = 0
    foreach ($r in $results) {
        $s = 0.0
        $ry = 0; if ($r.release_date -and ([string]$r.release_date).Length -ge 4) { $ry = [int]([string]$r.release_date).Substring(0, 4) }
        if ((PH-NormTitle $r.title) -eq $nt -or (PH-NormTitle $r.original_title) -eq $nt) { $s += 50 }
        if ($year -gt 0 -and $ry -gt 0) {
            $d = [math]::Abs($ry - $year)
            if ($d -eq 0) { $s += 40 } elseif ($d -eq 1) { $s += 25 } else { $s -= 15 }
        }
        $s -= $i * 3
        $s += [math]::Min(10.0, [math]::Log10([double]$r.vote_count + 1) * 3)
        if ($s -gt $bestScore) { $bestScore = $s; $best = $r }
        $i++
        if ($i -ge 8) { break }
    }
    return $best
}

function PH-TmdbMeta([string]$key, [int]$id, [string]$cacheDir, [string]$lang, [string]$region) {
    $d = PH-Tmdb $key "/movie/$id" @{ language = $lang; append_to_response = 'credits,release_dates,videos' }
    if (-not $d) { return $null }
    $meta = PH-NewMeta 'tmdb'
    $meta.TmdbId = [int]$d.id; $meta.ImdbId = [string]$d.imdb_id
    $meta.Title = [string]$d.title; $meta.OriginalTitle = [string]$d.original_title
    $meta.Tagline = [string]$d.tagline; $meta.Overview = [string]$d.overview
    $meta.Runtime = [int]$d.runtime; $meta.Rating = [math]::Round([double]$d.vote_average, 1); $meta.Votes = [int]$d.vote_count
    $meta.Release = [string]$d.release_date
    if ($meta.Release.Length -ge 4) { $meta.Year = [int]$meta.Release.Substring(0, 4) }
    $meta.Genres = @($d.genres | ForEach-Object { [string]$_.name })
    if ($d.belongs_to_collection) { $meta.CollectionId = [int]$d.belongs_to_collection.id; $meta.CollectionName = [string]$d.belongs_to_collection.name }
    if ($d.production_companies) { $meta.Studio = (@($d.production_companies | Select-Object -First 2 | ForEach-Object { [string]$_.name }) -join ', ') }
    if ($d.production_countries) { $meta.Country = (@($d.production_countries | Select-Object -First 2 | ForEach-Object { [string]$_.name }) -join ', ') }
    if ($d.credits) {
        $meta.Directors = @($d.credits.crew | Where-Object { $_.job -eq 'Director' } | Select-Object -First 3 | ForEach-Object {
            @{ Id = [int]$_.id; Name = [string]$_.name; Photo = (PH-ImgUrl $_.profile_path 'w185') } })
        $meta.Writers = @($d.credits.crew | Where-Object { $_.job -eq 'Screenplay' -or $_.job -eq 'Writer' -or $_.job -eq 'Novel' } |
                          ForEach-Object { [string]$_.name } | Select-Object -Unique -First 3)
        $meta.Cast = @($d.credits.cast | Sort-Object { [int]$_.order } | Select-Object -First 15 | ForEach-Object {
            @{ Id = [int]$_.id; Name = [string]$_.name; Role = [string]$_.character; Photo = (PH-ImgUrl $_.profile_path 'w185') } })
    }
    if ($d.release_dates) {
        foreach ($reg in @($region, 'US')) {
            $rr = @($d.release_dates.results | Where-Object { $_.iso_3166_1 -eq $reg })
            if ($rr.Count) {
                $c = @($rr[0].release_dates | Where-Object { $_.certification } | Select-Object -First 1)
                if ($c.Count) { $meta.Cert = [string]$c[0].certification; break }
            }
        }
    }
    if ($d.videos) {
        $v = @($d.videos.results | Where-Object { $_.site -eq 'YouTube' -and $_.type -eq 'Trailer' } | Sort-Object { -[int][bool]$_.official })
        if ($v.Count) { $meta.Trailer = [string]$v[0].key }
    }
    $meta.PosterPath = [string]$d.poster_path
    $meta.BackdropPath = [string]$d.backdrop_path
    if ($meta.PosterPath) {
        $f = Join-Path $cacheDir ('posters\tmdb' + ($meta.PosterPath -replace '[^A-Za-z0-9\.]', ''))
        $p = PH-Download ('https://image.tmdb.org/t/p/w342' + $meta.PosterPath) $f
        if ($p) { $meta.PosterThumb = $p }
    }
    if ($meta.BackdropPath) {
        $f = Join-Path $cacheDir ('backdrops\tmdb' + ($meta.BackdropPath -replace '[^A-Za-z0-9\.]', ''))
        $p = PH-Download ('https://image.tmdb.org/t/p/w1280' + $meta.BackdropPath) $f
        if ($p) { $meta.Backdrop = $p }
    }
    return $meta
}

function PH-TmdbCollection([string]$key, [int]$id, [string]$lang) {
    $c = PH-Tmdb $key "/collection/$id" @{ language = $lang }
    if (-not $c) { return $null }
    $parts = @($c.parts | Sort-Object { if ($_.release_date) { [string]$_.release_date } else { '9999' } } | ForEach-Object {
        $y = 0; if ($_.release_date -and ([string]$_.release_date).Length -ge 4) { $y = [int]([string]$_.release_date).Substring(0, 4) }
        @{ Id = [int]$_.id; Title = [string]$_.title; Release = [string]$_.release_date; Year = $y;
           Poster = (PH-ImgUrl $_.poster_path 'w342'); Overview = [string]$_.overview } })
    return @{ Id = [int]$c.id; Name = [string]$c.name; Overview = [string]$c.overview; Poster = (PH-ImgUrl $c.poster_path 'w342');
              Parts = $parts; Fetched = (Get-Date).ToString('s') }
}

function PH-PersonDetails($p) {
    # $p: @{ Key; Lang; Name; Id; Dept } — returns the TMDb person record (credits trimmed to the 80 best known)
    $id = [int]$p.Id
    if (-not $id) {
        $r = PH-Tmdb $p.Key '/search/person' @{ query = $p.Name; language = $p.Lang; include_adult = 'false' }
        $hits = @($r.results)
        if ($p.Dept) { $pref = @($hits | Where-Object { $_.known_for_department -eq $p.Dept }); if ($pref.Count) { $hits = $pref } }
        if ($hits.Count) { $id = [int]$hits[0].id }
    }
    if (-not $id) { return @{ Name = $p.Name; NotFound = $true; Asked = [int]$p.Id; Fetched = (Get-Date).ToString('s') } }
    $d = PH-Tmdb $p.Key "/person/$id" @{ language = $p.Lang; append_to_response = 'movie_credits,external_ids' }
    if (-not $d) { return @{ Name = $p.Name; NotFound = $true; Asked = [int]$p.Id; Fetched = (Get-Date).ToString('s') } }
    $bio = [string]$d.biography
    if (-not $bio -and $p.Lang -ne 'en-US') {
        $en = PH-Tmdb $p.Key "/person/$id" @{ language = 'en-US' }
        if ($en) { $bio = [string]$en.biography }
    }
    $credits = @{}
    foreach ($c in @($d.movie_credits.cast)) {
        $k = [string]$c.id; if ($credits.ContainsKey($k)) { continue }
        $y = 0; if ($c.release_date -and ([string]$c.release_date).Length -ge 4) { $y = [int]([string]$c.release_date).Substring(0, 4) }
        $credits[$k] = @{ Id = [int]$c.id; Title = [string]$c.title; Year = $y; Release = [string]$c.release_date; Role = [string]$c.character
                          Poster = (PH-ImgUrl $c.poster_path 'w342'); Popularity = [double]$c.popularity; Votes = [int]$c.vote_count }
    }
    foreach ($c in @($d.movie_credits.crew | Where-Object { $_.job -eq 'Director' })) {
        $k = [string]$c.id
        if ($credits.ContainsKey($k)) { $credits[$k].Role = 'Director' + $(if ($credits[$k].Role) { ' · ' + $credits[$k].Role } else { '' }); continue }
        $y = 0; if ($c.release_date -and ([string]$c.release_date).Length -ge 4) { $y = [int]([string]$c.release_date).Substring(0, 4) }
        $credits[$k] = @{ Id = [int]$c.id; Title = [string]$c.title; Year = $y; Release = [string]$c.release_date; Role = 'Director'
                          Poster = (PH-ImgUrl $c.poster_path 'w342'); Popularity = [double]$c.popularity; Votes = [int]$c.vote_count }
    }
    $keep = @($credits.Values | Sort-Object { [double]$_.Popularity } -Descending | Select-Object -First 80)
    # for "you have X of Y": every released film they directed, and every released film they acted in that people
    # actually saw (20+ TMDb votes) — leaving out documentaries and "Himself / Herself" appearances
    $today = (Get-Date).ToString('yyyy-MM-dd')
    $dirIds = @($d.movie_credits.crew | Where-Object { $_.job -eq 'Director' -and $_.release_date -and [string]$_.release_date -le $today -and -not $_.video -and [int]$_.vote_count -ge 5 } |
                ForEach-Object { [int]$_.id } | Select-Object -Unique)
    $actIds = @($d.movie_credits.cast | Where-Object { $_.release_date -and [string]$_.release_date -le $today -and -not $_.video -and [int]$_.vote_count -ge 20 -and
                    -not (@($_.genre_ids) -contains 99) -and -not ([string]$_.character -match '^\s*(him|her|them)?self\b|\(uncredited\)|^\s*narrator') } |
                ForEach-Object { [int]$_.id } | Select-Object -Unique)
    return @{
        DirIds = $dirIds; ActIds = $actIds;
        Asked = [int]$p.Id; Name = $p.Name; Id = $id; RealName = [string]$d.name; Bio = $bio; Birthday = [string]$d.birthday; Deathday = [string]$d.deathday
        Place = [string]$d.place_of_birth; Dept = [string]$d.known_for_department; Photo = (PH-ImgUrl $d.profile_path 'w342')
        Imdb = [string]$d.external_ids.imdb_id; Credits = $keep; Fetched = (Get-Date).ToString('s')
    }
}
'@
. ([scriptblock]::Create($SharedCode))

