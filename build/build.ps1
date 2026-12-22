# ==============================================================================
# Magic Installer - Build Script to standalone .exe using native .NET C# compiler
# ==============================================================================

$ErrorActionPreference = "Stop"
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)

$buildDir = $PSScriptRoot
if (-not $buildDir) { $buildDir = (Get-Location).Path }
$rootDir = (Get-Item $buildDir).Parent.FullName

$ps1Path = Join-Path $rootDir "src\Magic_Installer.ps1"
$exePath = Join-Path $rootDir "Magic_Installer.exe"
$manifestPath = Join-Path $buildDir "app.manifest"
$iconPath = Join-Path $rootDir "assets\icon.ico"

Write-Host "Iniciando compilacion de Magic Installer..." -ForegroundColor Cyan

# 1. Comprobar o generar icono .ico antes de incrustarlo
if (-not (Test-Path $iconPath)) {
    $genIconScript = Join-Path $buildDir "generate_icon.ps1"
    if (Test-Path $genIconScript) { & $genIconScript | Out-Null }
}
if (-not (Test-Path $ps1Path)) {
    Write-Error "No se encontro Magic_Installer.ps1 en $ps1Path"
    Exit 1
}

$moduleOrder = @(
    "src\modules\Catalog.ps1",
    "src\modules\EtaEstimator.ps1",
    "src\modules\WindowIcon.ps1",
    "src\modules\WingetService.ps1",
    "src\modules\SystemInfoService.ps1",
    "src\modules\UiSelectionXaml.ps1",
    "src\modules\UiSecondaryXaml.ps1",
    "src\modules\UiShellXaml.ps1",
    "src\modules\ProgressRows.ps1",
    "src\modules\BatchRunner.ps1",
    "src\modules\InstallerView.ps1",
    "src\modules\UpdatesView.ps1",
    "src\modules\UninstallerView.ps1"
)

# 3. Localizar compilador csc.exe de .NET Framework 4.x
$cscPath = "$env:SystemRoot\Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (-not (Test-Path $cscPath)) { $cscPath = "$env:SystemRoot\Microsoft.NET\Framework\v4.0.30319\csc.exe" }
if (-not (Test-Path $cscPath)) {
    Write-Error "No se encontro el compilador csc.exe en el sistema."
    Exit 1
}

# 4. Empaquetar modulos + script principal y codificar en Base64
$iconBase64 = if (Test-Path $iconPath) { [System.Convert]::ToBase64String([System.IO.File]::ReadAllBytes($iconPath)) } else { "" }

$bundleBuilder = New-Object System.Text.StringBuilder
[void]$bundleBuilder.AppendLine('$Script:IsBundled = $true')
[void]$bundleBuilder.AppendLine('$Script:EmbeddedIconIcoBase64 = "' + $iconBase64 + '"')
[void]$bundleBuilder.AppendLine('Add-Type -AssemblyName PresentationFramework')
[void]$bundleBuilder.AppendLine('Add-Type -AssemblyName PresentationCore')
[void]$bundleBuilder.AppendLine('Add-Type -AssemblyName WindowsBase')
[void]$bundleBuilder.AppendLine('Add-Type -AssemblyName System.Drawing')
[void]$bundleBuilder.AppendLine('')

foreach ($relPath in $moduleOrder) {
    $modPath = Join-Path $rootDir $relPath
    if (-not (Test-Path $modPath)) {
        Write-Error "No se encontro el modulo requerido: $modPath"
        Exit 1
    }
    $modText = [System.IO.File]::ReadAllText($modPath, [System.Text.Encoding]::UTF8).TrimStart([char]0xFEFF)
    [void]$bundleBuilder.AppendLine($modText)
    [void]$bundleBuilder.AppendLine('')
}

$mainText = [System.IO.File]::ReadAllText($ps1Path, [System.Text.Encoding]::UTF8).TrimStart([char]0xFEFF)
[void]$bundleBuilder.AppendLine($mainText)

$bytes = [System.Text.Encoding]::UTF8.GetBytes($bundleBuilder.ToString())
$base64Script = [System.Convert]::ToBase64String($bytes)

# 5. Crear Manifiesto de Administrador para solicitar UAC nativamente
$manifestContent = @"
<?xml version="1.0" encoding="utf-8"?>
<assembly manifestVersion="1.0" xmlns="urn:schemas-microsoft-com:asm.v1">
  <assemblyIdentity version="1.0.0.0" name="MagicInstaller.App"/>
  <trustInfo xmlns="urn:schemas-microsoft-com:asm.v2">
    <security>
      <requestedPrivileges xmlns="urn:schemas-microsoft-com:asm.v3">
        <requestedExecutionLevel level="requireAdministrator" uiAccess="false" />
      </requestedPrivileges>
    </security>
  </trustInfo>
  <compatibility xmlns="urn:schemas-microsoft-com:compatibility.v1">
    <application>
      <!-- Windows 10 & 11 -->
      <supportedOS Id="{8e0f7a12-bfb3-4fe8-b9a5-48fd50a15a9a}" />
    </application>
  </compatibility>
</assembly>
"@
[System.IO.File]::WriteAllText($manifestPath, $manifestContent, $utf8NoBom)

# 6. Generar codigo fuente C# del Launcher Wrapper
$csSource = @"
using System;
using System.Diagnostics;
using System.IO;
using System.Text;

namespace MagicInstaller
{
    static class Program
    {
        [STAThread]
        static void Main(string[] args)
        {
            try
            {
                string encodedScript = "$base64Script";
                byte[] data = Convert.FromBase64String(encodedScript);
                string decodedScript = Encoding.UTF8.GetString(data);

                string tempDir = Path.Combine(Path.GetTempPath(), "MagicInstaller");
                if (!Directory.Exists(tempDir)) { Directory.CreateDirectory(tempDir); }
                string scriptFile = Path.Combine(tempDir, "run_installer.ps1");
                File.WriteAllText(scriptFile, decodedScript, Encoding.UTF8);

                string currentExe = Process.GetCurrentProcess().MainModule.FileName;
                Environment.SetEnvironmentVariable("MAGIC_INSTALLER_EXE_PATH", currentExe);

                ProcessStartInfo psi = new ProcessStartInfo();
                psi.FileName = "powershell.exe";
                psi.Arguments = "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File \"" + scriptFile + "\"";
                psi.WindowStyle = ProcessWindowStyle.Hidden;
                psi.CreateNoWindow = true;
                psi.UseShellExecute = true;

                Process proc = Process.Start(psi);
                if (proc != null) { proc.WaitForExit(); }
                try { if (File.Exists(scriptFile)) { File.Delete(scriptFile); } } catch { }
            }
            catch (Exception ex)
            {
                System.Windows.Forms.MessageBox.Show("Error al ejecutar Magic Installer: " + ex.Message, "Magic Installer Error", System.Windows.Forms.MessageBoxButtons.OK, System.Windows.Forms.MessageBoxIcon.Error);
            }
        }
    }
}
"@

$tempCsPath = Join-Path $buildDir "launcher_temp.cs"
[System.IO.File]::WriteAllText($tempCsPath, $csSource, $utf8NoBom)

# 7. Compilar a .exe con csc.exe
Write-Host "Compilando ejecutable standalone Magic_Installer.exe en la raiz..." -ForegroundColor Yellow
$cscArgs = @(
    "/target:winexe",
    "/optimize+",
    "/platform:anycpu",
    "/win32manifest:`"$manifestPath`"",
    "/out:`"$exePath`"",
    "/reference:System.Windows.Forms.dll",
    "/reference:System.dll"
)
if (Test-Path $iconPath) {
    $cscArgs += "/win32icon:`"$iconPath`""
}
$cscArgs += "`"$tempCsPath`""

$exitCode = 1
try {
    $process = Start-Process -FilePath $cscPath -ArgumentList $cscArgs -NoNewWindow -PassThru -Wait
    $exitCode = $process.ExitCode
} finally {
    Remove-Item $tempCsPath, $manifestPath -Force -ErrorAction SilentlyContinue
}

if ($exitCode -eq 0 -and (Test-Path $exePath)) {
    Write-Host "[OK] Compilacion completada con exito: $exePath" -ForegroundColor Green
} else {
    Write-Error "Fallo la compilacion con codigo $exitCode"
}
