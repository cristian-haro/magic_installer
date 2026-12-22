# ==============================================================================
# SystemInfoService.ps1 - Asynchronous Hardware and OS Information Job
# ==============================================================================

function Start-SystemInfoJob {
    return Start-Job -ScriptBlock {
        try {
            $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
            $cpu = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
            $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
            $drive = Get-PSDrive C -ErrorAction SilentlyContinue

            $osName = if ($os) { $os.Caption -replace 'Microsoft ', '' } else { 'Windows' }
            $cpuName = if ($cpu) { ($cpu.Name -replace '\(R\)|\(TM\)|\s+Processor', '').Trim() } else { 'CPU' }

            $totalRam = if ($cs) { [Math]::Round($cs.TotalPhysicalMemory / 1GB, 1) } else { 0 }
            $freeRam = if ($os) { [Math]::Round($os.FreePhysicalMemory / 1024 / 1024, 1) } else { 0 }
            $usedRam = [Math]::Round($totalRam - $freeRam, 1)

            $freeDisk = if ($drive) { [Math]::Round($drive.Free / 1GB, 1) } else { 0 }
            $totalDisk = if ($drive) { [Math]::Round(($drive.Used + $drive.Free) / 1GB, 1) } else { 0 }

            return [PSCustomObject]@{
                OS   = $osName
                CPU  = $cpuName
                RAM  = "$usedRam GB / $totalRam GB"
                Disk = "$freeDisk GB libres de $totalDisk GB"
            }
        } catch {
            return $null
        }
    }
}
