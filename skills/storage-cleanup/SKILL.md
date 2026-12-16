---
name: storage-cleanup
description: Frees disk space on a developer's machine (macOS, Windows or Ubuntu). Finds what is filling the disk, with deep knowledge of developer tools (Xcode DerivedData and simulators, Android SDK and emulators, Docker and WSL disks, node_modules, Gradle, JetBrains, package caches, build folders), recommends what is safe to delete, then deletes only what the user approves. Use when the user says their storage is full or growing, asks to free up disk space, find big or large files, find heavy or unused programs, clean caches or build folders, or "remove unnecessary files".
argument-hint: "[quick | large | apps | dev | system | all]"
---

# Storage cleanup

Scan first, recommend second, delete only what the user picks. The scan never deletes anything.

## 1. Detect the platform

- macOS: `uname` prints `Darwin`. Read `references/macos.md`.
- Ubuntu / Debian / other Linux: `uname` prints `Linux`. Read `references/ubuntu.md`.
- Windows: PowerShell is available and `$env:OS` is `Windows_NT`. Read `references/windows.md`.

Read only the reference for the platform you are on.

## 2. Pick the scan

The scan scripts live in `scripts/` next to this file. Each one takes a mode:

| Mode | What it shows |
|---|---|
| `quick` | Disk usage plus the known heavy spots (caches, developer tools, leftovers). Fast. |
| `large` | The largest files on the disk (default over 500 MB) with last-used dates. |
| `apps` | Installed programs by size, with when each was last used where the OS records it. |
| `dev` | Developer caches: Xcode, simulators, Android, Docker, Node, Gradle, JetBrains, pip, and similar. |
| `system` | Logs, temp files, trash, old updates and installers, local snapshots. |
| `all` | Everything above. |

Arguments given with the `/storage-cleanup` command: `$ARGUMENTS`

(Claude Code fills that in. In Codex the skill is started with `$storage-cleanup`, and the line above may still show the unfilled placeholder (a dollar sign and the word ARGUMENTS): then read the mode from the words the user typed after the skill name.)

Choose the mode; do not ask first:

- The skill started with a mode name after it (`/storage-cleanup dev`, `$storage-cleanup dev`; modes: `quick`, `large`, `apps`, `dev`, `system`, `all`) → that mode. Other words after the name count as a request, e.g. `/storage-cleanup biggest files` → `large`.
- The skill started with nothing after it → `all`.
- A general request ("my storage is full", "remove unnecessary files") → `all`.
- "Biggest files" → `large`. "Heavy programs", "apps I don't use" → `apps`. Developer caches → `dev`.

Run it:

- macOS: `bash scripts/scan_macos.sh all`
- Ubuntu: `bash scripts/scan_ubuntu.sh all`
- Windows: `powershell -ExecutionPolicy Bypass -File scripts\scan_windows.ps1 -Mode all`

Tune with `MIN_MB` / `TOP` environment variables (macOS, Ubuntu) or `-MinMB` / `-Top` (Windows). A full scan can take several minutes on a large disk; run it in the background if your environment allows and tell the user it is scanning.

The scripts print what they find. They do not judge it; you do, using the platform reference.

## 3. Recommend

Start with one line of disk status, then one table per group. Number the rows straight through all the tables (1, 2, 3, … not restarting per group) so the user can answer with numbers.

**Free: 143 GB of 926 GB (85% used)**

**✅ Safe to delete: rebuilds itself or nothing uses it (about 70 GB)**

| # | Item | Size | Notes |
|---|---|---|---|
| 1 | Simulator runtimes iOS 17.0, 17.2, 17.4, 17.5 and watchOS 11.2 | ~31 GB | No simulators use them. iOS 18.2 (your iPhone 16) and 26.5 stay. |
| 2 | iPad restore file (`iPad_10.2_2021_27.0…ipsw`) in `~/Library/iTunes` | 9.8 GB | Apple downloads it again if you ever need it. |
| 3 | Xcode DerivedData (`~/Library/Developer/Xcode/DerivedData`) | 19 GB | Xcode's build cache. The next build will be slower. |
| 4 | Old iOS DeviceSupport files for iOS 27.0 beta | ~6 GB | Your phone now runs 27.2.1, so the 27.2.1 files stay. |

**⚠️ Your call: may hold something you want (about 12 GB)**

| # | Item | Size | Notes |
|---|---|---|---|
| 5 | `~/Downloads/old-macbook-backup.zip` | 7.9 GB | Looks like a backup of an old Mac, modified 10 Sep. Gone for good if deleted. |

**🐘 Heavy programs you rarely use**

| # | Program | Size | Notes |
|---|---|---|---|
| 6 | Android Studio | 3.2 GB | Last opened 30 Jul. Uninstall by moving it to the Trash. Its SDK in `~/Library/Android/sdk` is separate and stays. |

End with the total and the question, as its own paragraph:

> Deleting all the safe items frees about 70 GB. Reply with the numbers to delete, e.g. "1, 2, 3".

What each column must say:

- **Item**: name the exact thing, never a category alone. Give versions ("iOS 17.0, 17.2"), the file or folder name, and the path in backticks (shortened with `~`). When one row groups several things, list each with its own size ("JetBrains 18 GB, npm 5.6 GB, Gradle 7.3 GB").
- **Size**: the space it takes on disk now. Use `~` when it is an estimate.
- **Notes**, two parts:
  1. **Why it is safe or why it is the user's call**, with the evidence you checked ("no simulators use them", "your phone runs 27.2.1", "modified 10 Sep", "last opened 30 Jul").
  2. **What stays and what happens afterwards**: what you are deliberately keeping ("iOS 18.2 and 26.5 stay", "volumes are not touched"), and the cost ("the next build will be slower", "re-downloaded on the next install", "gone for good").
  Add any condition that must hold first ("only while no build is running", "close the IDE first").

Rules for the report:

- **Safe** means regenerated automatically or provably unused. Everything personal, irreplaceable, or that you are unsure about goes under **Your call**.
- Programs are only ever offered for uninstall, never as folders to delete.
- A file's date does not tell you whether it is used for virtual disks and VM images (`Docker.raw`, `*.vhdx`, `*.qcow2`, UTM/Parallels/VMware bundles, Android emulator images): their modified date often stays old while they are in use. Check the tool itself before calling one unused (`docker ps -a` / `docker system df`, `wsl -l -v`, the VM app). If you cannot check, say so in the Notes and do not guess an age.
- Leave out anything under 100 MB unless the user asked for detail. Skip a group whose table would be empty.
- After the tables, list in one or two lines what you checked and are leaving alone on purpose (databases, Docker volumes, system files), so the user knows they were not missed.
- If some checks could not run (a command was blocked, no admin rights), say which, and which rows that affects.

Then add this warning, as its own paragraph, every time:

> ⚠️ **Review each row before you reply.** Deleting is permanent: files do not go to the Trash and cannot be recovered. For anything under "Your call" you can reply "back up 5" to compress it into a backup first, or "trash 5" to move it to the Trash instead.

Then stop and wait. Do not delete anything in the same turn as the report.

## 4. Check before deleting

For each item the user picked, check right before deleting it:

- **Builds running?** Do not delete build caches while a build, IDE indexing or package install is running (`pgrep -lf` / `Get-Process`).
- **Git work?** For a project folder or git worktree: `git status --short` is empty and `git rev-list --count <main>..<branch>` is 0. Otherwise tell the user what would be lost and skip it.
- **Release files inside build folders?** Look for `.ipa`, `.aab`, `.apk`, `.xcarchive`, `.exe`, `.msi`, `.dmg` inside a build folder. Keep them and delete around them, or ask.
- **Docker:** never `docker volume prune` or `docker system prune --volumes` without naming the volumes and getting a separate yes. Volumes hold databases.

If a check fails, skip that item and say why. Do not stop the rest.

## 5. Delete

Use the method in the platform reference for each kind of item: the tool's own command when one exists (`xcrun simctl runtime delete`, `docker builder prune`, `apt-get clean`, `winget uninstall`), plain deletion only for caches and files.

- Run commands that need admin (`sudo`, an elevated PowerShell) only if the user approves; otherwise give them the exact command to run.
- Never use wildcards that reach outside the folder you mean to clean. Quote every path.
- Delete exactly what was approved: nothing extra "while you're there".

### Personal files: back up or trash instead of deleting

Rows under **Safe** are deleted for good with the tool's command. Rows under **Your call** are personal or irreplaceable, so do what the user's reply asks:

| Reply | What to do |
|---|---|
| "back up 5" | Compress it into a backup, check the backup, then ask whether to delete the original. |
| "trash 5" | Move it to the Trash / Recycle Bin (macOS: Finder via `osascript`, Ubuntu: `gio trash`, Windows: `Microsoft.VisualBasic.FileIO.FileSystem` with `SendToRecycleBin`). Say that the space only comes back when the Trash is emptied. |
| "5" or "delete 5" | Delete it for good, after the checks in step 4. |

When backing up:

1. **Ask where the backup goes**, and recommend an external drive or a cloud-synced folder. A backup on the same disk only saves what compression saves.
2. **Say first how much it will shrink.** Files that are already compressed (`.zip`, `.gz`, `.dmg`, `.iso`, `.ipsw`, videos, photos, most app bundles) barely shrink: for those, compressing is pointless, so suggest moving them to the external drive instead. Text, SQL dumps, logs, source folders and `.jsonl` data usually shrink to a fifth or less.
3. **Compress**: `tar -czf <dest>/<name>-<YYYY-MM-DD>.tar.gz -C <parent> <name>` (macOS, Ubuntu, and Windows 10+ which ships `tar.exe`). Do not use `Compress-Archive` on Windows PowerShell 5.1 for anything over 2 GB.
4. **Check the backup** before touching the original: `tar -tzf <archive> > /dev/null` must succeed, and the archive must not be empty. If the check fails, keep the original and say so.
5. **Report** the backup's path and size against the original's, then ask: "Delete the original now?" Delete it only on a yes.

Never put a backup inside a folder this cleanup is deleting, and never overwrite an existing file with the same name.

## 6. Report and repair

- Show free space before and after, and what was deleted with sizes.
- Say what will be slower or re-downloaded next time (first build, IDE re-indexing).
- Some caches are not pure caches. After deleting a project's build or dependency folders, restore what the project needs so it still opens and builds. The platform reference lists the known cases (for example Flutter's iOS Swift packages live in `build/ios/SourcePackages`).
- If the user reports an error after cleanup, assume the cleanup caused it until shown otherwise, and fix it.

## Never

- Delete anything without the user's approval in a reply to the report.
- Delete inside system-protected folders (macOS `/System`, Windows `C:\Windows\WinSxS` and `C:\Windows\Installer`, Linux `/usr`, `/var/lib/dpkg`) or remove a program by deleting its folder.
- Delete personal documents, photos, mail, or chat data. Point the user to the app's own cleanup instead.
- Disable SIP, hibernation, the page file, or swap to save space without the user asking for exactly that.
