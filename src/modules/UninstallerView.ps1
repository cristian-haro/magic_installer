# ==============================================================================
# UninstallerView.ps1 - Bulk Installed Programs Uninstaller View Controller
# ==============================================================================

$Script:InstalledAppsLoaded = $false
$Script:AllCheckBoxesUninstall = $null
$Script:AllRowsUninstall = $null
$Script:ListJob = $null
$Script:ListTimer = $null

function Ensure-UninstallCollections {
    if (-not $Script:AllCheckBoxesUninstall) {
        $Script:AllCheckBoxesUninstall = [System.Collections.Generic.List[System.Windows.Controls.CheckBox]]::new()
    }
    if (-not $Script:AllRowsUninstall) {
        $Script:AllRowsUninstall = [System.Collections.Generic.List[PSCustomObject]]::new()
    }
}

function Get-SelectedUninstallItems {
    if (-not $Script:AllCheckBoxesUninstall) { return @() }
    $selected = [System.Collections.Generic.List[object]]::new()
    foreach ($cb in $Script:AllCheckBoxesUninstall) {
        if ($cb.IsChecked -eq $true -and $null -ne $cb.Tag) { $selected.Add($cb.Tag) }
    }
    return @($selected)
}

function Update-UninstallCounter {
    if (-not $Script:Ui -or -not $Script:Ui.TxtCounterUninstall) { return }
    $selected = @(Get-SelectedUninstallItems)
    $count = $selected.Count
    if ($count -eq 0) {
        $Script:Ui.TxtCounterUninstall.Text = "0 aplicaciones seleccionadas para desinstalar"
        return
    }
    $label = if ($count -eq 1) { "1 aplicacion seleccionada para desinstalar" } else { "$count aplicaciones seleccionadas para desinstalar" }
    $eta = Get-PreEstimateSeconds -Items $selected -Mode "Uninstall"
    $Script:Ui.TxtCounterUninstall.Text = "$label  |  Tiempo estimado: ~$(Format-DurationText $eta)"
}

function New-UninstallRowElement {
    param($App)

    $rowBorder = [System.Windows.Controls.Border]::new()
    $rowBorder.Background = [System.Windows.Media.Brushes]::White
    $rowBorder.BorderBrush = ConvertTo-WpfBrush "#E2E8F0"
    $rowBorder.BorderThickness = [System.Windows.Thickness]::new(1)
    $rowBorder.CornerRadius = [System.Windows.CornerRadius]::new(6)
    $rowBorder.Margin = [System.Windows.Thickness]::new(4)
    $rowBorder.Padding = [System.Windows.Thickness]::new(10, 8, 10, 8)

    $cb = [System.Windows.Controls.CheckBox]::new()
    $cb.Tag = $App
    $cb.Cursor = [System.Windows.Input.Cursors]::Hand
    $cb.VerticalAlignment = [System.Windows.VerticalAlignment]::Center

    $cbPanel = [System.Windows.Controls.StackPanel]::new()
    $cbPanel.Margin = [System.Windows.Thickness]::new(4, 0, 0, 0)

    $nameText = [System.Windows.Controls.TextBlock]::new()
    $nameText.Text = $App.Nombre
    $nameText.FontWeight = [System.Windows.FontWeights]::SemiBold
    $nameText.FontSize = 13
    $nameText.Foreground = ConvertTo-WpfBrush "#1E293B"
    $cbPanel.Children.Add($nameText) | Out-Null

    $subInfoPanel = [System.Windows.Controls.StackPanel]::new()
    $subInfoPanel.Orientation = [System.Windows.Controls.Orientation]::Horizontal
    $subInfoPanel.Margin = [System.Windows.Thickness]::new(0, 2, 0, 0)

    if ($App.Version) {
        $verBadge = [System.Windows.Controls.TextBlock]::new()
        $verBadge.Text = "v$($App.Version)  "
        $verBadge.FontSize = 11
        $verBadge.FontWeight = [System.Windows.FontWeights]::Medium
        $verBadge.Foreground = ConvertTo-WpfBrush "#059669"
        $subInfoPanel.Children.Add($verBadge) | Out-Null
    }

    $idText = [System.Windows.Controls.TextBlock]::new()
    $idText.Text = "ID: $($App.Id)"
    $idText.FontSize = 11
    $idText.Foreground = ConvertTo-WpfBrush "#94A3B8"
    $subInfoPanel.Children.Add($idText) | Out-Null

    $cbPanel.Children.Add($subInfoPanel) | Out-Null
    $cb.Content = $cbPanel
    $cb.Add_Checked({ Update-UninstallCounter })
    $cb.Add_Unchecked({ Update-UninstallCounter })
    $rowBorder.Child = $cb

    return [PSCustomObject]@{ Border = $rowBorder; CheckBox = $cb; App = $App }
}

function Stop-UninstallPolling {
    if ($Script:ListTimer) { $Script:ListTimer.Stop(); $Script:ListTimer = $null }
    if ($Script:ListJob) {
        Stop-Job $Script:ListJob -ErrorAction SilentlyContinue
        Remove-Job $Script:ListJob -Force -ErrorAction SilentlyContinue
        $Script:ListJob = $null
    }
}

function Load-InstalledAppsAsync {
    param($Ui)

    Stop-UninstallPolling
    Ensure-UninstallCollections
    $Ui.PanelUninstallLoading.Visibility = [System.Windows.Visibility]::Visible
    $Ui.ScrollUninstall.Visibility = [System.Windows.Visibility]::Collapsed
    $Ui.UninstallItemsContainer.Children.Clear()
    $Script:AllCheckBoxesUninstall.Clear()
    $Script:AllRowsUninstall.Clear()
    Update-UninstallCounter

    $Script:ListJob = Start-WingetInstalledListJob
    $Script:ListTimer = [System.Windows.Threading.DispatcherTimer]::new()
    $Script:ListTimer.Interval = [TimeSpan]::FromMilliseconds(400)
    $Script:ListTimer.Add_Tick({
        if ($Script:ListJob -and @('Completed', 'Failed', 'Stopped') -contains $Script:ListJob.State) {
            $Script:ListTimer.Stop(); $Script:ListTimer = $null
            $results = @(Receive-Job $Script:ListJob -ErrorAction SilentlyContinue)
            Remove-Job $Script:ListJob -Force -ErrorAction SilentlyContinue
            $Script:ListJob = $null
            $Script:Ui.PanelUninstallLoading.Visibility = [System.Windows.Visibility]::Collapsed
            $Script:Ui.ScrollUninstall.Visibility = [System.Windows.Visibility]::Visible
            foreach ($app in $results) {
                $rowObj = New-UninstallRowElement -App $app
                $Script:Ui.UninstallItemsContainer.Children.Add($rowObj.Border) | Out-Null
                $Script:AllCheckBoxesUninstall.Add($rowObj.CheckBox)
                $Script:AllRowsUninstall.Add($rowObj)
            }
            $Script:InstalledAppsLoaded = $true
        }
    })
    $Script:ListTimer.Start()
}

function Initialize-UninstallerView {
    param($Ui)

    $Script:Ui = $Ui
    Ensure-UninstallCollections
    $Script:Ui.TxtSearchUninstall.Add_TextChanged({
        $query = $Script:Ui.TxtSearchUninstall.Text.Trim().ToLower()
        foreach ($item in $Script:AllRowsUninstall) {
            $app = $item.App
            $match = ($query -eq "") -or $app.Nombre.ToLower().Contains($query) -or
                $app.Id.ToLower().Contains($query) -or ([string]$app.Version).ToLower().Contains($query)
            $item.Border.Visibility = if ($match) { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed }
        }
    })
    $Script:Ui.BtnSelectAllUninstall.Add_Click({
        foreach ($item in $Script:AllRowsUninstall) {
            if ($item.Border.Visibility -eq [System.Windows.Visibility]::Visible) { $item.CheckBox.IsChecked = $true }
        }
        Update-UninstallCounter
    })
    $Script:Ui.BtnDeselectAllUninstall.Add_Click({
        foreach ($cb in $Script:AllCheckBoxesUninstall) { $cb.IsChecked = $false }
        Update-UninstallCounter
    })
    $Script:Ui.BtnRefreshUninstall.Add_Click({ Load-InstalledAppsAsync -Ui $Script:Ui })
    $Script:Ui.BtnCancelarUninstall.Add_Click({ $Script:Ui.Window.Close() })
    $Script:Ui.BtnDesinstalar.Add_Click({
        $selected = @(Get-SelectedUninstallItems)
        if ($selected.Count -eq 0) {
            [System.Windows.MessageBox]::Show("Por favor, selecciona al menos una aplicacion para desinstalar.", "Sin seleccion", [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Warning) | Out-Null
            return
        }
        $msg = "Vas a desinstalar $($selected.Count) programa(s) de forma desatendida.`nEsta accion no se puede deshacer. Deseas continuar?"
        $confirm = [System.Windows.MessageBox]::Show($msg, "Confirmar desinstalacion por lotes", [System.Windows.MessageBoxButton]::YesNo, [System.Windows.MessageBoxImage]::Warning)
        if ($confirm -ne [System.Windows.MessageBoxResult]::Yes) { return }
        Start-BatchOperation -Ui $Script:Ui -Mode "Uninstall" -Items $selected
    })
    Update-UninstallCounter
}
