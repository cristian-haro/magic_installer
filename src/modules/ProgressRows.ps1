# ==============================================================================
# ProgressRows.ps1 - Dynamic progress row controls and visual state updates
# ==============================================================================

$script:ProgressBrushConverter = $null

function ConvertTo-WpfBrush {
    param([string]$HexColor)
    if (-not $script:ProgressBrushConverter) {
        $script:ProgressBrushConverter = [System.Windows.Media.BrushConverter]::new()
    }
    return $script:ProgressBrushConverter.ConvertFromString($HexColor)
}

function New-ProgressRowControl {
    param(
        $App,
        [string]$Mode = "Install"
    )

    $row = [System.Windows.Controls.Border]::new()
    $row.Background = ConvertTo-WpfBrush "#F8FAFC"
    $row.BorderBrush = ConvertTo-WpfBrush "#E2E8F0"
    $row.BorderThickness = [System.Windows.Thickness]::new(1)
    $row.CornerRadius = [System.Windows.CornerRadius]::new(6)
    $row.Padding = [System.Windows.Thickness]::new(12, 10, 12, 10)
    $row.Margin = [System.Windows.Thickness]::new(0, 0, 0, 6)

    $gridRow = [System.Windows.Controls.Grid]::new()
    $col1 = [System.Windows.Controls.ColumnDefinition]::new()
    $col1.Width = [System.Windows.GridLength]::new(1, [System.Windows.GridUnitType]::Star)
    $col2 = [System.Windows.Controls.ColumnDefinition]::new()
    $col2.Width = [System.Windows.GridLength]::Auto
    $gridRow.ColumnDefinitions.Add($col1)
    $gridRow.ColumnDefinitions.Add($col2)

    $titlePanel = [System.Windows.Controls.StackPanel]::new()
    $titlePanel.Orientation = [System.Windows.Controls.Orientation]::Horizontal
    $titlePanel.VerticalAlignment = [System.Windows.VerticalAlignment]::Center

    $appName = [System.Windows.Controls.TextBlock]::new()
    $appName.Text = $App.Nombre
    $appName.FontWeight = [System.Windows.FontWeights]::SemiBold
    $appName.FontSize = 13
    $appName.Foreground = ConvertTo-WpfBrush "#1E293B"
    $titlePanel.Children.Add($appName) | Out-Null

    if ($Mode -eq "Upgrade" -and $App.Actual) {
        $verText = [System.Windows.Controls.TextBlock]::new()
        $verText.Text = "  ($($App.Actual) -> $($App.Disponible))"
        $verText.FontSize = 11
        $verText.Foreground = ConvertTo-WpfBrush "#64748B"
        $verText.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
        $titlePanel.Children.Add($verText) | Out-Null
    }

    [System.Windows.Controls.Grid]::SetColumn($titlePanel, 0)
    $gridRow.Children.Add($titlePanel) | Out-Null

    $appStatus = [System.Windows.Controls.TextBlock]::new()
    $appStatus.Text = "En espera..."
    $appStatus.FontWeight = [System.Windows.FontWeights]::Medium
    $appStatus.FontSize = 12
    $appStatus.Foreground = ConvertTo-WpfBrush "#94A3B8"
    $appStatus.VerticalAlignment = [System.Windows.VerticalAlignment]::Center
    [System.Windows.Controls.Grid]::SetColumn($appStatus, 1)
    $gridRow.Children.Add($appStatus) | Out-Null

    $row.Child = $gridRow

    return @{
        Row    = $row
        Status = $appStatus
        App    = $App
    }
}

function Set-ProgressRowState {
    param(
        $RowEntry,
        [string]$State,
        [string]$Detail = ""
    )

    if (-not $RowEntry -or -not $RowEntry.Row -or -not $RowEntry.Status) { return }

    $palette = switch ($State) {
        "Active"    { @{ Text = "Procesando..."; Fg = "#2563EB"; Bg = "#EFF6FF"; Bd = "#BFDBFE" } }
        "Success"   { @{ Text = "Completado";    Fg = "#16A34A"; Bg = "#F0FDF4"; Bd = "#BBF7D0" } }
        "Failed"    { @{ Text = "Error";         Fg = "#DC2626"; Bg = "#FEF2F2"; Bd = "#FECACA" } }
        "Paused"    { @{ Text = "Pausado";       Fg = "#D97706"; Bg = "#FFFBEB"; Bd = "#FDE68A" } }
        "Cancelled" { @{ Text = "Cancelado";     Fg = "#64748B"; Bg = "#F1F5F9"; Bd = "#CBD5E1" } }
        "Skipped"   { @{ Text = "Omitido";       Fg = "#475569"; Bg = "#F8FAFC"; Bd = "#CBD5E1" } }
        default     { @{ Text = "En espera...";  Fg = "#94A3B8"; Bg = "#F8FAFC"; Bd = "#E2E8F0" } }
    }

    $RowEntry.Status.Text = if ($Detail) { $Detail } else { $palette.Text }
    $RowEntry.Status.Foreground = ConvertTo-WpfBrush $palette.Fg
    $RowEntry.Row.Background = ConvertTo-WpfBrush $palette.Bg
    $RowEntry.Row.BorderBrush = ConvertTo-WpfBrush $palette.Bd
}
