# ==============================================================================
# WingetService.ps1 - Winget Output Parsing, Jobs & Process Management
# ==============================================================================

function Parse-WingetUpgradeLines {
    param([string[]]$Lines)
    if (-not $Lines -or $Lines.Count -eq 0) { return @() }
    $sep = -1
    for ($i = 0; $i -lt $Lines.Count; $i++) {
        if ($Lines[$i] -match '^-{10,}') { $sep = $i; break }
    }
    if ($sep -le 0) { return @() }
    $hdr = $Lines[$sep - 1]
    $m = [regex]::Match($hdr, '\bId\b', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
    $idCol = if ($m.Success) { $m.Index } else { $hdr.IndexOf('Id', [System.StringComparison]::OrdinalIgnoreCase) }
    if ($idCol -lt 0) { return @() }

    $footer = 'actualizaciones disponibles|upgrades available|paquete\(s\)|package\(s\)|following packages|siguientes paquetes'
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $upgrades = New-Object 'System.Collections.Generic.List[object]'
    for ($i = $sep + 1; $i -lt $Lines.Count; $i++) {
        $line = $Lines[$i]
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        if ($line -match $footer) { break }
        if ($line.Length -le $idCol) { continue }
        $name = $line.Substring(0, $idCol).Trim()
        $tokens = -split ($line.Substring($idCol).Trim())
        if ($tokens.Count -lt 2 -or -not $seen.Add($tokens[0])) { continue }
        $upgrades.Add([PSCustomObject]@{
            Nombre     = $name
            Id         = $tokens[0]
            Actual     = $tokens[1]
            Disponible = if ($tokens.Count -ge 3) { $tokens[2] } else { '' }
        })
    }
    return @($upgrades | Sort-Object -Property Nombre)
}

function Start-WingetUpgradesJob {
    return Start-Job -ScriptBlock {
        try {
            [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
            $raw = winget.exe upgrade --accept-source-agreements 2>$null
            if (-not $raw) { return @() }
            $lines = $raw -split "`r?`n"
            $sep = -1
            for ($i = 0; $i -lt $lines.Count; $i++) {
                if ($lines[$i] -match '^-{10,}') { $sep = $i; break }
            }
            if ($sep -le 0) { return @() }
            $hdr = $lines[$sep - 1]
            $m = [regex]::Match($hdr, '\bId\b', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
            $idCol = if ($m.Success) { $m.Index } else { $hdr.IndexOf('Id', [System.StringComparison]::OrdinalIgnoreCase) }
            if ($idCol -lt 0) { return @() }
            $footer = 'actualizaciones disponibles|upgrades available|paquete\(s\)|package\(s\)|following packages|siguientes paquetes'
            $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
            $upgrades = New-Object 'System.Collections.Generic.List[object]'
            for ($i = $sep + 1; $i -lt $lines.Count; $i++) {
                $l = $lines[$i]
                if ([string]::IsNullOrWhiteSpace($l)) { continue }
                if ($l -match $footer) { break }
                if ($l.Length -le $idCol) { continue }
                $tokens = -split ($l.Substring($idCol).Trim())
                if ($tokens.Count -lt 2 -or -not $seen.Add($tokens[0])) { continue }
                $upgrades.Add([PSCustomObject]@{
                    Nombre     = $l.Substring(0, $idCol).Trim()
                    Id         = $tokens[0]
                    Actual     = $tokens[1]
                    Disponible = if ($tokens.Count -ge 3) { $tokens[2] } else { '' }
                })
            }
            return @($upgrades | Sort-Object -Property Nombre)
        } catch { return @() }
    }
}

function Start-WingetInstalledListJob {
    return Start-Job -ScriptBlock {
        try {
            [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
            $raw = winget.exe list --accept-source-agreements 2>$null
            if (-not $raw) { return @() }
            $lines = $raw -split "`r?`n"
            $sep = -1
            for ($i = 0; $i -lt $lines.Count; $i++) {
                if ($lines[$i] -match '^-{10,}') { $sep = $i; break }
            }
            if ($sep -le 0) { return @() }
            $hdr = $lines[$sep - 1]
            $m = [regex]::Match($hdr, '\bId\b', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
            $idCol = if ($m.Success) { $m.Index } else { $hdr.IndexOf('Id', [System.StringComparison]::OrdinalIgnoreCase) }
            if ($idCol -lt 0) { return @() }
            $skip = '^MSIX\\Microsoft\.VCLibs|^MSIX\\Microsoft\.UI\.Xaml|^Microsoft\.WindowsAppRuntime|^MSIX\\Microsoft\.Winget'
            $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
            $apps = New-Object 'System.Collections.Generic.List[object]'
            for ($i = $sep + 1; $i -lt $lines.Count; $i++) {
                $l = $lines[$i]
                if ([string]::IsNullOrWhiteSpace($l) -or $l.Length -le $idCol) { continue }
                $tokens = -split ($l.Substring($idCol).Trim())
                if ($tokens.Count -lt 1 -or $tokens[0] -match $skip -or -not $seen.Add($tokens[0])) { continue }
                $apps.Add([PSCustomObject]@{
                    Nombre  = $l.Substring(0, $idCol).Trim()
                    Id      = $tokens[0]
                    Version = if ($tokens.Count -ge 2) { $tokens[1] } else { '' }
                })
            }
            return @($apps | Sort-Object -Property Nombre)
        } catch { return @() }
    }
}

function Format-WingetArgValue {
    param([string]$Value)
    $escaped = ([string]$Value) -replace '"', '\"'
    if ($escaped.EndsWith('\')) { $escaped = "$escaped\" }
    return "`"$escaped`""
}

function Get-WingetArguments {
    param([string]$Mode, $App, [bool]$IsRetry = $false)
    $safeId = Format-WingetArgValue $App.Id
    $safeName = Format-WingetArgValue $App.Nombre
    switch ($Mode.ToLowerInvariant()) {
        "install" {
            $base = "install --id $safeId -e --silent --accept-source-agreements --accept-package-agreements"
            if ($IsRetry) { return $base }
            return "$base --include-unknown"
        }
        "upgrade" {
            $base = "upgrade --id $safeId -e --silent --accept-source-agreements --accept-package-agreements"
            if ($IsRetry) { return $base }
            return "$base --include-unknown"
        }
        "uninstall" {
            if ($IsRetry) { return "uninstall --name $safeName --silent --accept-source-agreements" }
            return "uninstall --id $safeId -e --silent --accept-source-agreements"
        }
        default { throw "Unsupported winget mode: $Mode" }
    }
}

function Start-WingetProcessAsync {
    param([string]$Arguments)
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "winget.exe"
    $psi.Arguments = $Arguments
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Hidden
    return [System.Diagnostics.Process]::Start($psi)
}

function Stop-ProcessTreeSafe {
    param($Process)
    if ($null -eq $Process) { return }
    try {
        if (-not $Process.HasExited) {
            $psi = New-Object System.Diagnostics.ProcessStartInfo
            $psi.FileName = "taskkill.exe"
            $psi.Arguments = "/PID $($Process.Id) /T /F"
            $psi.UseShellExecute = $false
            $psi.CreateNoWindow = $true
            $psi.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Hidden
            $killer = [System.Diagnostics.Process]::Start($psi)
            if ($killer) {
                try { [void]$killer.WaitForExit(1500) } finally { $killer.Dispose() }
            }
            if (-not $Process.HasExited) { $Process.Kill() }
        }
    } catch { }
}
