# Picture House, part 4 of 20: building the window, and settings and data.
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.

# =====================================================================================
#  Build the window
# =====================================================================================
$reader = New-Object System.Xml.XmlNodeReader $Xaml
try { $Window = [Windows.Markup.XamlReader]::Load($reader); $Window.Add_SourceInitialized({ Set-PHTitleBar $this }) }
catch { $ex = $_.Exception; while ($ex.InnerException) { $ex = $ex.InnerException }; Stop-Startup ("The window layout failed to load: " + $ex.Message) }
if (-not $Window) { Stop-Startup 'The window layout failed to load.' }
$UI = @{}
foreach ($n in $Xaml.SelectNodes('//*[@*[local-name()="Name"]]')) {
    $name = $n.GetAttribute('Name', 'http://schemas.microsoft.com/winfx/2006/xaml')
    if ($name) { $el = $Window.FindName($name); if ($el) { $UI[$name] = $el } }
}
$Window.Title = "$AppName  ·  v$AppVersion"
if ($Script:AppIcon) { $Window.Icon = $Script:AppIcon }   # taskbar and title-bar icon instead of PowerShell's
# a copy of the icon in the data folder, for shortcuts (never written into the repo or Builds)
$icoPath = Join-Path $DataDir 'Picture House.ico'
if (-not (Test-Path -LiteralPath $icoPath)) { Save-AppIcon $icoPath }

$Window.Dispatcher.Add_UnhandledException({
    param($s, $e)
    Write-Log ("UI error: " + $e.Exception.ToString())
    $e.Handled = $true
    try { $UI.txtStatus.Text = 'Something went wrong — details are in the log (Utilities → Open the log)' } catch { Write-Verbose ('the error is already logged above; the status bar may not exist yet' + ': ' + $_.Exception.Message) }
})

# =====================================================================================
#  Settings & data
# =====================================================================================
# Film info in the PC's own language and release dates for its own country, to begin with
# (Windows' language and region settings); both can be changed in Settings.
function Get-DefaultLanguage { try { $c = (Get-Culture).Name; if ($c -match '^[a-z]{2}-[A-Z]{2}$') { return $c } } catch { Write-Verbose 'no culture' }; return 'en-US' }
function Get-DefaultRegion { try { $r = [Globalization.RegionInfo]::CurrentRegion.TwoLetterISORegionName; if ($r -match '^[A-Z]{2}$') { return $r } } catch { Write-Verbose 'no region' }; return 'US' }

function New-DefaultSettings {
    return @{
        Roots = @(); PlayerPath = ''; TmdbKey = ''; Language = (Get-DefaultLanguage); Region = (Get-DefaultRegion)
        RadarrUrl = ''; RadarrKey = ''; RadarrProfileId = 0; RadarrProfileName = ''; RadarrProfileList = @(); RadarrRoot = ''
        SeerrUrl = ''; SeerrKey = ''; UseNfo = $true; AutoFetch = $false; WatchedOnPlay = $false
        HiddenShelves = @(); Sort = 'Title A–Z'; Group = 'None'; View = 'Posters'
        IgnoreFolders = ''; SeerrIgnoreAdded = $true   # nothing ignored to begin with (the one-off Seerr step below is for old settings only)
        Extensions = '.mkv .mp4 .avi .m4v .mov .wmv .ts .m2ts .iso .mpg .mpeg .vob .webm .divx'
        LastScan = ''; WinW2 = 0; WinH2 = 0; WinMax2 = $false; WinCustom = $false; UiZoom = 100; DetailOpen = $true
        Look = 'Light'   # Light (cream), Dark, or System (follow Windows); used from the next start
    }
}

$Settings = New-DefaultSettings
$loaded = PH-LoadJson $Files.Settings
if ($loaded) { foreach ($k in @($loaded.Keys)) { $Settings[$k] = $loaded[$k] } }
$Settings.Roots = @($Settings.Roots | Where-Object { $_ })
$Settings.HiddenShelves = @($Settings.HiddenShelves | Where-Object { $_ })

function Save-Settings { PH-SaveJson $Settings $Files.Settings }
# quality profiles fetched from Radarr last time
$Script:RadarrProfiles = @(@($Settings.RadarrProfileList) | Where-Object { $_ -and $_['Name'] } | ForEach-Object { [pscustomobject]@{ Id = [int]$_['Id']; Name = [string]$_['Name'] } })

$Script:Lib = @{}; $Script:Shelves = @(); $Script:ScanErrors = @()
$j = PH-LoadJson $Files.Library
if ($j) {
    foreach ($f in @($j['Films'])) { if ($f -and $f['Key']) { $Script:Lib[[string]$f['Key']] = $f } }
    $Script:Shelves = @($j['Shelves'] | Where-Object { $_ })
    $Script:ScanErrors = @($j['Errors'] | Where-Object { $_ })
}
$Script:Meta = @{}; $Script:MatchFail = @{}
$j = PH-LoadJson $Files.Meta
if ($j) {
    if ($j['Films']) { foreach ($k in @($j['Films'].Keys)) { $Script:Meta[$k] = $j['Films'][$k] } }
    if ($j['Fails']) { foreach ($k in @($j['Fails'].Keys)) { $Script:MatchFail[$k] = $j['Fails'][$k] } }
}
$Script:User = @{}
$j = PH-LoadJson $Files.User
if ($j) { foreach ($k in @($j.Keys)) { $Script:User[$k] = $j[$k] } }
$Script:Colls = @{}
$j = PH-LoadJson $Files.Colls
if ($j) { foreach ($k in @($j.Keys)) { $Script:Colls[$k] = $j[$k] } }
Remove-Variable j, loaded -ErrorAction SilentlyContinue

# ---- folders to ignore (such as a folder of trailers) --------------------------------------------------
function Get-IgnoreNames { return @(([string]$Settings.IgnoreFolders) -split '[,;]' | ForEach-Object { $_.Trim().ToLowerInvariant() } | Where-Object { $_ }) }
function Set-IgnoreNames { $Global:PH_UserSkip = @(Get-IgnoreNames) }
function Test-IgnoredPath([string]$p) {
    if (-not $p) { return $false }
    $names = $Global:PH_UserSkip; if (-not $names -or $names.Count -eq 0) { return $false }
    foreach ($seg in ($p -split '[\\/]')) { if ($seg -and ($names -contains $seg.ToLowerInvariant())) { return $true } }
    return $false
}
# drop anything already stored that lives under an ignored folder
function Remove-IgnoredFromLibrary {
    Set-IgnoreNames
    $gone = 0
    foreach ($k in @($Script:Lib.Keys)) { if (Test-IgnoredPath ([string]$Script:Lib[$k]['Path'])) { $Script:Lib.Remove($k); $gone++ } }
    $before = @($Script:Shelves).Count + @($Script:ScanErrors).Count
    $Script:Shelves = @($Script:Shelves | Where-Object { -not (Test-IgnoredPath ([string]$_['Path'])) -and -not (@(([string]$_['Name']) -split ' › ' | Where-Object { $Global:PH_UserSkip -contains $_.ToLowerInvariant() }).Count) })
    $Script:ScanErrors = @($Script:ScanErrors | Where-Object { -not (Test-IgnoredPath ([string]$_['Path'])) })
    if ($gone -or $before -ne (@($Script:Shelves).Count + @($Script:ScanErrors).Count)) { Save-Lib }
    return $gone
}
if (-not $Settings.SeerrIgnoreAdded) {
    $names = @(([string]$Settings.IgnoreFolders) -split '[,;]' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    if (-not ($names | Where-Object { $_ -ieq 'Seerr' })) { $names += 'Seerr' }
    $Settings.IgnoreFolders = ($names -join ', ')
    $Settings.SeerrIgnoreAdded = $true
    Save-Settings
}
[void](Remove-IgnoredFromLibrary)

function Save-Lib { PH-SaveJson @{ Version = 1; Films = @($Script:Lib.Values); Shelves = @($Script:Shelves); Errors = @($Script:ScanErrors) } $Files.Library }
function Save-Meta { PH-SaveJson @{ Version = 1; Films = $Script:Meta; Fails = $Script:MatchFail } $Files.Meta }
function Save-User { PH-SaveJson $Script:User $Files.User }
function Save-Colls { PH-SaveJson $Script:Colls $Files.Colls }

function Get-User([string]$key, [switch]$Create) {
    $u = $Script:User[$key]
    if (-not $u -and $Create) {
        $u = @{ Watched = $false; WatchedOn = ''; Fav = $false; Watchlist = $false; ListAdded = ''; MyRating = 0; Notes = ''; LastPlayed = ''; PlayCount = 0 }
        $Script:User[$key] = $u
    }
    return $u
}

