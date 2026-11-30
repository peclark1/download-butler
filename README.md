# Download Butler 0.9.2 — macOS, Ubuntu and Windows preview

Download Butler is a Chrome extension plus a small local native helper for explicit batch downloads. Ordinary Chrome downloads are left alone by default. Enable **Manage ordinary single-file downloads (optional)** in the popup only if you want the original native Save As workflow described below:

1. A normal Chrome-managed download starts.
2. Download Butler shows a native macOS **Save As** dialog before Chrome chooses the filename.
3. The dialog starts in the folder where you last saved a file.
4. You may navigate anywhere macOS can save: another folder, mounted disk, network volume, etc., and you may rename the file.
5. Chrome downloads the bytes to a short temporary staging filename under its configured Downloads directory.
6. When Chrome reports the download complete, the native helper moves the file to the destination you selected.
7. That destination folder becomes the starting folder for the next Save As dialog.

The extension also has an optional **remember a folder per website** mode.




## New in 0.3.1: section/header capture

For selection downloads, Download Butler now records the nearest meaningful page heading for each selected link as `section_title`. This is intended for archive pages where many files belong to a named group such as a magazine, computer model, software family, or document section. The heading does not need to be part of the text selection; Butler looks backward from each selected link for the nearest semantic heading (`h1`–`h6`, ARIA heading, or table caption) and has a conservative fallback for older pages that use bold/enlarged blocks instead of semantic heading tags.

The batch confirmation page shows the detected section before downloading, and the value is written to each `.download-info.md` sidecar and to `Download Butler Index.md`. For example, files selected under a **Popular Electronics** heading will carry `section_title: "Popular Electronics"`.

## New in 0.3.0: durable download metadata

Download Butler now preserves provenance alongside managed downloads instead of leaving useful page information behind in the browser. By default it writes **both** a per-file metadata sidecar and a human-readable folder index.

For a file named `KIMVol0001.pdf`, Butler creates:

```text
KIMVol0001.pdf
KIMVol0001.pdf.download-info.md
Download Butler Index.md
```

The sidecar is the authoritative metadata record. It uses YAML front matter followed by ordinary readable Markdown. The current schema is identified by:

```yaml
download_butler_metadata_version: 2
```

Metadata includes the final filename, download timestamp, file size, source page title and URL, the nearest section/header title, original file URL, link text/title, nearby page context, and batch identifier when applicable. The downloaded file itself is never modified.

`Download Butler Index.md` is regenerated from the sidecars in the destination directory. It contains a compact table plus detailed source information for each Butler-managed file. This makes the metadata useful even without the extension and also gives archival/catalog software a stable format to consume.

For **selection/batch downloads**, v0.3.0 captures richer page context. Butler looks at the nearest table row, list item, paragraph, definition item, figure caption, or immediate parent surrounding each selected link and stores a compact version of that text. The confirmation page displays that context before the batch starts. This is particularly useful on archive and documentation pages where a cryptic filename is accompanied by a useful human description.

For ordinary one-at-a-time downloads, Butler still creates metadata, using the direct download URL and Chrome referrer information available for that download. Link text/page context is richer for the selection workflow because Butler is explicitly allowed to inspect the selected page after the context-menu action.

The metadata format is intentionally plain-text and portable so it can be consumed later by tools such as a collection catalog or web navigator. Sidecars should generally move with their corresponding files; if `Download Butler Index.md` is lost, it can be regenerated from the sidecars.

## New in 0.2.0: download all links in a selection

Download Butler now has a batch-download workflow for pages that contain lists of file links:

1. Select the lines/links you want on the web page.
2. Control-click/right-click the selection.
3. Choose **Download links in selection with Butler…**.
4. Butler opens a confirmation tab listing every HTTP/HTTPS link that intersects the selection.
5. Uncheck anything you do not want and optionally edit the proposed filenames.
6. Click **Choose Folder & Download**.
7. Choose the destination directory once.
8. Chrome downloads the whole batch and Butler moves each completed file into that directory.

The selection scan uses Chrome's temporary `activeTab` permission, granted by the explicit context-menu click. The extension does **not** request permanent access to every web page. Bare `http://` or `https://` URLs in selected text are recognized in addition to normal `<a href>` links.

For batch downloads, existing destination names are not overwritten silently. Butler chooses `name (1).ext`, `name (2).ext`, and so on when needed. The confirmation page intentionally shows the URL and makes the guessed filename editable because some sites use download URLs whose eventual server filename cannot be known before the request starts.

## 0.1.3 pending-download race fix

v0.1/v0.1.1 stored every active download inside one shared `pending` object in Chrome local storage. A completed download could read that object, another download could then add itself, and the first download's cleanup could finally write its stale copy back -- deleting the newer download's destination ticket. The newer file would then complete in Chrome's staging area instead of being moved to the selected destination.

v0.1.3 stores each active download under its own storage key (`pendingDownload:<id>`), so completion of one download cannot erase another download's state. It can also read and clean the old shared format so an in-flight v0.1.1 download is not abandoned during an update.

Download Butler also no longer silently lets Chrome continue to the ordinary Downloads folder when the native Save As helper fails. The download is cancelled instead and the toolbar icon gets an `!` badge; the actual error is shown in the popup. This makes destination failures visible rather than looking like Butler ignored the selected folder.

## 0.1.1 focus fix

The macOS Save As panel is now hosted in **Google Chrome's application context** and Chrome is explicitly activated immediately before the panel is shown. This fixes the case where a Control-click/context-menu download opened the panel visually but left keyboard focus behind on Chrome's context menu.

The filename field remains available for immediate editing, while **Save** remains the panel's default action, so pressing Return should save without first clicking the dialog. This approach does not require Accessibility permissions or simulated keystrokes.


## Metadata controls

Metadata is optional in v0.3.3:

- **Single-file downloads:** metadata is OFF by default and can be enabled with **Save metadata for single-file downloads** in the extension popup.
- **Batch downloads:** the confirmation page has a **Save metadata + folder index** checkbox. It defaults ON and remembers your last batch choice.

Disabling metadata does not change the normal save/move workflow; it only skips creation of the `.download-info.md` sidecar and `Download Butler Index.md`.

## Why there is a native helper

Chrome's downloads API lets an extension change a download filename only *relative to Chrome's configured Downloads directory*. It does not let an extension directly name an arbitrary absolute path elsewhere on the computer. The helper provides the native Save As window and performs the final local file move.

Chrome still performs the actual HTTP download. That means cookies, authenticated downloads, redirects, POST-generated downloads, blob downloads, and Chrome's normal download security behavior remain Chrome's responsibility.

## Install on macOS

### 1. Install the native helper

From Terminal, `cd` into this project's `native-host` directory and run:

```bash
./install-macos.sh
```

The prototype uses Python 3 for the native-messaging process. The installer records the absolute path to your Python executable so Chrome does not depend on its GUI-process `PATH`.

### 2. Load the Chrome extension

1. Open `chrome://extensions`.
2. Enable **Developer mode**.
3. Click **Load unpacked**.
4. Select this project's `extension` directory.
5. The extension ID should be:

   `dgapakllfejieilepaagdcidcjempiml`

The fixed development ID is intentional; the native messaging host is allowed to accept messages only from this extension ID.

### 3. Choose Chrome's Save As preference

For normal downloads, set **Chrome Settings → Downloads** according to your preference. If you opt into Butler's single-file management, turn OFF:

**Ask where to save each file before downloading**

In optional single-file mode, Download Butler supplies the prompt instead. Leaving Chrome's setting on may result in a second Chrome Save As dialog for the staging file. Explicit Butler batches use Chrome's download API with saveAs disabled.

### 4. Test it

Download a small file from a web page using Chrome's usual download workflow. Verify Butler does not prompt or rename it by default. Then use the Butler context menu on a small selection and verify the files arrive in the chosen folder.

Click the Download Butler toolbar icon to see:

- native-helper connection status
- the last-used folder
- recent managed downloads
- a **Reveal** button for recent files
- enable/disable setting
- per-website folder-memory setting
- Chrome download-history cleanup setting

## What happens to Chrome's download history?

By default, Download Butler removes the completed entry from Chrome's download history after moving it. This is because Chrome only knows the temporary staging path and would otherwise retain a stale **Open** action pointing to a file that has moved.

Download Butler keeps its own short recent-download list in the extension popup. You can turn Chrome-history cleanup off from the popup if you prefer.

## Failure behavior

The design favors not losing downloads:

- If the native helper cannot be contacted before a download starts, the extension records the error, shows an `!` badge, and cancels that download rather than silently saving it to Chrome's default Downloads folder.
- If you cancel Download Butler's Save As dialog, the Chrome download is cancelled.
- If the final move fails, the staging file is left in place under Chrome's Downloads directory and the error is shown in the extension popup.

The current staging layout uses a short temporary filename directly in Chrome's configured Downloads directory, for example:

```text
<Chrome Downloads>/DownloadButler-123-a82f19c401be.pdf
```

The temporary file is moved to the selected destination as soon as Chrome reports it complete.

## Privacy / security

Everything is local. There is no server and no telemetry.

The helper's native-host manifest permits messages only from the Download Butler extension ID. Each selected destination also creates a one-time authorization ticket; the helper checks that the completed file is inside Download Butler's staging tree and corresponds to that approved download before moving it.

State is stored locally at:

```text
~/Library/Application Support/Download Butler/state.json
```

It contains folder history, optional per-site folder choices, and short-lived authorization tickets. It does not contain downloaded file contents.

## Current scope

The native Save As, folder chooser and Reveal UI support macOS, Linux and the Windows x64 preview; batch and metadata code is shared.

Good next steps are:

- teach collection/catalog web tools to recognize `*.download-info.md` and show the provenance beside the corresponding file

- Windows x64 native helper and graphical installer (preview)
- Linux: Zenity backend and installer implemented in v0.5.0
- favorite destination folders in the popup
- a recent-folder chooser in the Save workflow
- rules by domain and/or extension
- optional "use the last folder without asking" mode
- optional subfolder rules such as `PDF → Documentation` or `.img/.imd → Disk Images`
- destination rules that can still be overridden by the Save As dialog

## Uninstall the macOS helper

Run:

```bash
./uninstall-macos.sh
```

Then remove the unpacked extension from `chrome://extensions`.

The uninstall script intentionally leaves your saved folder-history state in place. Delete `~/Library/Application Support/Download Butler` if you also want to remove that data.


## v0.1.3 macOS staging fix

v0.1.3 changes the Chrome staging strategy after macOS Chrome reported `Invalid filename` for the earlier hidden `.download-butler/<id>/...` path. New downloads now use one short ASCII staging filename directly in Chrome's configured Downloads directory. The native helper generates that unpredictable filename and binds it to the one-time move ticket.

It also checks the download state before attempting cancellation, avoiding the secondary `Download must be in progress` extension error.

## Recursive Apache directory downloads (v0.4.0)

Select links on an Apache autoindex page and open the usual batch review. Parent and sorting links are excluded automatically. Enable **Recursively download directories**, then click **Scan selected directories** and grant site access when prompted. Review the discovered files and uncheck unwanted entries before choosing the destination. The selected directory name and nested folders are preserved, with optional metadata sidecars and indexes in each containing folder. Disable recursion to download the listing as an ordinary link instead.

Update both the extension and native helper (rerun `native-host/install-macos.sh`, then reload the unpacked extension). Discovery is limited to Apache indexes, same-origin descendants, 32 levels, 250 directories and 250 files per batch. Redirected listings and failed scans stop before downloads start. Empty folders are not preserved. Public listings only (discovery omits cookies). Site access is requested only on scan.

Manual regression checks: select an Apache listing containing files, a nested directory, parent and sort links; confirm only direct files and folders are initially shown; scan and verify nested filenames, uncheck one, download with metadata on/off, verify destination hierarchy and per-folder indexes. Test denied permission, failed listing, a parent/sibling link, and a symlink in the local destination. Verify an ordinary non-index batch still works.

## Install on Ubuntu (v0.5.0)

Use a graphical desktop session and regular (non-Snap/non-Flatpak) Google Chrome or Chromium. On Ubuntu 24.04, install the dependencies:

```sh
sudo apt install python3 zenity xdg-utils
./native-host/install-linux.sh
```

Run the installer as your desktop user, not with sudo. Open chrome://extensions, enable Developer mode, and load the repository's extension directory (or reload an existing copy). Confirm the extension ID is dgapakllfejieilepaagdcidcjempiml. Keep Chrome's Ask where to save each file before downloading setting at your preferred value unless you opt into Butler's single-file management. Check native helper status in the extension popup. State is stored in the XDG configuration directory under download-butler. Snap and Flatpak browsers have different sandbox and native messaging constraints and are not supported by this installer.

Zenity supplies Save As and folder selection dialogs. Reveal uses the freedesktop file manager interface when available, otherwise opens the containing folder via xdg-open. The existing recursive batch, metadata and remembered destination functionality is unchanged. To uninstall the helper while keeping history, run ./native-host/uninstall-linux.sh.

Manual acceptance checks: status shows Linux and 0.5.0; single Save As and cancel; flat and recursive batch including nested directories; metadata on/off; remembered folder; reveal; mounted share; macOS regression. These checks require a real desktop and browser.

## Batch concurrency (v0.6.0)

Set **Maximum concurrent downloads** in the existing batch review. The default is 3; enter any positive whole number or 0 for unlimited. The preference is remembered. The limit applies per batch (not across batches or ordinary single downloads). A slot remains occupied until the native helper saves the file. Queue status displays queued, active, saved and failed counts; closing the review tab does not stop transfers. Queue records are persisted and reconciled after browser/worker restart; an ambiguous interrupted launch is marked failed rather than duplicated. Interrupted transfers are not automatically retried. Native tickets retain their existing 24-hour expiry, so very long batches or shutdowns can require a new batch. The existing 250-file selection limit remains. Update both native helper and extension before using recursive batches.

Manual tests: use a slow directory with at least 5 files, verify 3 active by default and a new transfer starts as one finishes; repeat with 1, 7 and 0; close review tab; restart browser; interrupt a transfer; verify final paths and metadata. Automated policy tests: node --test tests/queue-policy.test.mjs (Node 22+).

## Reliable network-share transfers (v0.7.0)

Completed browser downloads are copied as bytes into a uniquely named sibling .part file, verified by SHA-256, and published by a same-directory rename. No filesystem metadata copying is required. The original staging file is retained until a verified transfer receipt is saved. Existing batch destinations are never deliberately overwritten; identical existing data can be adopted, and differing data is reported as a conflict. A single-file Save As can still explicitly approve replacing an existing file. Pending destinations are reserved across batches and native state is protected by a process-owned flock on macOS/Linux rather than a stale directory timeout. Outstanding tickets no longer expire. Transfer failures retain their staging paths and errors; the popup's Retry completed transfers button retries available completed Chrome downloads without starting new downloads. Missing/interrupted browser downloads require separate investigation. A real GVFS SMB desktop test is still required; third-party writers should not change destinations during publication. The concurrency default remains three. Run native tests with python3 -m unittest discover -s native-host/tests and queue tests with node --test tests/*.test.mjs.

## Skip existing files (v0.8.0)

Batch downloads now default to Skip existing files. The native helper checks the exact requested destination (including relative directories) before creating a ticket or starting a browser download. Existing nonempty regular files are reported as skipped, without reading their contents or updating metadata. Zero-byte files, nonregular destinations, and missing destinations reserved by an outstanding ticket are reported as blocked, not successful skips. A completely skipped batch is successful with zero downloads. Uncheck Skip existing files to use the previous renamed-copy behavior; the preference is remembered. No existing destination is deleted by this policy. Skipping is based on presence, not validation of remote size or archive integrity. Source filenames ending in .1 or .2 are treated literally. Update both extension and native helper before use.

## Ordinary downloads are opt-in (v0.8.1)

Existing installations default to batch-only management even if the main enable checkbox was previously checked. Browser-initiated downloads never claim Butler batch reservations based on a matching URL. The optional single-file setting is separate from the main enable switch, which also controls batch downloads. Chrome's own download preferences apply to ordinary downloads. The v0.8.0 native helper remains compatible; reload the extension to update. Previously managed pending downloads remain recoverable. Browser-level verification of the optional native Save As rename flow is still required.

## Windows installer (x64 preview)

See [WINDOWS.md](WINDOWS.md) for Setup.exe. Python 3.12+ with Tcl/Tk is required; no Git, third-party Python packages or administrator access is required. The wizard detects an installed Python interpreter, installs the readable helper scripts and extension files, registers native messaging, and guides the one-time Chrome Load unpacked step. Ordinary downloads remain unmanaged by default.

The 0.9.2 preview no longer packages a frozen Python executable. The earlier 0.9.1 setup artifact was flagged by Microsoft Defender and remains under investigation. Do not restore, distribute or run the flagged artifact. A different architecture is not evidence that the detection was incorrect; any new installer must be reviewed and scanned before distribution.
