# ==============================================================================
# UiSecondaryXaml.ps1 - WPF XAML definitions for Uninstaller and Progress views
# ==============================================================================

function Get-ViewUninstallXaml {
    return @'
<Grid Name="ViewUninstall" Visibility="Collapsed">
    <Grid.RowDefinitions>
        <RowDefinition Height="Auto" />
        <RowDefinition Height="*" />
        <RowDefinition Height="Auto" />
    </Grid.RowDefinitions>

    <!-- Barra de Busqueda y Acciones del Desinstalador -->
    <Border Grid.Row="0" Background="White" CornerRadius="8" Padding="14,10" Margin="0,0,0,12" BorderBrush="#E2E8F0" BorderThickness="1">
        <Grid>
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*" />
                <ColumnDefinition Width="Auto" />
            </Grid.ColumnDefinitions>

            <StackPanel Grid.Column="0" Orientation="Horizontal" VerticalAlignment="Center">
                <TextBlock Text="Buscar programa instalado: " Foreground="#475569" FontWeight="Medium" VerticalAlignment="Center" Margin="0,0,8,0" FontSize="13" />
                <Border Background="#F8FAFC" CornerRadius="6" Padding="8,4" BorderBrush="#CBD5E1" BorderThickness="1">
                    <TextBox Name="TxtSearchUninstall" Width="240" Background="Transparent" Foreground="#1E293B" BorderThickness="0" FontSize="12" VerticalAlignment="Center" />
                </Border>
            </StackPanel>

            <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
                <Button Name="BtnRefreshUninstall" Content="Recargar Lista" Padding="12,6" Margin="0,0,8,0" Background="#F1F5F9" Foreground="#475569" BorderThickness="1" BorderBrush="#E2E8F0" Cursor="Hand" />
                <Button Name="BtnDeselectAllUninstall" Content="Deseleccionar Todo" Padding="12,6" Margin="0,0,8,0" Background="#F1F5F9" Foreground="#475569" BorderThickness="1" BorderBrush="#E2E8F0" Cursor="Hand" />
                <Button Name="BtnSelectAllUninstall" Content="Seleccionar Todo" Padding="12,6" Background="#F1F5F9" Foreground="#475569" BorderThickness="1" BorderBrush="#E2E8F0" Cursor="Hand" />
            </StackPanel>
        </Grid>
    </Border>

    <!-- Lista de Programas Instalados -->
    <Border Grid.Row="1" Background="White" CornerRadius="8" BorderBrush="#E2E8F0" BorderThickness="1" Padding="10">
        <Grid>
            <StackPanel Name="PanelUninstallLoading" VerticalAlignment="Center" HorizontalAlignment="Center" Visibility="Visible">
                <TextBlock Text="Escaneando programas instalados en el equipo..." FontSize="14" FontWeight="SemiBold" Foreground="#64748B" HorizontalAlignment="Center" Margin="0,0,0,6" />
                <TextBlock Text="Por favor, espera unos segundos mientras Winget consulta el sistema." FontSize="12" Foreground="#94A3B8" HorizontalAlignment="Center" />
            </StackPanel>

            <ScrollViewer Name="ScrollUninstall" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" CanContentScroll="False" PanningMode="VerticalOnly" Visibility="Collapsed">
                <WrapPanel Name="UninstallItemsContainer" Orientation="Horizontal" ItemWidth="490" />
            </ScrollViewer>
        </Grid>
    </Border>

    <!-- Pie de Pagina del Desinstalador -->
    <Border Grid.Row="2" Background="White" CornerRadius="8" Padding="16,14" Margin="0,12,0,0" BorderBrush="#E2E8F0" BorderThickness="1">
        <Grid>
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*" />
                <ColumnDefinition Width="Auto" />
            </Grid.ColumnDefinitions>

            <TextBlock Name="TxtCounterUninstall" Grid.Column="0" Text="0 aplicaciones seleccionadas para desinstalar" VerticalAlignment="Center" FontWeight="SemiBold" Foreground="#334155" FontSize="14" />

            <StackPanel Grid.Column="1" Orientation="Horizontal">
                <Button Name="BtnCancelarUninstall" Content="Salir" Padding="18,8" Margin="0,0,10,0" Background="#F1F5F9" Foreground="#475569" FontWeight="SemiBold" BorderThickness="0" Cursor="Hand" />
                <Button Name="BtnDesinstalar" Content="Desinstalar Seleccionadas" Padding="22,9" Background="#DC2626" Foreground="White" FontWeight="Bold" FontSize="13" BorderThickness="0" Cursor="Hand" />
            </StackPanel>
        </Grid>
    </Border>
</Grid>
'@
}

function Get-ViewProgressXaml {
    return @'
<Grid Name="ViewProgress" Visibility="Collapsed">
    <Grid.RowDefinitions>
        <RowDefinition Height="Auto" />
        <RowDefinition Height="*" />
        <RowDefinition Height="Auto" />
    </Grid.RowDefinitions>

    <!-- Cabecera de Progreso con Metricas -->
    <Border Grid.Row="0" Background="#0F172A" CornerRadius="8" Padding="18,14" Margin="0,0,0,12">
        <StackPanel>
            <TextBlock Name="TxtProgressTitle" Text="Procesando operaciones..." FontSize="19" FontWeight="Bold" Foreground="White" />
            <TextBlock Name="TxtProgressSubtitle" Text="Por favor, espera mientras se realizan las operaciones solicitadas." FontSize="13" Foreground="#94A3B8" Margin="0,3,0,10" TextTrimming="CharacterEllipsis" />

            <ProgressBar Name="MainProgressBar" Height="14" Minimum="0" Maximum="100" Value="0" Background="#334155" Foreground="#10B981" BorderThickness="0" />

            <Grid Margin="0,8,0,0">
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*" />
                    <ColumnDefinition Width="*" />
                    <ColumnDefinition Width="*" />
                </Grid.ColumnDefinitions>

                <TextBlock Name="TxtProgressMetrics" Grid.Column="0" Text="Progreso: 0 / 0 (0%)" Foreground="#CBD5E1" FontSize="12" VerticalAlignment="Center" />
                <TextBlock Name="TxtElapsedTime" Grid.Column="1" Text="Transcurrido: 00:00" Foreground="#94A3B8" FontSize="12" HorizontalAlignment="Center" VerticalAlignment="Center" />
                <TextBlock Name="TxtEtaTime" Grid.Column="2" Text="Restante estimado: Calculando..." Foreground="#38BDF8" FontSize="12" FontWeight="SemiBold" HorizontalAlignment="Right" VerticalAlignment="Center" />
            </Grid>
        </StackPanel>
    </Border>

    <!-- Lista de Aplicaciones en Ejecucion -->
    <Border Grid.Row="1" Background="White" CornerRadius="8" BorderBrush="#E2E8F0" BorderThickness="1" Padding="14">
        <ScrollViewer Name="ScrollProgress" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" CanContentScroll="False" PanningMode="VerticalOnly">
            <StackPanel Name="ProgressItemsContainer" Background="Transparent" />
        </ScrollViewer>
    </Border>

    <!-- Pie de Pagina de Progreso y Controles -->
    <Border Grid.Row="2" Background="White" CornerRadius="8" Padding="16,14" Margin="0,12,0,0" BorderBrush="#E2E8F0" BorderThickness="1">
        <Grid>
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*" />
                <ColumnDefinition Width="Auto" />
            </Grid.ColumnDefinitions>

            <TextBlock Name="TxtCurrentStatus" Grid.Column="0" Text="Preparando tareas..." VerticalAlignment="Center" Foreground="#64748B" FontSize="13" TextTrimming="CharacterEllipsis" Margin="0,0,12,0" />

            <StackPanel Grid.Column="1" Orientation="Horizontal">
                <Button Name="BtnPauseResume" Content="Pausar" Padding="18,9" Margin="0,0,8,0" Background="#D97706" Foreground="White" FontWeight="Bold" FontSize="13" BorderThickness="0" Cursor="Hand" />
                <Button Name="BtnCancelOperation" Content="Cancelar" Padding="18,9" Margin="0,0,8,0" Background="#DC2626" Foreground="White" FontWeight="Bold" FontSize="13" BorderThickness="0" Cursor="Hand" />
                <Button Name="BtnBackToMain" Content="Volver al Inicio" Padding="18,9" Margin="0,0,8,0" Background="#475569" Foreground="White" FontWeight="Bold" FontSize="13" BorderThickness="0" Cursor="Hand" Visibility="Collapsed" />
                <Button Name="BtnFinalizar" Content="Finalizar y Cerrar" Padding="22,9" Background="#10B981" Foreground="White" FontWeight="Bold" FontSize="13" BorderThickness="0" Cursor="Hand" Visibility="Collapsed" />
            </StackPanel>
        </Grid>
    </Border>
</Grid>
'@
}
