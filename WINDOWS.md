# Download Butler for Windows 10 and 11 (x64 preview)

## Install

1. Download the Windows x64 artifact from a successful GitHub Actions run on the Windows support branch. GitHub may require signing in. Extract the entire ZIP into a permanent folder.
2. In native-host, run install-windows.cmd as your regular Windows user. It installs the packaged helper under LOCALAPPDATA and registers Chrome and Edge native messaging for your account. No administrator privileges or Python installation are required. The preview executable is unsigned; only run packages built from the trusted repository.
3. In Chrome, open chrome://extensions, enable Developer mode, select Load unpacked, and select the extracted extension folder. For Edge, use edge://extensions (experimental).
4. Disable "Ask where to save each file before downloading" in browser settings. Open the Download Butler popup and confirm native helper version 0.9.0.
5. Keep the unpacked extension folder in place. To update, finish active downloads, replace the package, rerun the installer, and reload the extension.

## Test checklist

- Single Save As, cancellation, batch folder selection, and Show in File Explorer.
- Nested directory download, skip existing files, three concurrent downloads, metadata sidecars and index.
- Local NTFS, mapped SMB drive and direct UNC share; filenames with spaces and Unicode; large files over 4 GB.
- Destination unavailable or full: staging must be preserved and recovery must work.
- Reserved Windows file names are prefixed with an underscore; unsafe directory components are rejected instead of silently changing the directory tree. Long path behavior depends on Windows and the target filesystem.

Automated Windows runner tests do not exercise interactive dialogs or a real Windows 10/11 desktop or SMB share. Those require manual validation before marking this stable.

## Build locally (developers)

Install 64-bit Python 3.12 with Tcl/Tk and run from the repository root:

    python -m pip install pyinstaller==6.16.0
    python -m PyInstaller --clean --noconfirm --onefile --console --name download_butler_host native-host/download_butler_host_v03.py
    Copy-Item dist/download_butler_host.exe native-host/

Run the installer as above. Run Python and JS tests with:

    python -m unittest discover -s native-host/tests -v
    npm test

## Uninstall

Finish active downloads. Remove the unpacked browser extension and run native-host/uninstall-windows.cmd. State, staging files and archived downloads are intentionally preserved. Native state is stored in LOCALAPPDATA\Download Butler.
