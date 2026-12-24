# Sets up voice-toggle on Windows: venv, model, a Startup shortcut, then starts it.
# Remove with: .\install.ps1 -Uninstall
param([switch]$Uninstall)
$ErrorActionPreference = 'Stop'
$dir = $PSScriptRoot
$script = Join-Path $dir 'voice-toggle-win.py'
$link = Join-Path ([Environment]::GetFolderPath('Startup')) 'voice-toggle.lnk'

# Stop only this copy's listener
Get-CimInstance Win32_Process -Filter "Name='pythonw.exe'" |
    Where-Object { $_.CommandLine -and $_.CommandLine.Contains($script) } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }

if ($Uninstall) {
    if (Test-Path $link) { Remove-Item $link }
    'Removed from startup and stopped. Delete this folder to remove the rest.'
    return
}

$py = Join-Path $dir 'venv\Scripts\python.exe'
if (-not (Test-Path $py)) { py -3 -m venv (Join-Path $dir 'venv') }
& $py -m pip install -q --disable-pip-version-check -r (Join-Path $dir 'requirements-win.txt')
if ($LASTEXITCODE) { throw 'pip install failed' }

# Download the model now so the first use is not slow
& $py -c "import runpy, sys; runpy.run_path(sys.argv[1])['load_model']()" $script
if ($LASTEXITCODE) { throw 'model download failed' }

$pyw = Join-Path $dir 'venv\Scripts\pythonw.exe'
$s = (New-Object -ComObject WScript.Shell).CreateShortcut($link)
$s.TargetPath = $pyw
$s.Arguments = "`"$script`""
$s.WorkingDirectory = $dir
$s.Save()
Start-Process $pyw -ArgumentList "`"$script`"" -WorkingDirectory $dir
'Done. Press Right Ctrl, speak, press Right Ctrl again. The text is in the clipboard.'
