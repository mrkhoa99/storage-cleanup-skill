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

Choose the mode; do not ask first:

- `/storage-cleanup` with a mode name (`quick`, `large`, `apps`, `dev`, `system`, `all`) → that mode. Other words after the command count as a request, e.g. `/storage-cleanup biggest files` → `large`.
- `/storage-cleanup` with nothing after it → `all`.
- A general request ("my storage is full", "remove unnecessary files") → `all`.
- "Biggest files" → `large`. "Heavy programs", "apps I don't use" → `apps`. Developer caches → `dev`.

Run it:

- macOS: `bash scripts/scan_macos.sh all`
- Ubuntu: `bash scripts/scan_ubuntu.sh all`
- Windows: `powershell -ExecutionPolicy Bypass -File scripts\scan_windows.ps1 -Mode all`

Tune with `MIN_MB` / `TOP` environment variables (macOS, Ubuntu) or `-MinMB` / `-Top` (Windows). A full scan can take several minutes on a large disk; run it in the background if your environment allows and tell the user it is scanning.

The scripts print what they find. They do not judge it; you do, using the platform reference.

## 3. Recommend

Group every finding into one numbered list so the user can answer with numbers:

```
Free: 143 GB of 926 GB

✅ Safe to delete — rebuilds itself or nothing uses it (~70 GB)
  1. Unused simulator runtimes (iOS 17.x)   31 GB   no simulators use them
  2. JetBrains caches                       18 GB   rebuilt when the IDE opens

⚠️ Your call — may hold something you want (~12 GB)
  3. Downloads/old-backup.zip              7.9 GB   not opened since 10 Sep

🐘 Heavy programs you rarely use
  4. Android Studio                        4.1 GB   last opened 5 months ago

Reply with the numbers to delete, e.g. "1, 2, 4".
```

Rules for the list:

- Give a reason for every item: why it is unnecessary, and what happens if it is deleted (rebuilds on next build, re-downloads when needed, gone for good).
- **Safe** means regenerated automatically or provably unused. Everything personal, irreplaceable, or that you are unsure about goes under **Your call**.
- Programs are only ever offered for uninstall, never as folders to delete.
- A file's date does not tell you whether it is used for virtual disks and VM images (`Docker.raw`, `*.vhdx`, `*.qcow2`, UTM/Parallels/VMware bundles, Android emulator images): their modified date often stays old while they are in use. Check the tool itself before calling one unused (`docker ps -a` / `docker system df`, `wsl -l -v`, the VM app). If you cannot check, say so and do not guess an age.
- Leave out anything under 100 MB unless the user asked for detail.
- Mention items you checked and are leaving alone on purpose (databases, Docker volumes, system files) in one short line so the user knows they were not missed.
- End with the total that the safe group would free, and the question.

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
