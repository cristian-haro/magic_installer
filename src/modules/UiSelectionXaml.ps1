# ==============================================================================
# UiSelectionXaml.ps1 - WPF XAML definitions for Installer and Updates views
# ==============================================================================

function Get-ViewSelectionXaml {
    return @'
<Grid Name="ViewSelection" Visibility="Visible">
    <Grid.RowDefinitions>
        <RowDefinition Height="Auto" />
        <RowDefinition Height="Auto" />
        <RowDefinition Height="*" />
        <RowDefinition Height="Auto" />
    </Grid.RowDefinitions>

    <!-- Banner de Actualizaciones Pendientes -->
    <Border Name="BannerUpdates" Grid.Row="0" Background="#059669" CornerRadius="8" Padding="16,12" Margin="0,0,0,12" Visibility="Collapsed">
        <Grid>
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*" />
                <ColumnDefinition Width="Auto" />
            </Grid.ColumnDefinitions>

            <StackPanel Grid.Column="0" VerticalAlignment="Center" Margin="0,0,12,0">
                <TextBlock Name="TxtBannerTitle" Text="Actualizaciones del sistema disponibles" FontSize="14" FontWeight="Bold" Foreground="White" />
                <TextBlock Name="TxtBannerSubtitle" Text="Se han detectado programas que pueden ser actualizados a su version mas reciente." FontSize="12" Foreground="#D1FAE5" Margin="0,2,0,0" TextTrimming="CharacterEllipsis" />
            </StackPanel>

            <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
                <Button Name="BtnDismissBanner" Content="Omitir" Padding="12,6" Margin="0,0,8,0" Background="#047857" Foreground="White" FontSize="12" BorderThickness="0" Cursor="Hand" />
                <Button Name="BtnReviewUpdates" Content="Ver y Seleccionar" Padding="14,7" Margin="0,0,8,0" Background="#065F46" Foreground="White" FontWeight="Bold" FontSize="12" BorderThickness="0" Cursor="Hand" />
                <Button Name="BtnUpdateSystem" Content="Actualizar Todos" Padding="16,7" Background="White" Foreground="#047857" FontWeight="Bold" FontSize="12" BorderThickness="0" Cursor="Hand" />
            </StackPanel>
        </Grid>
    </Border>

    <!-- Barra de Busqueda y Acciones del Instalador -->
    <Border Grid.Row="1" Background="White" CornerRadius="8" Padding="14,10" Margin="0,0,0,12" BorderBrush="#E2E8F0" BorderThickness="1">
        <Grid>
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*" />
                <ColumnDefinition Width="Auto" />
            </Grid.ColumnDefinitions>

            <StackPanel Grid.Column="0" Orientation="Horizontal" VerticalAlignment="Center">
                <TextBlock Text="Buscar aplicacion: " Foreground="#475569" FontWeight="Medium" VerticalAlignment="Center" Margin="0,0,8,0" FontSize="13" />
                <Border Background="#F8FAFC" CornerRadius="6" Padding="8,4" BorderBrush="#CBD5E1" BorderThickness="1">
                    <TextBox Name="TxtSearch" Width="220" Background="Transparent" Foreground="#1E293B" BorderThickness="0" FontSize="12" VerticalAlignment="Center" />
                </Border>
            </StackPanel>

            <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
                <Button Name="BtnDeselectAll" Content="Deseleccionar Todo" Padding="12,6" Margin="0,0,8,0" Background="#F1F5F9" Foreground="#475569" BorderThickness="1" BorderBrush="#E2E8F0" Cursor="Hand" />
                <Button Name="BtnSelectAll" Content="Seleccionar Todo" Padding="12,6" Background="#F1F5F9" Foreground="#475569" BorderThickness="1" BorderBrush="#E2E8F0" Cursor="Hand" />
            </StackPanel>
        </Grid>
    </Border>

    <!-- Contenedor de Categorias -->
    <ScrollViewer Grid.Row="2" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" CanContentScroll="False" PanningMode="VerticalOnly">
        <WrapPanel Name="CategoriesContainer" Orientation="Horizontal" ItemWidth="495" />
    </ScrollViewer>

    <!-- Pie de Pagina del Instalador -->
    <Border Grid.Row="3" Background="White" CornerRadius="8" Padding="16,14" Margin="0,12,0,0" BorderBrush="#E2E8F0" BorderThickness="1">
        <Grid>
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*" />
                <ColumnDefinition Width="Auto" />
            </Grid.ColumnDefinitions>

            <TextBlock Name="TxtCounter" Grid.Column="0" Text="0 aplicaciones seleccionadas" VerticalAlignment="Center" FontWeight="SemiBold" Foreground="#334155" FontSize="14" />

            <StackPanel Grid.Column="1" Orientation="Horizontal">
                <Button Name="BtnCancelar" Content="Salir" Padding="18,8" Margin="0,0,10,0" Background="#F1F5F9" Foreground="#475569" FontWeight="SemiBold" BorderThickness="0" Cursor="Hand" />
                <Button Name="BtnInstalar" Content="Instalar Seleccionadas" Padding="22,9" Background="#2563EB" Foreground="White" FontWeight="Bold" FontSize="13" BorderThickness="0" Cursor="Hand" />
            </StackPanel>
        </Grid>
    </Border>
</Grid>
'@
}

function Get-ViewUpdatesXaml {
    return @'
<Grid Name="ViewUpdates" Visibility="Collapsed">
    <Grid.RowDefinitions>
        <RowDefinition Height="Auto" />
        <RowDefinition Height="*" />
        <RowDefinition Height="Auto" />
    </Grid.RowDefinitions>

    <!-- Barra de Busqueda y Acciones de Actualizaciones -->
    <Border Grid.Row="0" Background="White" CornerRadius="8" Padding="14,10" Margin="0,0,0,12" BorderBrush="#E2E8F0" BorderThickness="1">
        <Grid>
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*" />
                <ColumnDefinition Width="Auto" />
            </Grid.ColumnDefinitions>

            <StackPanel Grid.Column="0" Orientation="Horizontal" VerticalAlignment="Center">
                <TextBlock Text="Filtrar actualizacion: " Foreground="#475569" FontWeight="Medium" VerticalAlignment="Center" Margin="0,0,8,0" FontSize="13" />
                <Border Background="#F8FAFC" CornerRadius="6" Padding="8,4" BorderBrush="#CBD5E1" BorderThickness="1">
                    <TextBox Name="TxtSearchUpdates" Width="220" Background="Transparent" Foreground="#1E293B" BorderThickness="0" FontSize="12" VerticalAlignment="Center" />
                </Border>
            </StackPanel>

            <StackPanel Grid.Column="1" Orientation="Horizontal" VerticalAlignment="Center">
                <Button Name="BtnRefreshUpdates" Content="Actualizar Lista" Padding="12,6" Margin="0,0,8,0" Background="#F1F5F9" Foreground="#475569" BorderThickness="1" BorderBrush="#E2E8F0" Cursor="Hand" />
                <Button Name="BtnDeselectAllUpdates" Content="Deseleccionar Todo" Padding="12,6" Margin="0,0,8,0" Background="#F1F5F9" Foreground="#475569" BorderThickness="1" BorderBrush="#E2E8F0" Cursor="Hand" />
                <Button Name="BtnSelectAllUpdates" Content="Seleccionar Todo" Padding="12,6" Background="#F1F5F9" Foreground="#475569" BorderThickness="1" BorderBrush="#E2E8F0" Cursor="Hand" />
            </StackPanel>
        </Grid>
    </Border>

    <!-- Panel Principal de Actualizaciones -->
    <Border Grid.Row="1" Background="White" CornerRadius="8" BorderBrush="#E2E8F0" BorderThickness="1" Padding="12">
        <Grid>
            <StackPanel Name="PanelUpdatesLoading" VerticalAlignment="Center" HorizontalAlignment="Center" Visibility="Visible">
                <TextBlock Text="Buscando actualizaciones disponibles..." FontSize="14" FontWeight="SemiBold" Foreground="#64748B" HorizontalAlignment="Center" Margin="0,0,0,6" />
                <TextBlock Text="Por favor, espera mientras Winget consulta los paquetes instalados." FontSize="12" Foreground="#94A3B8" HorizontalAlignment="Center" />
            </StackPanel>

            <StackPanel Name="PanelUpdatesEmpty" VerticalAlignment="Center" HorizontalAlignment="Center" Visibility="Collapsed">
                <TextBlock Text="Todo esta actualizado" FontSize="16" FontWeight="Bold" Foreground="#059669" HorizontalAlignment="Center" Margin="0,0,0,6" />
                <TextBlock Text="No se encontraron actualizaciones pendientes en este equipo." FontSize="12" Foreground="#64748B" HorizontalAlignment="Center" Margin="0,0,0,14" />
                <Button Name="BtnRetryUpdatesEmpty" Content="Volver a comprobar" Padding="16,8" Background="#F1F5F9" Foreground="#334155" FontWeight="SemiBold" FontSize="12" BorderThickness="1" BorderBrush="#CBD5E1" Cursor="Hand" HorizontalAlignment="Center" />
            </StackPanel>

            <ScrollViewer Name="ScrollUpdates" Visibility="Collapsed" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled" CanContentScroll="False" PanningMode="VerticalOnly">
                <StackPanel Name="UpdatesItemsContainer" Background="Transparent" />
            </ScrollViewer>
        </Grid>
    </Border>

    <!-- Pie de Pagina de Actualizaciones -->
    <Border Grid.Row="2" Background="White" CornerRadius="8" Padding="16,14" Margin="0,12,0,0" BorderBrush="#E2E8F0" BorderThickness="1">
        <Grid>
            <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*" />
                <ColumnDefinition Width="Auto" />
            </Grid.ColumnDefinitions>

            <TextBlock Name="TxtCounterUpdates" Grid.Column="0" Text="0 programas seleccionados para actualizar" VerticalAlignment="Center" FontWeight="SemiBold" Foreground="#334155" FontSize="14" />

            <StackPanel Grid.Column="1" Orientation="Horizontal">
                <Button Name="BtnCancelarUpdates" Content="Salir" Padding="18,8" Margin="0,0,10,0" Background="#F1F5F9" Foreground="#475569" FontWeight="SemiBold" BorderThickness="0" Cursor="Hand" />
                <Button Name="BtnUpdateSelected" Content="Actualizar Seleccionados" Padding="22,9" Background="#059669" Foreground="White" FontWeight="Bold" FontSize="13" BorderThickness="0" Cursor="Hand" />
            </StackPanel>
        </Grid>
    </Border>
</Grid>
'@
}
