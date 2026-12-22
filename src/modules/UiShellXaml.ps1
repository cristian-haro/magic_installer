# ==============================================================================
# UiShellXaml.ps1 - Main WPF shell window builder and UI control map helper
# ==============================================================================

function New-MainWindow {
    $shellTemplate = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Magic Installer - Batch App Installer and Uninstaller"
        Height="840" Width="1060"
        MinHeight="640" MinWidth="880"
        WindowStartupLocation="CenterScreen"
        Background="#F8FAFC"
        FontFamily="Segoe UI">

    <Window.Resources>
        <Style TargetType="Button">
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd"
                                Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}"
                                BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="5"
                                Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" />
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Opacity" Value="0.88" />
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="Bd" Property="Opacity" Value="0.78" />
                            </Trigger>
                            <Trigger Property="IsEnabled" Value="False">
                                <Setter TargetName="Bd" Property="Opacity" Value="0.5" />
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>
    </Window.Resources>

    <Grid Margin="18">
        <Grid.RowDefinitions>
            <RowDefinition Height="Auto" />
            <RowDefinition Height="*" />
            <RowDefinition Height="Auto" />
        </Grid.RowDefinitions>

        <!-- Barra Superior Global -->
        <Border Grid.Row="0" Background="#0F172A" CornerRadius="8" Padding="18,14" Margin="0,0,0,12">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*" />
                    <ColumnDefinition Width="Auto" />
                </Grid.ColumnDefinitions>

                <StackPanel Grid.Column="0" VerticalAlignment="Center" Margin="0,0,12,0">
                    <TextBlock Text="Magic Installer" FontSize="20" FontWeight="Bold" Foreground="White" />
                    <TextBlock Name="TxtGlobalSubtitle" Text="Instalacion, actualizacion y desinstalacion desatendida por lotes." FontSize="13" Foreground="#94A3B8" Margin="0,3,0,0" TextTrimming="CharacterEllipsis" />
                </StackPanel>

                <Border Grid.Column="1" Background="#1E293B" CornerRadius="6" Padding="4" VerticalAlignment="Center">
                    <StackPanel Orientation="Horizontal">
                        <Button Name="BtnTabInstall" Content="Instalador" Padding="16,6" Background="#2563EB" Foreground="White" FontWeight="Bold" FontSize="12" BorderThickness="0" Cursor="Hand" />
                        <Button Name="BtnTabUpdates" Content="Actualizaciones" Padding="16,6" Margin="4,0,0,0" Background="Transparent" Foreground="#E2E8F0" FontWeight="SemiBold" FontSize="12" BorderThickness="0" Cursor="Hand" />
                        <Button Name="BtnTabUninstall" Content="Desinstalador por Lotes" Padding="16,6" Margin="4,0,0,0" Background="Transparent" Foreground="#E2E8F0" FontWeight="SemiBold" FontSize="12" BorderThickness="0" Cursor="Hand" />
                    </StackPanel>
                </Border>
            </Grid>
        </Border>

        <!-- Contenido Principal -->
        <Grid Grid.Row="1">
            <!--VIEW_SELECTION-->
            <!--VIEW_UPDATES-->
            <!--VIEW_UNINSTALL-->
            <!--VIEW_PROGRESS-->
        </Grid>

        <!-- Barra de Informacion de Hardware -->
        <Border Grid.Row="2" Background="#0F172A" CornerRadius="8" Padding="14,9" Margin="0,10,0,0">
            <Grid>
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="1.1*" />
                    <ColumnDefinition Width="1.3*" />
                    <ColumnDefinition Width="1.0*" />
                    <ColumnDefinition Width="1.1*" />
                </Grid.ColumnDefinitions>

                <StackPanel Grid.Column="0" Orientation="Horizontal" VerticalAlignment="Center">
                    <TextBlock Text="SO: " FontWeight="Bold" Foreground="#38BDF8" FontSize="11" />
                    <TextBlock Name="TxtSysOS" Text="Cargando..." Foreground="#94A3B8" FontSize="11" TextTrimming="CharacterEllipsis" />
                </StackPanel>

                <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center" Margin="6,0,0,0">
                    <TextBlock Text="CPU: " FontWeight="Bold" Foreground="#38BDF8" FontSize="11" />
                    <TextBlock Name="TxtSysCPU" Text="Cargando..." Foreground="#94A3B8" FontSize="11" TextTrimming="CharacterEllipsis" />
                </StackPanel>

                <StackPanel Grid.Column="2" Orientation="Horizontal" VerticalAlignment="Center" Margin="6,0,0,0">
                    <TextBlock Text="RAM: " FontWeight="Bold" Foreground="#38BDF8" FontSize="11" />
                    <TextBlock Name="TxtSysRAM" Text="Cargando..." Foreground="#94A3B8" FontSize="11" TextTrimming="CharacterEllipsis" />
                </StackPanel>

                <StackPanel Grid.Column="3" Orientation="Horizontal" VerticalAlignment="Center" Margin="6,0,0,0">
                    <TextBlock Text="Disco C: " FontWeight="Bold" Foreground="#38BDF8" FontSize="11" />
                    <TextBlock Name="TxtSysDisk" Text="Cargando..." Foreground="#94A3B8" FontSize="11" TextTrimming="CharacterEllipsis" />
                </StackPanel>
            </Grid>
        </Border>
    </Grid>
</Window>
'@

    $xaml = $shellTemplate.Replace("<!--VIEW_SELECTION-->", (Get-ViewSelectionXaml))
    $xaml = $xaml.Replace("<!--VIEW_UPDATES-->", (Get-ViewUpdatesXaml))
    $xaml = $xaml.Replace("<!--VIEW_UNINSTALL-->", (Get-ViewUninstallXaml))
    $xaml = $xaml.Replace("<!--VIEW_PROGRESS-->", (Get-ViewProgressXaml))

    $stringReader = [System.IO.StringReader]::new($xaml)
    $xmlReader = [System.Xml.XmlReader]::Create($stringReader)
    try {
        return [System.Windows.Markup.XamlReader]::Load($xmlReader)
    } finally {
        $xmlReader.Dispose()
        $stringReader.Dispose()
    }
}

function Get-WindowUiMap {
    param($Window)

    $controlNames = @(
        "BtnTabInstall", "BtnTabUpdates", "BtnTabUninstall", "TxtGlobalSubtitle",
        "ViewSelection", "ViewUpdates", "ViewUninstall", "ViewProgress",
        "TxtSysOS", "TxtSysCPU", "TxtSysRAM", "TxtSysDisk",
        "BannerUpdates", "TxtBannerTitle", "TxtBannerSubtitle",
        "BtnDismissBanner", "BtnReviewUpdates", "BtnUpdateSystem",
        "TxtSearch", "BtnDeselectAll", "BtnSelectAll", "CategoriesContainer",
        "TxtCounter", "BtnCancelar", "BtnInstalar",
        "TxtSearchUpdates", "BtnRefreshUpdates", "BtnDeselectAllUpdates",
        "BtnSelectAllUpdates", "PanelUpdatesLoading", "PanelUpdatesEmpty",
        "BtnRetryUpdatesEmpty", "ScrollUpdates", "UpdatesItemsContainer",
        "TxtCounterUpdates", "BtnCancelarUpdates", "BtnUpdateSelected",
        "TxtSearchUninstall", "BtnRefreshUninstall", "BtnDeselectAllUninstall",
        "BtnSelectAllUninstall", "PanelUninstallLoading", "ScrollUninstall",
        "UninstallItemsContainer", "TxtCounterUninstall", "BtnCancelarUninstall",
        "BtnDesinstalar",
        "TxtProgressTitle", "TxtProgressSubtitle", "MainProgressBar",
        "TxtProgressMetrics", "TxtElapsedTime", "TxtEtaTime",
        "ScrollProgress", "ProgressItemsContainer", "TxtCurrentStatus",
        "BtnPauseResume", "BtnCancelOperation", "BtnBackToMain", "BtnFinalizar"
    )

    $map = @{ Window = $Window }
    foreach ($name in $controlNames) {
        $map[$name] = $Window.FindName($name)
    }
    return $map
}
