# ==============================================================================
# UpdatesView.ps1 - Available System Updates View Controller
# ==============================================================================

$Script:AvailableUpgrades = @()
$Script:AllCheckBoxesUpdates = $null
$Script:AllRowsUpdates = $null
$Script:UpdatesNeedsRefresh = $false
$Script:UpgradesJob = $null
$Script:UpgradesTimer = $null

function Ensure-UpdatesCollections {
    if (-not $Script:AllCheckBoxesUpdates) {
        $Script:AllCheckBoxesUpdates = [System.Collections.Generic.List[System.Windows.Controls.CheckBox]]::new()
    }
    if (-not $Script:AllRowsUpdates) {
        $Script:AllRowsUpdates = [System.Collections.Generic.List[PSCustomObject]]::new()
    }
}

function Get-SelectedUpgradeItems {
    if (-not $Script:AllCheckBoxesUpdates) { return @() }
    $selected = [System.Collections.Generic.List[object]]::new()
    foreach ($cb in $Script:AllCheckBoxesUpdates) {
        if ($cb.IsChecked -eq $true -and $null -ne $cb.Tag) { $selected.Add($cb.Tag) }
    }
    return @($selected)
}

function Update-UpdatesCounter {
    if (-not $Script:Ui -or -not $Script:Ui.TxtCounterUpdates) { return }
    $selected = @(Get-SelectedUpgradeItems)
    $count = $selected.Count
    $total = @($Script:AvailableUpgrades).Count
    if ($count -eq 0) {
        $Script:Ui.TxtCounterUpdates.Text = "0 programas seleccionados para actualizar ($total disponibles)"
        return
    }
    $eta = Get-PreEstimateSeconds -Items $selected -Mode "Upgrade"
    $Script:Ui.TxtCounterUpdates.Text = "$count de $total seleccionados para actualizar  |  Tiempo estimado: ~$(Format-DurationText $eta)"
}

function New-UpgradeRowElement {
    param($App)

    $rowBorder = [System.Windows.Controls.Border]::new()
    $rowBorder.Background = [System.Windows.Media.Brushes]::White
    $rowBorder.BorderBrush = ConvertTo-WpfBrush "#E2E8F0"
    $rowBorder.BorderThickness = [System.Windows.Thickness]::new(1)
    $rowBorder.CornerRadius = [System.Windows.CornerRadius]::new(6)
    $rowBorder.Margin = [System.Windows.Thickness]::new(0, 0, 0, 6)
    $rowBorder.Padding = [System.Windows.Thickness]::new(12, 9, 12, 9)

    $cb = [System.Windows.Controls.CheckBox]::new()
    $cb.Tag = $App; $cb.Cursor = [System.Windows.Input.Cursors]::Hand
    $cb.VerticalAlignment = [System.Windows.VerticalAlignment]::Center

    $contentPanel = [System.Windows.Controls.StackPanel]::new()
    $contentPanel.Margin = [System.Windows.Thickness]::new(6, 0, 0, 0)
    $topLine = [System.Windows.Controls.StackPanel]::new()
    $topLine.Orientation = [System.Windows.Controls.Orientation]::Horizontal

    $nameText = [System.Windows.Controls.TextBlock]::new()
    $nameText.Text = $App.Nombre; $nameText.FontSize = 13
    $nameText.FontWeight = [System.Windows.FontWeights]::Bold
    $nameText.Foreground = ConvertTo-WpfBrush "#1E293B"
    $nameText.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
    $nameText.Margin = [System.Windows.Thickness]::new(0, 0, 10, 0)
    $topLine.Children.Add($nameText) | Out-Null

    $pill = [System.Windows.Controls.Border]::new()
    $pill.Background = ConvertTo-WpfBrush "#ECFDF5"; $pill.BorderBrush = ConvertTo-WpfBrush "#A7F3D0"
    $pill.BorderThickness = [System.Windows.Thickness]::new(1)
    $pill.CornerRadius = [System.Windows.CornerRadius]::new(4)
    $pill.Padding = [System.Windows.Thickness]::new(6, 1, 6, 1)
    $pill.VerticalAlignment = [System.Windows.VerticalAlignment]::Center

    $verText = [System.Windows.Controls.TextBlock]::new()
    $verText.Text = if ($App.Disponible) { "v$($App.Actual) -> v$($App.Disponible)" } else { "v$($App.Actual)" }
    $verText.FontSize = 11; $verText.FontWeight = [System.Windows.FontWeights]::SemiBold
    $verText.Foreground = ConvertTo-WpfBrush "#059669"
    $pill.Child = $verText
    $topLine.Children.Add($pill) | Out-Null

    $idText = [System.Windows.Controls.TextBlock]::new()
    $idText.Text = "ID: $($App.Id)"; $idText.FontSize = 11
    $idText.Foreground = ConvertTo-WpfBrush "#94A3B8"
    $idText.Margin = [System.Windows.Thickness]::new(0, 3, 0, 0)

    $contentPanel.Children.Add($topLine) | Out-Null
    $contentPanel.Children.Add($idText) | Out-Null
    $cb.Content = $contentPanel
    $cb.Add_Checked({ Update-UpdatesCounter }); $cb.Add_Unchecked({ Update-UpdatesCounter })
    $rowBorder.Child = $cb
    return [PSCustomObject]@{ Border = $rowBorder; CheckBox = $cb; App = $App }
}

function Render-AvailableUpgrades {
    param($Ui, [array]$Upgrades)

    $Script:AvailableUpgrades = @($Upgrades)
    $count = $Script:AvailableUpgrades.Count
    $Ui.BtnTabUpdates.Content = if ($count -gt 0) { "Actualizaciones ($count)" } else { "Actualizaciones" }

    if ($count -gt 0) {
        $noun = if ($count -eq 1) { "actualizacion disponible" } else { "actualizaciones disponibles" }
        $Ui.TxtBannerTitle.Text = "$count $noun en el sistema"
        $Ui.TxtBannerSubtitle.Text = "Revisa la lista para elegir cuales instalar o actualiza todas en lote."
        $Ui.BtnReviewUpdates.Content = "Ver y Seleccionar ($count)"
        $Ui.BtnUpdateSystem.Content = "Actualizar Todos ($count)"
        $Ui.BannerUpdates.Visibility = [System.Windows.Visibility]::Visible
    } else {
        $Ui.BannerUpdates.Visibility = [System.Windows.Visibility]::Collapsed
    }

    Ensure-UpdatesCollections
    $Ui.UpdatesItemsContainer.Children.Clear()
    $Script:AllCheckBoxesUpdates.Clear()
    $Script:AllRowsUpdates.Clear()

    if ($count -eq 0) {
        $Ui.PanelUpdatesEmpty.Visibility = [System.Windows.Visibility]::Visible
        $Ui.ScrollUpdates.Visibility = [System.Windows.Visibility]::Collapsed
    } else {
        $Ui.PanelUpdatesEmpty.Visibility = [System.Windows.Visibility]::Collapsed
        $Ui.ScrollUpdates.Visibility = [System.Windows.Visibility]::Visible
        foreach ($app in $Script:AvailableUpgrades) {
            $rowObj = New-UpgradeRowElement -App $app
            $Ui.UpdatesItemsContainer.Children.Add($rowObj.Border) | Out-Null
            $Script:AllCheckBoxesUpdates.Add($rowObj.CheckBox)
            $Script:AllRowsUpdates.Add($rowObj)
        }
    }
    Update-UpdatesCounter
}

function Stop-UpgradesPolling {
    if ($Script:UpgradesTimer) { $Script:UpgradesTimer.Stop(); $Script:UpgradesTimer = $null }
    if ($Script:UpgradesJob) { Stop-Job $Script:UpgradesJob -ErrorAction SilentlyContinue; Remove-Job $Script:UpgradesJob -Force -ErrorAction SilentlyContinue; $Script:UpgradesJob = $null }
}

function Load-AvailableUpgradesAsync {
    param($Ui)

    Stop-UpgradesPolling
    $Script:UpdatesNeedsRefresh = $false
    $Ui.PanelUpdatesLoading.Visibility = [System.Windows.Visibility]::Visible
    $Ui.PanelUpdatesEmpty.Visibility = [System.Windows.Visibility]::Collapsed
    $Ui.ScrollUpdates.Visibility = [System.Windows.Visibility]::Collapsed

    $Script:UpgradesJob = Start-WingetUpgradesJob
    $Script:UpgradesTimer = [System.Windows.Threading.DispatcherTimer]::new()
    $Script:UpgradesTimer.Interval = [TimeSpan]::FromMilliseconds(400)
    $Script:UpgradesTimer.Add_Tick({
        if ($Script:UpgradesJob -and @('Completed', 'Failed', 'Stopped') -contains $Script:UpgradesJob.State) {
            $Script:UpgradesTimer.Stop(); $Script:UpgradesTimer = $null
            $results = @(Receive-Job $Script:UpgradesJob -ErrorAction SilentlyContinue)
            Remove-Job $Script:UpgradesJob -Force -ErrorAction SilentlyContinue; $Script:UpgradesJob = $null
            $Script:Ui.PanelUpdatesLoading.Visibility = [System.Windows.Visibility]::Collapsed
            Render-AvailableUpgrades -Ui $Script:Ui -Upgrades $results
        }
    })
    $Script:UpgradesTimer.Start()
}

function Initialize-UpdatesView {
    param($Ui)

    $Script:Ui = $Ui
    Ensure-UpdatesCollections
    $Script:Ui.TxtSearchUpdates.Add_TextChanged({
        $query = $Script:Ui.TxtSearchUpdates.Text.Trim().ToLower()
        foreach ($item in $Script:AllRowsUpdates) {
            $app = $item.App
            $match = ($query -eq "") -or $app.Nombre.ToLower().Contains($query) -or $app.Id.ToLower().Contains($query) -or
                ([string]$app.Actual).ToLower().Contains($query) -or ([string]$app.Disponible).ToLower().Contains($query)
            $item.Border.Visibility = if ($match) { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed }
        }
    })
    $Script:Ui.BtnSelectAllUpdates.Add_Click({
        foreach ($item in $Script:AllRowsUpdates) { if ($item.Border.Visibility -eq [System.Windows.Visibility]::Visible) { $item.CheckBox.IsChecked = $true } }
        Update-UpdatesCounter
    })
    $Script:Ui.BtnDeselectAllUpdates.Add_Click({ foreach ($cb in $Script:AllCheckBoxesUpdates) { $cb.IsChecked = $false }; Update-UpdatesCounter })
    $Script:Ui.BtnRefreshUpdates.Add_Click({ Load-AvailableUpgradesAsync -Ui $Script:Ui })
    $Script:Ui.BtnRetryUpdatesEmpty.Add_Click({ Load-AvailableUpgradesAsync -Ui $Script:Ui })
    $Script:Ui.BtnCancelarUpdates.Add_Click({ $Script:Ui.Window.Close() })
    $Script:Ui.BtnUpdateSelected.Add_Click({
        $selected = @(Get-SelectedUpgradeItems)
        if ($selected.Count -eq 0) {
            [System.Windows.MessageBox]::Show("Por favor, selecciona al menos un programa para actualizar.", "Sin seleccion", [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Warning) | Out-Null
            return
        }
        Start-BatchOperation -Ui $Script:Ui -Mode "Upgrade" -Items $selected
    })
    Update-UpdatesCounter
}
