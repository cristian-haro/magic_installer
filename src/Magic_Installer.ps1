# ==============================================================================
# Magic Installer - Automated Batch Application Installer & Uninstaller
# ==============================================================================

# 1. Self-elevate to Administrator when running as standalone script
if ($PSCommandPath) {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        Start-Process powershell.exe -ArgumentList @("-NoProfile", "-WindowStyle", "Hidden", "-ExecutionPolicy", "Bypass", "-File", "`"$PSCommandPath`"") -Verb RunAs
        Exit
    }
}

# 2. Load WPF and Drawing assemblies
Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
Add-Type -AssemblyName System.Drawing

# 3. Load modular components when not pre-bundled
if (-not $Script:IsBundled) {
    $modulesDir = Join-Path $PSScriptRoot "modules"
    $moduleFiles = @(
        "Catalog.ps1", "EtaEstimator.ps1", "WindowIcon.ps1", "WingetService.ps1",
        "SystemInfoService.ps1", "UiSelectionXaml.ps1", "UiSecondaryXaml.ps1",
        "UiShellXaml.ps1", "ProgressRows.ps1", "BatchRunner.ps1",
        "InstallerView.ps1", "UpdatesView.ps1", "UninstallerView.ps1"
    )
    foreach ($moduleFile in $moduleFiles) {
        . (Join-Path $modulesDir $moduleFile)
    }
}

# 4. Initialize AppUserModelID, build main shell window, and apply icon
Initialize-AppUserModelId
$window = New-MainWindow
Apply-WindowTaskbarIcon -Window $window
$Script:Ui = Get-WindowUiMap -Window $window
$Script:ActiveMode = "Install"
$Script:SysInfoJob = $null
$Script:SysTimer = $null

function Set-ActiveModeTab {
    param([string]$Mode)

    if ($Script:BatchState -and $Script:BatchState.IsActive) { return }
    $Script:ActiveMode = $Mode

    $inactiveFg = ConvertTo-WpfBrush "#E2E8F0"
    foreach ($tab in @($Script:Ui.BtnTabInstall, $Script:Ui.BtnTabUpdates, $Script:Ui.BtnTabUninstall)) {
        $tab.Background = [System.Windows.Media.Brushes]::Transparent
        $tab.Foreground = $inactiveFg
        $tab.FontWeight = [System.Windows.FontWeights]::SemiBold
    }

    $Script:Ui.ViewSelection.Visibility = [System.Windows.Visibility]::Collapsed
    $Script:Ui.ViewUpdates.Visibility = [System.Windows.Visibility]::Collapsed
    $Script:Ui.ViewUninstall.Visibility = [System.Windows.Visibility]::Collapsed
    $Script:Ui.ViewProgress.Visibility = [System.Windows.Visibility]::Collapsed

    switch ($Mode) {
        "Updates" {
            $Script:Ui.BtnTabUpdates.Background = ConvertTo-WpfBrush "#059669"
            $Script:Ui.BtnTabUpdates.Foreground = [System.Windows.Media.Brushes]::White
            $Script:Ui.BtnTabUpdates.FontWeight = [System.Windows.FontWeights]::Bold
            $Script:Ui.TxtGlobalSubtitle.Text = "Revisa y selecciona las actualizaciones disponibles para tu equipo."
            $Script:Ui.ViewUpdates.Visibility = [System.Windows.Visibility]::Visible
            if ($Script:UpdatesNeedsRefresh) { Load-AvailableUpgradesAsync -Ui $Script:Ui }
        }
        "Uninstall" {
            $Script:Ui.BtnTabUninstall.Background = ConvertTo-WpfBrush "#DC2626"
            $Script:Ui.BtnTabUninstall.Foreground = [System.Windows.Media.Brushes]::White
            $Script:Ui.BtnTabUninstall.FontWeight = [System.Windows.FontWeights]::Bold
            $Script:Ui.TxtGlobalSubtitle.Text = "Selecciona las aplicaciones instaladas que deseas eliminar por lotes de tu equipo."
            $Script:Ui.ViewUninstall.Visibility = [System.Windows.Visibility]::Visible
            if (-not $Script:InstalledAppsLoaded) { Load-InstalledAppsAsync -Ui $Script:Ui }
        }
        default {
            $Script:ActiveMode = "Install"
            $Script:Ui.BtnTabInstall.Background = ConvertTo-WpfBrush "#2563EB"
            $Script:Ui.BtnTabInstall.Foreground = [System.Windows.Media.Brushes]::White
            $Script:Ui.BtnTabInstall.FontWeight = [System.Windows.FontWeights]::Bold
            $Script:Ui.TxtGlobalSubtitle.Text = "Selecciona las aplicaciones que deseas instalar de forma desatendida."
            $Script:Ui.ViewSelection.Visibility = [System.Windows.Visibility]::Visible
        }
    }
}

# 5. Wire top navigation tabs and initialize controllers
$Script:Ui.BtnTabInstall.Add_Click({ Set-ActiveModeTab -Mode "Install" })
$Script:Ui.BtnTabUpdates.Add_Click({ Set-ActiveModeTab -Mode "Updates" })
$Script:Ui.BtnTabUninstall.Add_Click({ Set-ActiveModeTab -Mode "Uninstall" })

Initialize-BatchRunner -Ui $Script:Ui `
    -OnReturnHome {
        $target = $Script:ActiveMode
        if ($target -eq "Install" -and $Script:UpdatesNeedsRefresh) { Load-AvailableUpgradesAsync -Ui $Script:Ui }
        Set-ActiveModeTab -Mode $target
    } `
    -OnBatchFinished {
        param($mode, $okCount)
        if ($mode -eq "Upgrade" -and $okCount -gt 0) { $Script:UpdatesNeedsRefresh = $true }
        if ($mode -eq "Uninstall" -and $okCount -gt 0) { $Script:InstalledAppsLoaded = $false }
    }

Initialize-InstallerView -Ui $Script:Ui -OnReviewUpdates { Set-ActiveModeTab -Mode "Updates" }
Initialize-UpdatesView -Ui $Script:Ui
Initialize-UninstallerView -Ui $Script:Ui
Set-ActiveModeTab -Mode "Install"

# 6. Start asynchronous background checks after first render
$window.Add_ContentRendered({
    Load-AvailableUpgradesAsync -Ui $Script:Ui

    $Script:SysInfoJob = Start-SystemInfoJob
    $Script:SysTimer = [System.Windows.Threading.DispatcherTimer]::new()
    $Script:SysTimer.Interval = [TimeSpan]::FromMilliseconds(500)
    $Script:SysTimer.Add_Tick({
        if ($Script:SysInfoJob -and @('Completed', 'Failed', 'Stopped') -contains $Script:SysInfoJob.State) {
            $Script:SysTimer.Stop(); $Script:SysTimer = $null
            $info = Receive-Job $Script:SysInfoJob -ErrorAction SilentlyContinue
            Remove-Job $Script:SysInfoJob -Force -ErrorAction SilentlyContinue
            $Script:SysInfoJob = $null
            if ($info) {
                $Script:Ui.TxtSysOS.Text = $info.OS
                $Script:Ui.TxtSysCPU.Text = $info.CPU
                $Script:Ui.TxtSysRAM.Text = $info.RAM
                $Script:Ui.TxtSysDisk.Text = $info.Disk
            }
        }
    })
    $Script:SysTimer.Start()
})

# 7. Shutdown guards and cleanup
$window.Add_Closing({
    param($sender, $e)
    if ($Script:BatchState -and $Script:BatchState.IsActive) {
        $wasTicking = ($Script:BatchState.TickTimer -and $Script:BatchState.TickTimer.IsEnabled)
        if ($wasTicking) { $Script:BatchState.TickTimer.Stop() }
        $choice = [System.Windows.MessageBox]::Show("Hay una operacion en curso. Deseas cancelarla y cerrar la aplicacion?", "Operacion en curso", [System.Windows.MessageBoxButton]::YesNo, [System.Windows.MessageBoxImage]::Warning)
        if ($choice -ne [System.Windows.MessageBoxResult]::Yes) {
            $e.Cancel = $true
            if ($wasTicking -and $Script:BatchState.IsActive -and $Script:BatchState.TickTimer) { $Script:BatchState.TickTimer.Start() }
        }
    }
})

$window.Add_Closed({
    foreach ($timer in @($Script:SysTimer, $Script:UpgradesTimer, $Script:ListTimer)) {
        if ($timer) { $timer.Stop() }
    }
    foreach ($job in @($Script:SysInfoJob, $Script:UpgradesJob, $Script:ListJob)) {
        if ($job) {
            Stop-Job $job -ErrorAction SilentlyContinue
            Remove-Job $job -Force -ErrorAction SilentlyContinue
        }
    }
    Stop-BatchForShutdown
})

$window.ShowDialog() | Out-Null
