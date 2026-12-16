# storage-cleanup

A Claude Code skill that finds what is filling your disk and cleans it up safely, on **macOS, Windows and Ubuntu**.

You don't need special words. Just ask:

> "My Macbook storage is increasing recently. Can you check big size files and remove the unnessary files?"

On my Mac that one prompt took free space from **143 GB to 263 GB**.

![Demo: the prompt, a numbered list of what is safe to delete, the reply "1, 2, 3, 4, 5, 6, 8", safety checks, and free space going from 143 GB to 263 GB](assets/demo.gif)

<sub>A replay of that real session: the items, sizes and result are from it; paths are shortened.</sub>

## What it does

1. **Scans** your disk with a read-only script. The scan never deletes anything.
2. **Recommends** a numbered list, with a reason and a size for every item:
   ```
   ✅ Safe to delete: rebuilds itself or nothing uses it (~70 GB)
     1. Unused simulator runtimes (iOS 17.x)   31 GB   no simulators use them
     2. JetBrains caches                       18 GB   rebuilt when the IDE opens

   ⚠️ Your call: may hold something you want (~12 GB)
     3. Downloads/old-backup.zip              7.9 GB   not opened since 10 Sep

   🐘 Heavy programs you rarely use
     4. Android Studio                        4.1 GB   last opened 5 months ago

   Reply with the numbers to delete, e.g. "1, 2, 4".
   ```
3. **Waits** for you to pick. Nothing is deleted until you reply.
4. **Checks** each pick right before deleting: running builds, uncommitted git work, release files inside build folders.
5. **Deletes** with each tool's own command where one exists (`xcrun simctl runtime delete`, `apt-get clean`, `winget uninstall`, `docker builder prune`).
6. **Repairs** what a cleanup can break, such as Xcode packages after a Flutter build folder is removed, and shows free space before and after.

## What it looks at

| Option | You can ask for |
|---|---|
| Quick scan | "What's using my space?" |
| Largest files | "Show me the biggest files on my computer" |
| Heavy programs | "Which apps are taking the most space?" |
| Developer caches | Xcode, simulators, Android, Docker, npm/yarn/pnpm, Gradle, JetBrains, pip, Go, Cargo |
| System leftovers | Logs, temp files, trash, old updates, installers in Downloads, old kernels and snaps (Linux), Windows Update cache (Windows) |
| Full report | All of the above |

## What it never does

- Delete anything you didn't pick from the list.
- Remove a program by deleting its folder. It uses the uninstaller or package manager.
- Touch system-protected folders (`/System`, `C:\Windows\WinSxS`, `/usr`), Docker volumes (your databases), photos, mail, chat data or iCloud Drive.
- Run `sudo` or admin commands without asking. If you'd rather run them yourself, it gives you the exact command.

## Install

In Claude Code:

```
/plugin marketplace add mrkhoa99/storage-cleanup-skill
/plugin install storage-cleanup@storage-cleanup
```

Or copy the skill folder by hand:

```bash
git clone https://github.com/mrkhoa99/storage-cleanup-skill
cp -r storage-cleanup-skill/skills/storage-cleanup ~/.claude/skills/
```

## Run a scan yourself

The scan scripts also work on their own, without Claude:

```bash
bash skills/storage-cleanup/scripts/scan_macos.sh quick      # macOS
bash skills/storage-cleanup/scripts/scan_ubuntu.sh all       # Ubuntu / Debian
```
```powershell
powershell -ExecutionPolicy Bypass -File skills\storage-cleanup\scripts\scan_windows.ps1 -Mode all   # Windows
```

Modes: `quick`, `large`, `apps`, `dev`, `system`, `all`. Change the large-file threshold with `MIN_MB=1000` (or `-MinMB 1000` on Windows).

## Status

| Platform | Tested |
|---|---|
| macOS (Apple Silicon) | ✅ on a real machine |
| Ubuntu 24.04 | ✅ in Docker |
| Windows 10/11 | ⚠️ script logic tested in PowerShell on Linux; registry, disk and Store-app parts need a real Windows test |

Issues and pull requests are welcome, especially for paths this misses on your machine.

## License

MIT
