# ==============================================================================
# Magic Installer - Native Win32/COM Window & Taskbar Icon Helper
# ==============================================================================

if (-not ("MagicInstaller.NativeWindowIcon" -as [type])) {
    Add-Type -TypeDefinition @"
using System;
using System.IO;
using System.Runtime.InteropServices;

namespace MagicInstaller
{
    [StructLayout(LayoutKind.Sequential, Pack = 4)]
    public struct PropertyKey
    {
        public Guid fmtid;
        public uint pid;
        public PropertyKey(Guid f, uint p) { fmtid = f; pid = p; }
    }

    [StructLayout(LayoutKind.Sequential)]
    public struct PropVariant
    {
        public ushort vt, r1, r2, r3;
        public IntPtr p;
        public int p2;
    }

    [ComImport]
    [Guid("886d8eeb-8cf2-4446-8d02-cdba1dbdcf99")]
    [InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    public interface IPropertyStore
    {
        [PreserveSig] int GetCount(out uint cProps);
        [PreserveSig] int GetAt(uint iProp, out PropertyKey pkey);
        [PreserveSig] int GetValue(ref PropertyKey key, out PropVariant pv);
        [PreserveSig] int SetValue(ref PropertyKey key, ref PropVariant pv);
        [PreserveSig] int Commit();
    }

    public static class NativeWindowIcon
    {
        private const ushort VT_LPWSTR = 31;
        private const uint IMAGE_ICON = 1, LR_LOADFROMFILE = 0x0010, WM_SETICON = 0x0080;
        private const int SM_CXICON = 11, SM_CYICON = 12, SM_CXSMICON = 49, SM_CYSMICON = 50;

        [DllImport("shell32.dll", SetLastError = true)]
        private static extern int SetCurrentProcessExplicitAppUserModelID([MarshalAs(UnmanagedType.LPWStr)] string AppID);

        [DllImport("shell32.dll")]
        private static extern int SHGetPropertyStoreForWindow(IntPtr hwnd, ref Guid iid, [Out, MarshalAs(UnmanagedType.Interface)] out IPropertyStore propertyStore);

        [DllImport("ole32.dll")]
        private static extern int PropVariantClear(ref PropVariant pvar);

        [DllImport("user32.dll", CharSet = CharSet.Unicode, SetLastError = true)]
        private static extern IntPtr LoadImage(IntPtr hInst, string lpszName, uint uType, int cxDesired, int cyDesired, uint fuLoad);

        [DllImport("user32.dll")]
        private static extern int GetSystemMetrics(int nIndex);

        [DllImport("user32.dll", CharSet = CharSet.Auto)]
        private static extern IntPtr SendMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);

        [DllImport("user32.dll", SetLastError = true)]
        private static extern bool DestroyIcon(IntPtr hIcon);

        public static void SetAppUserModelId(string appId)
        {
            if (string.IsNullOrEmpty(appId)) return;
            try { SetCurrentProcessExplicitAppUserModelID(appId); } catch { }
        }

        private static void SetStoreString(IPropertyStore store, Guid fmtid, uint pid, string value)
        {
            if (store == null || string.IsNullOrEmpty(value)) return;
            PropertyKey key = new PropertyKey(fmtid, pid);
            PropVariant pv = new PropVariant();
            pv.vt = VT_LPWSTR;
            pv.p = Marshal.StringToCoTaskMemUni(value);
            try { store.SetValue(ref key, ref pv); }
            finally { PropVariantClear(ref pv); }
        }

        public static IntPtr[] ApplyWindowIcons(IntPtr hwnd, string icoPath, string appId, string relaunchIcon, string relaunchCmd, string displayName)
        {
            IntPtr[] handles = new IntPtr[2];
            if (hwnd == IntPtr.Zero) return handles;

            if (!string.IsNullOrEmpty(icoPath) && File.Exists(icoPath))
            {
                int smW = GetSystemMetrics(SM_CXSMICON), smH = GetSystemMetrics(SM_CYSMICON);
                int lgW = GetSystemMetrics(SM_CXICON), lgH = GetSystemMetrics(SM_CYICON);
                if (smW <= 0) smW = 16; if (smH <= 0) smH = 16;
                if (lgW <= 0) lgW = 32; if (lgH <= 0) lgH = 32;
                IntPtr hSmall = LoadImage(IntPtr.Zero, icoPath, IMAGE_ICON, smW, smH, LR_LOADFROMFILE);
                IntPtr hBig = LoadImage(IntPtr.Zero, icoPath, IMAGE_ICON, lgW, lgH, LR_LOADFROMFILE);
                if (hSmall != IntPtr.Zero) { SendMessage(hwnd, WM_SETICON, IntPtr.Zero, hSmall); handles[0] = hSmall; }
                if (hBig != IntPtr.Zero) { SendMessage(hwnd, WM_SETICON, new IntPtr(1), hBig); handles[1] = hBig; }
            }

            Guid iid = new Guid("886d8eeb-8cf2-4446-8d02-cdba1dbdcf99");
            IPropertyStore store = null;
            try
            {
                if (SHGetPropertyStoreForWindow(hwnd, ref iid, out store) == 0 && store != null)
                {
                    Guid fmtid = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3");
                    SetStoreString(store, fmtid, 5, appId);
                    SetStoreString(store, fmtid, 3, relaunchIcon);
                    SetStoreString(store, fmtid, 4, displayName);
                    if (!string.IsNullOrEmpty(relaunchCmd)) SetStoreString(store, fmtid, 2, relaunchCmd);
                    store.Commit();
                }
            }
            catch { }
            finally { if (store != null) { try { Marshal.ReleaseComObject(store); } catch { } } }
            return handles;
        }

        public static void DestroyIconSafe(IntPtr hIcon) { if (hIcon != IntPtr.Zero) { try { DestroyIcon(hIcon); } catch { } } }
    }
}
"@
}

$Script:WindowIconHandles = @()
$Script:AppUserModelId = "CristianHaro.MagicInstaller.Desktop"
$Script:ResolvedAppIconPath = $null

function Initialize-AppUserModelId {
    [MagicInstaller.NativeWindowIcon]::SetAppUserModelId($Script:AppUserModelId)
}

function Resolve-AppIconPath {
    if (-not [string]::IsNullOrWhiteSpace($Script:EmbeddedIconIcoBase64)) {
        try {
            $tempDir = Join-Path $env:TEMP "MagicInstaller"
            if (-not (Test-Path $tempDir)) { New-Item -ItemType Directory -Path $tempDir -Force | Out-Null }
            $outPath = Join-Path $tempDir "magic_installer.ico"
            [System.IO.File]::WriteAllBytes($outPath, [System.Convert]::FromBase64String($Script:EmbeddedIconIcoBase64))
            if (Test-Path $outPath) { return [System.IO.Path]::GetFullPath($outPath) }
        } catch { }
    }
    $candidates = @()
    if ($PSScriptRoot) {
        $candidates += (Join-Path $PSScriptRoot "..\..\assets\icon.ico")
        $candidates += (Join-Path $PSScriptRoot "..\assets\icon.ico")
    }
    $candidates += (Join-Path (Get-Location).Path "assets\icon.ico")
    $candidates += (Join-Path $env:TEMP "MagicInstaller\magic_installer.ico")
    foreach ($candidate in $candidates) {
        if ($candidate -and (Test-Path $candidate)) { return [System.IO.Path]::GetFullPath($candidate) }
    }
    return $null
}

function Apply-WindowTaskbarIcon {
    param($Window)
    if ($null -eq $Window) { return }
    $iconPath = Resolve-AppIconPath
    $Script:ResolvedAppIconPath = $iconPath
    if ($iconPath -and (Test-Path $iconPath)) {
        try {
            $bytes = [System.IO.File]::ReadAllBytes($iconPath)
            $ms = New-Object System.IO.MemoryStream(,$bytes)
            try {
                $frame = [System.Windows.Media.Imaging.BitmapFrame]::Create($ms, [System.Windows.Media.Imaging.BitmapCreateOptions]::None, [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
                if ($frame.CanFreeze) { $frame.Freeze() }
                $Window.Icon = $frame
            } finally { $ms.Dispose() }
        } catch { }
    }
    $Window.Add_SourceInitialized({
        param($sender, $e)
        $hwnd = (New-Object System.Windows.Interop.WindowInteropHelper($sender)).Handle
        $path = $Script:ResolvedAppIconPath
        $exePath = $env:MAGIC_INSTALLER_EXE_PATH
        $hasExe = (-not [string]::IsNullOrWhiteSpace($exePath)) -and (Test-Path $exePath)
        $relaunchIcon = if ($hasExe) { "$exePath,0" } elseif ($path) { "$path,0" } else { "" }
        $relaunchCmd = if ($hasExe) { "`"$exePath`"" } else { "" }
        $Script:WindowIconHandles = [MagicInstaller.NativeWindowIcon]::ApplyWindowIcons($hwnd, $path, $Script:AppUserModelId, $relaunchIcon, $relaunchCmd, "Magic Installer")
    })
    $Window.Add_Closed({
        foreach ($h in $Script:WindowIconHandles) {
            if ($null -ne $h) { [MagicInstaller.NativeWindowIcon]::DestroyIconSafe([IntPtr]$h) }
        }
        $Script:WindowIconHandles = @()
    })
}
