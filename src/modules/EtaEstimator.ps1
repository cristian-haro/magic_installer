# ==============================================================================
# EtaEstimator.ps1 - Adaptive Duration & Progress Estimation Service
# ==============================================================================

function Get-EstimatedAppSeconds {
    param($App, [string]$Mode)

    $id = if ($App -and $App.Id) { [string]$App.Id } else { "" }
    $name = if ($App -and $App.Nombre) { [string]$App.Nombre } else { "" }
    $target = "$id $name"

    $heavyPattern = "AndroidStudio|DockerDesktop|Eclipse|Blender|LibreOffice|Acrobat|Steam|EpicGames|Teams|VisualStudioCode|Cursor|OBSStudio|GIMP"
    $lightPattern = "7zip|Everything|Notepad\+\+|CPU-Z|GPU-Z|Rufus|AutoHotkey|WinSCP|CrystalDiskInfo|TreeSize|KeePassXC|Bitwarden|Transmission|qBittorrent|WinRAR"

    $tier = if ($target -match $heavyPattern) { "heavy" }
            elseif ($target -match $lightPattern) { "light" }
            else { "default" }

    switch ($Mode.ToLowerInvariant()) {
        "upgrade" {
            if ($tier -eq "heavy") { return 65.0 }
            if ($tier -eq "light") { return 18.0 }
            return 32.0
        }
        "uninstall" {
            if ($tier -eq "heavy") { return 28.0 }
            if ($tier -eq "light") { return 12.0 }
            return 18.0
        }
        default {
            if ($tier -eq "heavy") { return 80.0 }
            if ($tier -eq "light") { return 20.0 }
            return 38.0
        }
    }
}

function Get-PreEstimateSeconds {
    param($Items, [string]$Mode)
    if (-not $Items) { return 0.0 }
    $total = 0.0
    foreach ($item in @($Items)) {
        $total += Get-EstimatedAppSeconds -App $item -Mode $Mode
    }
    return [double]$total
}

function Format-DurationText {
    param([double]$Seconds)
    if ($Seconds -lt 10) { return "< 10 s" }
    $total = [int][Math]::Round($Seconds)
    if ($total -lt 60) { return "$total s" }
    if ($total -lt 3600) {
        $m = [int][Math]::Floor($total / 60)
        $s = $total % 60
        if ($s -eq 0) { return "$m min" }
        return "$m min $s s"
    }
    $h = [int][Math]::Floor($total / 3600)
    $remMin = [int][Math]::Floor(($total % 3600) / 60)
    return "{0} h {1:D2} min" -f $h, $remMin
}

function Format-ClockDuration {
    param([double]$Seconds)
    $total = [int][Math]::Floor([Math]::Max(0.0, $Seconds))
    $h = [int][Math]::Floor($total / 3600)
    $m = [int][Math]::Floor(($total % 3600) / 60)
    $s = $total % 60
    if ($total -ge 3600) { return "{0:D2}:{1:D2}:{2:D2}" -f $h, $m, $s }
    return "{0:D2}:{1:D2}" -f $m, $s
}

function New-EtaTracker {
    param($Items, [string]$Mode)
    $list = New-Object 'System.Collections.Generic.List[double]'
    if ($Items) {
        foreach ($item in @($Items)) {
            $list.Add((Get-EstimatedAppSeconds -App $item -Mode $Mode))
        }
    }
    [double[]]$baselines = $list.ToArray()
    return [PSCustomObject]@{
        Mode                 = $Mode
        Baselines            = $baselines
        TotalCount           = $baselines.Count
        CompletedBaselineSum = 0.0
        CompletedActualSum   = 0.0
        CompletedCount       = 0
    }
}

function Update-EtaOnItemComplete {
    param($Tracker, [int]$Index, [double]$ActualSeconds)
    if ($null -eq $Tracker -or $Index -lt 0 -or $Index -ge $Tracker.TotalCount) { return }
    $Tracker.CompletedBaselineSum += [double]$Tracker.Baselines[$Index]
    $Tracker.CompletedActualSum += [Math]::Max(1.0, $ActualSeconds)
    $Tracker.CompletedCount++
}

function Get-EtaScaleFactor {
    param($Tracker)
    if ($null -eq $Tracker -or $Tracker.CompletedCount -le 0 -or $Tracker.CompletedBaselineSum -le 0) {
        return 1.0
    }
    $ratio = $Tracker.CompletedActualSum / $Tracker.CompletedBaselineSum
    return [Math]::Min(3.0, [Math]::Max(0.35, $ratio))
}

function Get-RemainingEtaSeconds {
    param($Tracker, [int]$CurrentIndex, [double]$CurrentElapsed)
    if ($null -eq $Tracker -or $CurrentIndex -lt 0 -or $CurrentIndex -ge $Tracker.TotalCount) { return 0.0 }
    $scale = Get-EtaScaleFactor -Tracker $Tracker
    $estCurrent = $Tracker.Baselines[$CurrentIndex] * $scale
    $activeRemaining = if ($CurrentElapsed -gt $estCurrent) {
        [Math]::Max(8.0, $CurrentElapsed * 0.25)
    } else {
        [Math]::Max(5.0, $estCurrent - $CurrentElapsed)
    }
    $remaining = $activeRemaining
    for ($j = $CurrentIndex + 1; $j -lt $Tracker.TotalCount; $j++) {
        $remaining += ($Tracker.Baselines[$j] * $scale)
    }
    return [double]$remaining
}

function Get-SmoothProgressValue {
    param($Tracker, [int]$CompletedCount, [int]$CurrentIndex, [double]$CurrentElapsed)
    if ($null -eq $Tracker -or $Tracker.TotalCount -le 0) { return 0.0 }
    if ($CompletedCount -ge $Tracker.TotalCount -or $CurrentIndex -ge $Tracker.TotalCount) {
        return [double]$Tracker.TotalCount
    }
    if ($CurrentIndex -lt 0) { return [double][Math]::Max(0, $CompletedCount) }
    $scale = Get-EtaScaleFactor -Tracker $Tracker
    $estCurrent = [Math]::Max(10.0, $Tracker.Baselines[$CurrentIndex] * $scale)
    $fraction = [Math]::Min(0.85, [Math]::Max(0.0, $CurrentElapsed / $estCurrent))
    return [Math]::Min([double]$Tracker.TotalCount, [double]$CompletedCount + $fraction)
}
