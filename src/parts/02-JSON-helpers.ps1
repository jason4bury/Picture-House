# Picture House, part 2 of 20: the JSON helpers.
# Loaded in order by ..\Picture-House.ps1 into its own scope; it does not run on its own.

# =====================================================================================
#  JSON helpers (fast on PowerShell 7, safe on 5.1)
# =====================================================================================
function PH-Norm($o) {
    if ($null -eq $o) { return $null }
    if ($o -is [Collections.IDictionary]) {
        $h = @{}
        foreach ($k in @($o.Keys)) { $h[[string]$k] = PH-Norm $o[$k] }
        return $h
    }
    if ($o -is [string]) { return $o }
    if ($o -is [Collections.IEnumerable]) {
        $a = New-Object Collections.ArrayList
        foreach ($i in $o) { [void]$a.Add((PH-Norm $i)) }
        return , ($a.ToArray())
    }
    return $o
}

function PH-LoadJson([string]$path) {
    try {
        if (-not (Test-Path -LiteralPath $path)) { return $null }
        $txt = [IO.File]::ReadAllText($path, [Text.Encoding]::UTF8)
        if ([string]::IsNullOrWhiteSpace($txt)) { return $null }
        if ($PSVersionTable.PSVersion.Major -ge 6) { $o = ConvertFrom-Json -InputObject $txt -AsHashtable }
        else {
            Add-Type -AssemblyName System.Web.Extensions
            $js = New-Object Web.Script.Serialization.JavaScriptSerializer
            $js.MaxJsonLength = [int]::MaxValue; $js.RecursionLimit = 256
            $o = $js.DeserializeObject($txt)
        }
        return (PH-Norm $o)
    } catch {
        Write-Log "Could not read $path : $($_.Exception.Message)"
        return $null
    }
}

function PH-JsonStr([string]$s) {
    $s = $s.Replace('\', '\\').Replace('"', '\"').Replace("`r", '\r').Replace("`n", '\n').Replace("`t", '\t')
    $s = [regex]::Replace($s, '[\x00-\x1f]', '')
    return '"' + $s + '"'
}

function PH-ToJson($o, [Text.StringBuilder]$sb) {
    if ($null -eq $o) { [void]$sb.Append('null'); return }
    $b = $o
    if ($o -is [Management.Automation.PSObject]) { $b = $o.PSObject.BaseObject }
    if ($b -is [string]) { [void]$sb.Append((PH-JsonStr $b)); return }
    if ($b -is [bool]) { if ($b) { [void]$sb.Append('true') } else { [void]$sb.Append('false') }; return }
    if ($b -is [datetime]) { [void]$sb.Append('"' + $b.ToString('s') + '"'); return }
    if ($b -is [int] -or $b -is [long] -or $b -is [int16] -or $b -is [byte] -or $b -is [uint32] -or $b -is [uint64]) { [void]$sb.Append($b.ToString([Globalization.CultureInfo]::InvariantCulture)); return }
    if ($b -is [double] -or $b -is [single] -or $b -is [decimal]) {
        $dv = [double]$b; if ([double]::IsNaN($dv) -or [double]::IsInfinity($dv)) { $dv = 0 }
        [void]$sb.Append($dv.ToString('R', [Globalization.CultureInfo]::InvariantCulture)); return
    }
    if ($b -is [Collections.IDictionary]) {
        [void]$sb.Append('{'); $first = $true
        foreach ($k in $b.Keys) {
            if (-not $first) { [void]$sb.Append(',') }; $first = $false
            [void]$sb.Append((PH-JsonStr ([string]$k))); [void]$sb.Append(':')
            PH-ToJson $b[$k] $sb
        }
        [void]$sb.Append('}'); return
    }
    if ($b -is [Management.Automation.PSCustomObject]) {
        [void]$sb.Append('{'); $first = $true
        foreach ($p in $o.PSObject.Properties) {
            if (-not $first) { [void]$sb.Append(',') }; $first = $false
            [void]$sb.Append((PH-JsonStr $p.Name)); [void]$sb.Append(':')
            PH-ToJson $p.Value $sb
        }
        [void]$sb.Append('}'); return
    }
    if ($b -is [Collections.IEnumerable]) {
        [void]$sb.Append('['); $first = $true
        foreach ($i in $b) {
            if (-not $first) { [void]$sb.Append(',') }; $first = $false
            PH-ToJson $i $sb
        }
        [void]$sb.Append(']'); return
    }
    [void]$sb.Append((PH-JsonStr ([string]$b)))
}

function PH-ConvertToJson($obj) {
    if ($PSVersionTable.PSVersion.Major -ge 6) { return (ConvertTo-Json -InputObject $obj -Depth 12 -Compress) }
    $sb = New-Object Text.StringBuilder 65536
    PH-ToJson $obj $sb
    return $sb.ToString()
}

function PH-SaveJson($obj, [string]$path) {
    try {
        $json = PH-ConvertToJson $obj
        $tmp = $path + '.tmp'
        [IO.File]::WriteAllText($tmp, $json, (New-Object Text.UTF8Encoding $false))
        if (Test-Path -LiteralPath $path) { Copy-Item -LiteralPath $path -Destination ($path + '.bak') -Force }
        Move-Item -LiteralPath $tmp -Destination $path -Force
    } catch { Write-Log "Save failed for $path : $($_.Exception.Message)" }
}

function PH-Date($v) {
    if ($null -eq $v -or "$v" -eq '') { return [datetime]::MinValue }
    if ($v -is [datetime]) { return $v }
    $d = [datetime]::MinValue
    if ([datetime]::TryParse([string]$v, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::None, [ref]$d)) { return $d }
    return [datetime]::MinValue
}

