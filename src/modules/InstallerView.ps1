# ==============================================================================
# InstallerView.ps1 - Catalog Installer View Controller
# ==============================================================================

$Script:AllCheckBoxesInstall = $null
$Script:AllCardsInstall = $null
$Script:OnReviewUpdates = $null

function Get-SelectedInstallItems {
    if (-not $Script:AllCheckBoxesInstall) { return @() }
    $selected = [System.Collections.Generic.List[object]]::new()
    foreach ($cb in $Script:AllCheckBoxesInstall) {
        if ($cb.IsChecked -eq $true -and $null -ne $cb.Tag) { $selected.Add($cb.Tag) }
    }
    return @($selected)
}

function Update-InstallCounter {
    if (-not $Script:Ui -or -not $Script:Ui.TxtCounter) { return }
    $selected = @(Get-SelectedInstallItems)
    $count = $selected.Count
    if ($count -eq 0) {
        $Script:Ui.TxtCounter.Text = "0 aplicaciones seleccionadas"
        return
    }
    $label = if ($count -eq 1) { "1 aplicacion seleccionada" } else { "$count aplicaciones seleccionadas" }
    $eta = Get-PreEstimateSeconds -Items $selected -Mode "Install"
    $Script:Ui.TxtCounter.Text = "$label  |  Tiempo estimado: ~$(Format-DurationText $eta)"
}

function New-InstallAppCheckBox {
    param($App, [string[]]$InstalledRegistry)

    $cb = [System.Windows.Controls.CheckBox]::new()
    $cb.Margin = [System.Windows.Thickness]::new(2, 3, 2, 3)
    $cb.Tag = $App
    $cb.Cursor = [System.Windows.Input.Cursors]::Hand

    $cbPanel = [System.Windows.Controls.StackPanel]::new()
    $cbPanel.Orientation = [System.Windows.Controls.Orientation]::Horizontal

    $nameText = [System.Windows.Controls.TextBlock]::new()
    $nameText.Text = $App.Nombre
    $nameText.FontWeight = [System.Windows.FontWeights]::SemiBold
    $nameText.Foreground = ConvertTo-WpfBrush "#1E293B"
    $nameText.Margin = [System.Windows.Thickness]::new(4, 0, 6, 0)
    $cbPanel.Children.Add($nameText) | Out-Null

    if (Test-IsAppInstalled -AppName $App.Nombre -AppId $App.Id -InstalledRegistry $InstalledRegistry) {
        $badgeText = [System.Windows.Controls.TextBlock]::new()
        $badgeText.Text = "[Instalado]"
        $badgeText.FontSize = 10
        $badgeText.FontWeight = [System.Windows.FontWeights]::Bold
        $badgeText.Foreground = ConvertTo-WpfBrush "#059669"
        $badgeText.Margin = [System.Windows.Thickness]::new(0, 0, 6, 0)
        $badgeText.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $cbPanel.Children.Add($badgeText) | Out-Null
    }

    $descText = [System.Windows.Controls.TextBlock]::new()
    $descText.Text = "($($App.Descripcion))"
    $descText.FontSize = 11
    $descText.Foreground = ConvertTo-WpfBrush "#64748B"
    $descText.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
    $cbPanel.Children.Add($descText) | Out-Null

    $cb.Content = $cbPanel
    $cb.Add_Checked({ Update-InstallCounter })
    $cb.Add_Unchecked({ Update-InstallCounter })
    return $cb
}

function Initialize-InstallerView {
    param($Ui, [scriptblock]$OnReviewUpdates)

    $Script:Ui = $Ui
    $Script:OnReviewUpdates = $OnReviewUpdates
    if (-not $Script:AllCheckBoxesInstall) {
        $Script:AllCheckBoxesInstall = [System.Collections.Generic.List[System.Windows.Controls.CheckBox]]::new()
    } else {
        $Script:AllCheckBoxesInstall.Clear()
    }
    if (-not $Script:AllCardsInstall) {
        $Script:AllCardsInstall = [System.Collections.Generic.List[PSCustomObject]]::new()
    } else {
        $Script:AllCardsInstall.Clear()
    }
    $Script:Ui.CategoriesContainer.Children.Clear()

    $installedRegistry = Get-InstalledProgramsRegistry
    foreach ($group in ($Script:AppCatalog | Group-Object Categoria)) {
        $card = [System.Windows.Controls.Border]::new()
        $card.Background = [System.Windows.Media.Brushes]::White
        $card.BorderBrush = ConvertTo-WpfBrush "#E2E8F0"
        $card.BorderThickness = [System.Windows.Thickness]::new(1)
        $card.CornerRadius = [System.Windows.CornerRadius]::new(6)
        $card.Margin = [System.Windows.Thickness]::new(5)
        $card.Padding = [System.Windows.Thickness]::new(12, 10, 12, 10)

        $stack = [System.Windows.Controls.StackPanel]::new()
        $header = [System.Windows.Controls.TextBlock]::new()
        $header.Text = $group.Name
        $header.FontWeight = [System.Windows.FontWeights]::Bold
        $header.FontSize = 14
        $header.Foreground = ConvertTo-WpfBrush "#0F172A"
        $header.Margin = [System.Windows.Thickness]::new(0, 0, 0, 8)
        $stack.Children.Add($header) | Out-Null

        $sep = [System.Windows.Controls.Separator]::new()
        $sep.Margin = [System.Windows.Thickness]::new(0, 0, 0, 6)
        $sep.Background = ConvertTo-WpfBrush "#F1F5F9"
        $stack.Children.Add($sep) | Out-Null

        $cardCheckboxes = [System.Collections.Generic.List[System.Windows.Controls.CheckBox]]::new()
        foreach ($app in $group.Group) {
            $cb = New-InstallAppCheckBox -App $app -InstalledRegistry $installedRegistry
            $Script:AllCheckBoxesInstall.Add($cb)
            $cardCheckboxes.Add($cb)
            $stack.Children.Add($cb) | Out-Null
        }

        $card.Child = $stack
        $Script:Ui.CategoriesContainer.Children.Add($card) | Out-Null
        $Script:AllCardsInstall.Add([PSCustomObject]@{ Card = $card; Checkboxes = $cardCheckboxes; Categoria = $group.Name })
    }

    $Script:Ui.TxtSearch.Add_TextChanged({
        $query = $Script:Ui.TxtSearch.Text.Trim().ToLower()
        foreach ($cardObj in $Script:AllCardsInstall) {
            $visibleCount = 0
            $catMatch = $cardObj.Categoria.ToLower().Contains($query)
            foreach ($cb in $cardObj.Checkboxes) {
                $app = $cb.Tag
                $match = ($query -eq "") -or $catMatch -or $app.Nombre.ToLower().Contains($query) -or
                    $app.Descripcion.ToLower().Contains($query) -or $app.Keywords.ToLower().Contains($query)
                $cb.Visibility = if ($match) { $visibleCount++; [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed }
            }
            $cardObj.Card.Visibility = if ($visibleCount -gt 0) { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed }
        }
    })

    $Script:Ui.BtnSelectAll.Add_Click({
        foreach ($cb in $Script:AllCheckBoxesInstall) {
            if ($cb.Visibility -eq [System.Windows.Visibility]::Visible) { $cb.IsChecked = $true }
        }
        Update-InstallCounter
    })
    $Script:Ui.BtnDeselectAll.Add_Click({
        foreach ($cb in $Script:AllCheckBoxesInstall) { $cb.IsChecked = $false }
        Update-InstallCounter
    })
    $Script:Ui.BtnDismissBanner.Add_Click({ $Script:Ui.BannerUpdates.Visibility = [System.Windows.Visibility]::Collapsed })
    $Script:Ui.BtnReviewUpdates.Add_Click({ if ($Script:OnReviewUpdates) { & $Script:OnReviewUpdates } })
    $Script:Ui.BtnUpdateSystem.Add_Click({
        if ($Script:AvailableUpgrades -and @($Script:AvailableUpgrades).Count -gt 0) {
            Start-BatchOperation -Ui $Script:Ui -Mode "Upgrade" -Items @($Script:AvailableUpgrades)
        }
    })
    $Script:Ui.BtnCancelar.Add_Click({ $Script:Ui.Window.Close() })
    $Script:Ui.BtnInstalar.Add_Click({
        $selected = @(Get-SelectedInstallItems)
        if ($selected.Count -eq 0) {
            [System.Windows.MessageBox]::Show("Por favor, selecciona al menos una aplicacion para instalar.", "Sin seleccion", [System.Windows.MessageBoxButton]::OK, [System.Windows.MessageBoxImage]::Warning) | Out-Null
            return
        }
        Start-BatchOperation -Ui $Script:Ui -Mode "Install" -Items $selected
    })
    Update-InstallCounter
}
