# Download Butler for Windows 10 and 11 (x64 preview)

## Install

1. Install Python 3.12 or newer from https://www.python.org/downloads/windows/. Use the normal 64-bit installer/runtime and keep Tcl/Tk enabled. Python's standard library is sufficient; no pip packages are needed.
2. After the new setup package has passed security review, extract its ZIP and double-click Download-Butler-Setup-0.9.2-x64.exe. Run Setup as your regular Windows user. It detects a working Python installation (PythonCore registry registration, then PATH) and refuses to proceed if Python or Tk is missing. It never installs Python itself.
3. Follow the graphical wizard. It installs the two readable Python helper scripts, a small native messaging command launcher pointing at the detected Python executable, the Chrome/Edge registrations, and the extension files.
4. On the Chrome extensions page, enable Developer mode, click Load unpacked, and select:

       %LOCALAPPDATA%\Download Butler\extension

5. Open the popup. The extension version is 0.9.2; the compatible native helper protocol version is 0.9.0. Normal Chrome downloads are unchanged by default.

Chrome requires manual loading of unpacked extensions on personal Windows PCs. No browser security settings or enterprise policies are modified by Setup. Edge registration is experimental.

## Update or uninstall

Finish active transfers before updating. Run Setup again if you move or remove the Python runtime or install a different Python version. Reload the extension in Chrome after updating. To uninstall, remove the extension from Chrome and uninstall Download Butler in Windows Settings > Apps. The Python installation, recovery state and archived downloads are retained.

## Build (developers)

Compile installer/windows/DownloadButler.iss with Inno Setup 6. No PyInstaller build is needed. CI runs cross-platform tests, compiles Setup, tests the installed launcher and uninstall, and records the installer SHA-256. Any artifact is a review candidate, not an approved release. Independent security review and interactive Chrome/Windows 10/11 desktop testing are required before distribution.

The original 0.9.1 frozen-helper installer was detected by Defender as Trojan:Script/Wacatac.B!ml. Its original artifacts remain a separate unresolved investigation. Do not bypass Defender or treat this source-based installer as proof of a false positive.

Test normal Chrome downloads, batch folder selection, recursive downloads, existing-file skips, metadata, local NTFS and SMB paths, large files, cancellation and transfer recovery.
