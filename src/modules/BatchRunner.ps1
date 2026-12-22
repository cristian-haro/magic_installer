# ==============================================================================
# BatchRunner.ps1 - Non-Blocking WPF Async State Machine for Winget Batches
# ==============================================================================
$Script:BatchState = [PSCustomObject]@{
    IsActive = $false; State = "Idle"; Mode = ""; Items = @(); RowEntries = @()
    CurrentIndex = 0; IsRetry = $false; InSourceUpdate = $false; ActiveProcess = $null
    BatchStopwatch = $null; ItemStopwatch = $null; EtaTracker = $null
    SuccessCount = 0; FailedCount = 0; SkippedCount = 0
    TickTimer = $null; Ui = $null; OnReturnHome = $null; OnBatchFinished = $null
}
function Set-NavigationTabsLocked { param($Ui, [bool]$Locked)
    if (-not $Ui) { return }
    $op = if ($Locked) { 0.5 } else { 1.0 }
    foreach ($n in @("BtnTabInstall", "BtnTabUpdates", "BtnTabUninstall")) {
        if ($Ui[$n]) { $Ui[$n].IsEnabled = (-not $Locked); $Ui[$n].Opacity = $op }
    }
}
function Get-BatchModeLabels { param([string]$Mode)
    switch ($Mode.ToLowerInvariant()) {
        "upgrade"   { return @{ ActionVerb = "Actualizando";  ActiveRow = "Actualizando";  DoneRow = "Actualizado";  DoneTitle = "Actualizacion finalizada";  ItemVerb = "actualizacion" } }
        "uninstall" { return @{ ActionVerb = "Desinstalando"; ActiveRow = "Desinstalando"; DoneRow = "Desinstalado"; DoneTitle = "Desinstalacion finalizada"; ItemVerb = "desinstalacion" } }
        default     { return @{ ActionVerb = "Instalando";    ActiveRow = "Instalando";    DoneRow = "Instalado";    DoneTitle = "Instalacion finalizada";    ItemVerb = "instalacion" } }
    }
}
function Set-PauseBtnState { param($Ui, [bool]$Paused)
    $hex = if ($Paused) { "#059669" } else { "#D97706" }
    $Ui.BtnPauseResume.Content = if ($Paused) { "Reanudar" } else { "Pausar" }
    $Ui.BtnPauseResume.Background = ConvertTo-WpfBrush $hex
}
function Stop-BatchResources { param([bool]$KillProcess = $false)
    $st = $Script:BatchState
    if ($st.TickTimer) { $st.TickTimer.Stop() }
    if ($st.BatchStopwatch) { $st.BatchStopwatch.Stop() }
    if ($st.ItemStopwatch) { $st.ItemStopwatch.Stop() }
    if ($st.ActiveProcess) {
        if ($KillProcess) { Stop-ProcessTreeSafe -Process $st.ActiveProcess }
        try { $st.ActiveProcess.Dispose() } catch { }
        $st.ActiveProcess = $null
    }
}
function Finish-BatchUi { param($Ui, [bool]$Ended)
    $vRun = if ($Ended) { [System.Windows.Visibility]::Collapsed } else { [System.Windows.Visibility]::Visible }
    $vEnd = if ($Ended) { [System.Windows.Visibility]::Visible } else { [System.Windows.Visibility]::Collapsed }
    $Ui.BtnPauseResume.Visibility = $vRun; $Ui.BtnCancelOperation.Visibility = $vRun
    $Ui.BtnBackToMain.Visibility = $vEnd;  $Ui.BtnFinalizar.Visibility = $vEnd
    if ($Ended) { Set-NavigationTabsLocked -Ui $Ui -Locked $false }
}
function Initialize-BatchRunner { param($Ui, [scriptblock]$OnReturnHome, [scriptblock]$OnBatchFinished)
    $st = $Script:BatchState; $st.Ui = $Ui; $st.OnReturnHome = $OnReturnHome; $st.OnBatchFinished = $OnBatchFinished
    $Ui.BtnPauseResume.Add_Click({ Toggle-BatchPause })
    $Ui.BtnCancelOperation.Add_Click({ Request-BatchCancel })
    $Ui.BtnBackToMain.Add_Click({ if ($Script:BatchState.OnReturnHome) { & $Script:BatchState.OnReturnHome } })
    $Ui.BtnFinalizar.Add_Click({ if ($Script:BatchState.Ui -and $Script:BatchState.Ui.Window) { $Script:BatchState.Ui.Window.Close() } })
    $t = [System.Windows.Threading.DispatcherTimer]::new(); $t.Interval = [TimeSpan]::FromMilliseconds(250)
    $t.Add_Tick({ Step-BatchTick }); $st.TickTimer = $t
}
function Enter-PausedState {
    $st = $Script:BatchState
    if ($st.BatchStopwatch) { $st.BatchStopwatch.Stop() }; if ($st.ItemStopwatch) { $st.ItemStopwatch.Stop() }
    $st.State = "Paused"
    if ($st.CurrentIndex -lt $st.RowEntries.Count) { Set-ProgressRowState -RowEntry $st.RowEntries[$st.CurrentIndex] -State "Paused" -Detail "Pausado" }
    $st.Ui.TxtProgressTitle.Text = "Proceso en pausa ($($st.CurrentIndex) / $($st.Items.Count))"
    $st.Ui.TxtCurrentStatus.Text = "En pausa. Presione Reanudar para continuar."; $st.Ui.TxtEtaTime.Text = "En pausa"
    Set-PauseBtnState -Ui $st.Ui -Paused $true
}
function Update-ProgressMetricsUi {
    $st = $Script:BatchState; $total = $st.Items.Count
    $iSec = if ($st.ItemStopwatch) { $st.ItemStopwatch.Elapsed.TotalSeconds } else { 0.0 }
    $bSec = if ($st.BatchStopwatch) { $st.BatchStopwatch.Elapsed.TotalSeconds } else { 0.0 }
    $st.Ui.TxtElapsedTime.Text = "Transcurrido: $(Format-ClockDuration $bSec)"
    if ($st.State -ne "Paused") {
        $eta = Get-RemainingEtaSeconds -Tracker $st.EtaTracker -CurrentIndex $st.CurrentIndex -CurrentElapsed $iSec
        $st.Ui.TxtEtaTime.Text = "Restante estimado: $(Format-DurationText $eta)"
    }
    $val = Get-SmoothProgressValue -Tracker $st.EtaTracker -CompletedCount $st.CurrentIndex -CurrentIndex $st.CurrentIndex -CurrentElapsed $iSec
    $st.Ui.MainProgressBar.Value = $val
    $pct = if ($total -gt 0) { [Math]::Min(100, [Math]::Round(($val / $total) * 100)) } else { 0 }
    $st.Ui.TxtProgressMetrics.Text = "Progreso: $($st.CurrentIndex) / $total ($pct%)"
}
function Complete-BatchOperation {
    $st = $Script:BatchState; $total = $st.Items.Count; $lb = Get-BatchModeLabels -Mode $st.Mode
    Stop-BatchResources -KillProcess $false; $st.IsActive = $false; $st.State = "Idle"; $st.InSourceUpdate = $false
    $st.Ui.MainProgressBar.Value = $total; $st.Ui.TxtProgressTitle.Text = $lb.DoneTitle
    $st.Ui.TxtProgressSubtitle.Text = "Completadas: $($st.SuccessCount) | Fallidas: $($st.FailedCount) de $total."
    $st.Ui.TxtCurrentStatus.Text = "Todas las tareas han concluido."; $st.Ui.TxtEtaTime.Text = "Restante estimado: 0 s"
    $st.Ui.TxtProgressMetrics.Text = "Progreso: $total / $total (100%)"
    Finish-BatchUi -Ui $st.Ui -Ended $true; if ($st.OnBatchFinished) { & $st.OnBatchFinished $st.Mode $st.SuccessCount }
}
function Start-CurrentBatchItem {
    $st = $Script:BatchState; $lb = Get-BatchModeLabels -Mode $st.Mode
    while ($st.CurrentIndex -lt $st.Items.Count) {
        $app = $st.Items[$st.CurrentIndex]; $st.IsRetry = $false
        Set-ProgressRowState -RowEntry $st.RowEntries[$st.CurrentIndex] -State "Active" -Detail "$($lb.ActiveRow)..."
        $st.Ui.TxtProgressTitle.Text = "$($lb.ActionVerb) ($($st.CurrentIndex + 1) de $($st.Items.Count))..."
        $st.Ui.TxtCurrentStatus.Text = "$($lb.ActionVerb) $($app.Nombre)..."
        try { $st.ActiveProcess = Start-WingetProcessAsync -Arguments (Get-WingetArguments -Mode $st.Mode -App $app -IsRetry $false) } catch { $st.ActiveProcess = $null }
        if ($st.ActiveProcess) { $st.ItemStopwatch.Restart(); return }
        $st.FailedCount++; Update-EtaOnItemComplete -Tracker $st.EtaTracker -Index $st.CurrentIndex -ActualSeconds 1.0
        Set-ProgressRowState -RowEntry $st.RowEntries[$st.CurrentIndex] -State "Failed" -Detail "No se pudo iniciar winget"
        $st.CurrentIndex++
        if ($st.State -eq "Pausing" -and $st.CurrentIndex -lt $st.Items.Count) { Enter-PausedState; return }
    }
    Complete-BatchOperation
}
function Start-BatchOperation { param($Ui, [string]$Mode, [array]$Items)
    $st = $Script:BatchState; if ($st.IsActive -or -not $Items -or $Items.Count -eq 0) { return }
    $list = @($Items); $total = $list.Count; $lb = Get-BatchModeLabels -Mode $Mode
    $st.Ui = $Ui; $st.Mode = $Mode; $st.Items = $list; $st.IsActive = $true; $st.CurrentIndex = 0
    $st.IsRetry = $false; $st.InSourceUpdate = $false; $st.ActiveProcess = $null
    $st.SuccessCount = 0; $st.FailedCount = 0; $st.SkippedCount = 0
    Set-NavigationTabsLocked -Ui $Ui -Locked $true
    $c = [System.Windows.Visibility]::Collapsed; $Ui.ViewSelection.Visibility = $c; $Ui.ViewUpdates.Visibility = $c; $Ui.ViewUninstall.Visibility = $c
    $Ui.ViewProgress.Visibility = [System.Windows.Visibility]::Visible; $Ui.ScrollProgress.ScrollToTop(); $Ui.ProgressItemsContainer.Children.Clear()
    $rows = @(); foreach ($a in $list) { $e = New-ProgressRowControl -App $a -Mode $Mode; $rows += $e; [void]$Ui.ProgressItemsContainer.Children.Add($e.Row) }
    $st.RowEntries = $rows; Set-PauseBtnState -Ui $Ui -Paused $false
    $Ui.BtnPauseResume.IsEnabled = $true; $Ui.BtnCancelOperation.IsEnabled = $true; Finish-BatchUi -Ui $Ui -Ended $false
    $st.EtaTracker = New-EtaTracker -Items $list -Mode $Mode
    $st.BatchStopwatch = [System.Diagnostics.Stopwatch]::StartNew(); $st.ItemStopwatch = [System.Diagnostics.Stopwatch]::new()
    $Ui.MainProgressBar.Minimum = 0; $Ui.MainProgressBar.Maximum = $total; $Ui.MainProgressBar.Value = 0
    $Ui.TxtProgressMetrics.Text = "Progreso: 0 / $total (0%)"; $Ui.TxtElapsedTime.Text = "Transcurrido: 00:00"
    $Ui.TxtEtaTime.Text = "Restante estimado: $(Format-DurationText (Get-RemainingEtaSeconds -Tracker $st.EtaTracker -CurrentIndex 0 -CurrentElapsed 0.0))"
    $Ui.TxtProgressSubtitle.Text = "Cola de $($lb.ItemVerb): $total elemento(s)."
    if ($Mode -eq "Install") {
        $st.State = "SourceUpdate"; $st.InSourceUpdate = $true
        $Ui.TxtProgressTitle.Text = "Preparando instalacion..."; $Ui.TxtCurrentStatus.Text = "Sincronizando fuentes de Winget..."
        try { $st.ActiveProcess = Start-WingetProcessAsync -Arguments "source update" } catch { $st.ActiveProcess = $null }
        if (-not $st.ActiveProcess) { $st.InSourceUpdate = $false; $st.State = "Running"; Start-CurrentBatchItem }
    } else { $st.State = "Running"; Start-CurrentBatchItem }
    if ($st.IsActive -and $st.TickTimer) { $st.TickTimer.Start() }
}
function Step-BatchTick {
    $st = $Script:BatchState
    try {
        if (-not $st.IsActive -or $st.State -eq "Paused") { return }
        Update-ProgressMetricsUi
        $suTimedOut = ($st.InSourceUpdate -and $st.BatchStopwatch -and $st.BatchStopwatch.Elapsed.TotalSeconds -gt 30)
        if ($st.ActiveProcess -and -not $st.ActiveProcess.HasExited -and -not $suTimedOut) { return }
        if ($st.InSourceUpdate) {
            if ($suTimedOut -and $st.ActiveProcess) { Stop-ProcessTreeSafe -Process $st.ActiveProcess }
            if ($st.ActiveProcess) { try { $st.ActiveProcess.Dispose() } catch { }; $st.ActiveProcess = $null }; $st.InSourceUpdate = $false
            if ($st.State -eq "Pausing") { Enter-PausedState } else { $st.State = "Running"; Start-CurrentBatchItem }; return
        }
        $code = if ($st.ActiveProcess) { try { $st.ActiveProcess.ExitCode } catch { -1 } } else { -1 }
        if ($st.ActiveProcess) { $st.ActiveProcess.Dispose(); $st.ActiveProcess = $null }
        $app = $st.Items[$st.CurrentIndex]; $lb = Get-BatchModeLabels -Mode $st.Mode; $ok = ($code -eq 0 -or $code -eq -1978335189)
        if (-not $ok -and -not $st.IsRetry) {
            $st.IsRetry = $true; Set-ProgressRowState -RowEntry $st.RowEntries[$st.CurrentIndex] -State "Active" -Detail "Reintentando..."
            $st.Ui.TxtCurrentStatus.Text = "Reintentando $($app.Nombre)..."
            try { $st.ActiveProcess = Start-WingetProcessAsync -Arguments (Get-WingetArguments -Mode $st.Mode -App $app -IsRetry $true) } catch { $st.ActiveProcess = $null }
            if ($st.ActiveProcess) { return }
        }
        $st.ItemStopwatch.Stop(); $el = $st.ItemStopwatch.Elapsed.TotalSeconds
        Update-EtaOnItemComplete -Tracker $st.EtaTracker -Index $st.CurrentIndex -ActualSeconds $el
        if ($ok) { $st.SuccessCount++; Set-ProgressRowState -RowEntry $st.RowEntries[$st.CurrentIndex] -State "Success" -Detail "$($lb.DoneRow) ($(Format-DurationText $el))" }
        else { $st.FailedCount++; Set-ProgressRowState -RowEntry $st.RowEntries[$st.CurrentIndex] -State "Failed" -Detail "No completado (Codigo: $code, $(Format-DurationText $el))" }
        $st.CurrentIndex++; $st.IsRetry = $false
        if ($st.CurrentIndex -ge $st.Items.Count) { Complete-BatchOperation } elseif ($st.State -eq "Pausing") { Enter-PausedState } else { Start-CurrentBatchItem }
    } catch {
        if ($st.TickTimer) { $st.TickTimer.Stop() }
        if ($st.Ui -and $st.Ui.TxtCurrentStatus) { $st.Ui.TxtCurrentStatus.Text = "Error en ejecucion: $($_.Exception.Message)" }
    }
}
function Toggle-BatchPause {
    $st = $Script:BatchState; if (-not $st.IsActive) { return }
    if ($st.State -eq "Running" -or $st.State -eq "SourceUpdate") {
        $st.State = "Pausing"; Set-PauseBtnState -Ui $st.Ui -Paused $true
        $st.Ui.TxtCurrentStatus.Text = "Pausa solicitada: se detendra al finalizar la tarea actual..."
    } elseif ($st.State -eq "Pausing") {
        $st.State = if ($st.InSourceUpdate) { "SourceUpdate" } else { "Running" }
        Set-PauseBtnState -Ui $st.Ui -Paused $false; $st.Ui.TxtCurrentStatus.Text = "Reanudando ejecucion continua..."
    } elseif ($st.State -eq "Paused") {
        if ($st.BatchStopwatch) { $st.BatchStopwatch.Start() }
        $st.State = "Running"; Set-PauseBtnState -Ui $st.Ui -Paused $false; Start-CurrentBatchItem
    }
}
function Request-BatchCancel {
    $st = $Script:BatchState; if (-not $st.IsActive) { return }
    $wasTicking = ($st.TickTimer -and $st.TickTimer.IsEnabled)
    if ($wasTicking) { $st.TickTimer.Stop() }
    $ans = [System.Windows.MessageBox]::Show("Desea cancelar la operacion actual y omitir las tareas restantes?", "Confirmar Cancelacion", [System.Windows.MessageBoxButton]::YesNo, [System.Windows.MessageBoxImage]::Warning)
    if ($ans -ne [System.Windows.MessageBoxResult]::Yes) {
        if ($wasTicking -and $st.IsActive -and $st.TickTimer) { $st.TickTimer.Start() }; return
    }
    if (-not $st.IsActive) { return }
    Stop-BatchResources -KillProcess $true; $skipFrom = $st.CurrentIndex
    if ($st.CurrentIndex -lt $st.RowEntries.Count -and -not $st.InSourceUpdate -and $st.State -ne "Paused") {
        Set-ProgressRowState -RowEntry $st.RowEntries[$st.CurrentIndex] -State "Cancelled" -Detail "Cancelado"; $skipFrom = $st.CurrentIndex + 1
    }
    for ($i = $skipFrom; $i -lt $st.RowEntries.Count; $i++) { Set-ProgressRowState -RowEntry $st.RowEntries[$i] -State "Skipped" -Detail "Omitido"; $st.SkippedCount++ }
    $st.IsActive = $false; $st.State = "Idle"; $st.InSourceUpdate = $false
    $st.Ui.TxtProgressTitle.Text = "Operacion cancelada"; $st.Ui.TxtCurrentStatus.Text = "Proceso detenido por el usuario."; $st.Ui.TxtEtaTime.Text = "Cancelado"
    $st.Ui.TxtProgressSubtitle.Text = "Completadas: $($st.SuccessCount) | Fallidas: $($st.FailedCount) | Omitidas: $($st.SkippedCount) de $($st.Items.Count)."
    Finish-BatchUi -Ui $st.Ui -Ended $true; if ($st.OnBatchFinished) { & $st.OnBatchFinished $st.Mode $st.SuccessCount }
}
function Stop-BatchForShutdown {
    Stop-BatchResources -KillProcess $true
    $Script:BatchState.IsActive = $false; $Script:BatchState.State = "Idle"; $Script:BatchState.InSourceUpdate = $false
}
