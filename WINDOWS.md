# Download Butler for Windows 10 and 11 (x64 preview)

## Install

1. Download the Windows Setup artifact from a successful [GitHub Actions run](https://github.com/peclark1/download-butler/actions), extract the ZIP, and double-click Download-Butler-Setup-0.9.1-x64.exe. GitHub may require sign-in. The unsigned preview may trigger SmartScreen; verify the source before running it.
2. Follow the setup wizard as your regular Windows user. No administrator rights, Python, Git, or PowerShell commands are needed.
3. The final screen can open Chrome and the extension folder. At chrome://extensions enable Developer mode, click Load unpacked, and select the folder below (paste the path into the folder picker):

       %LOCALAPPDATA%\Download Butler\extension

4. Open the Download Butler popup. The native helper should report 0.9.0. The extension reports 0.9.1. Ordinary Chrome downloads stay unmanaged by default.

Chrome requires manual approval of unpacked extensions on personal Windows PCs. We do not alter enterprise policies or browser security settings. Edge native messaging is registered too; Edge extension loading is experimental.

The installed files remain in LOCALAPPDATA\Download Butler. You may delete the downloaded installer ZIP once setup succeeds.

## Update or uninstall

Finish active transfers before updating. Run the newer installer, then reload Download Butler in chrome://extensions. To uninstall, remove the extension from Chrome and choose Download Butler in Windows Settings > Apps. Recovery state and archived downloads are intentionally preserved.

## Developer build

Build the helper with 64-bit Python 3.12 and PyInstaller 6.16.0 as before:

    python -m pip install pyinstaller==6.16.0
    python -m PyInstaller --clean --noconfirm --onefile --console --name download_butler_host native-host/download_butler_host_v03.py

Compile installer/windows/DownloadButler.iss with Inno Setup 6. The executable is written to installer-output. CI builds and smoke-tests the installer; an interactive Chrome/Windows 10 or 11 desktop test is still required.

Test normal Chrome downloads, batch folder selection, nested directories, skipping existing files, metadata, local NTFS and mapped/UNC SMB paths, large files, cancellation and recovery. The older command-script installer remains available for developer packages.
