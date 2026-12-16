# storage-cleanup

An AI agent skill **for developers**, for **Claude Code** and **Codex**. It finds the disk space your dev tools quietly eat (Xcode and simulators, Android, Docker, `node_modules`, Gradle, JetBrains, package caches, build folders) and cleans it up safely on **macOS, Windows and Ubuntu**.

> [!WARNING]
> **This skill deletes files, and deleting is permanent.** Review every row of the report before you reply with numbers: approved items are deleted for good, not moved to the Trash. For anything personal, reply "back up 5" to compress it into a backup first, or "trash 5" to move it to the Trash. Keep a recent backup of your computer (Time Machine, File History, or similar) before any big cleanup. You use it at your own risk; see the [license](LICENSE).

## Who it's for

Developers whose disk keeps filling up from builds, SDKs, emulators and containers. It knows which of those rebuild themselves, which ones nothing uses any more, and what to check before deleting: running builds, uncommitted git work, release files in build folders, Docker volumes. It also checks the usual non-developer spots (Downloads, trash, big apps), but developer tools are where it saves the most.

You don't need special words. Just ask:

> "My Macbook storage is increasing recently. Can you check big size files and remove the unnessary files?"

On my Mac that one prompt took free space from **143 GB to 263 GB**.

![Demo: typing /storage-cleanup, a numbered list of what is safe to delete, the reply "1, 2, 3, 4, 5, 6, 8", safety checks, and free space going from 143 GB to 263 GB](assets/demo.gif)

<sub>A replay of that real session, started with the <code>/storage-cleanup</code> command: the items, sizes and result are from it; paths are shortened.</sub>

## What it does

1. **Scans** your disk with a read-only script. The scan never deletes anything.
2. **Recommends** what to delete in numbered tables. Every row names the exact item and its path, its size, why it is safe (or why it is your call), what stays, and what happens next time:

   **✅ Safe to delete: rebuilds itself or nothing uses it**

   | # | Item | Size | Notes |
   |---|---|---|---|
   | 1 | Simulator runtimes iOS 17.0, 17.2, 17.4, 17.5 and watchOS 11.2 | ~31 GB | No simulators use them. iOS 18.2 (your iPhone 16) and 26.5 stay. |
   | 2 | Xcode DerivedData (`~/Library/Developer/Xcode/DerivedData`) | 19 GB | Xcode's build cache. The next build will be slower. |
   | 3 | Docker build cache, unused images and stopped containers | ~21 GB | Volumes are **not** touched, so database data is safe. |

   **⚠️ Your call: may hold something you want**

   | # | Item | Size | Notes |
   |---|---|---|---|
   | 4 | `~/Downloads/old-macbook-backup.zip` | 7.9 GB | Looks like a backup of an old Mac, modified 10 Sep. Gone for good if deleted. |

   > Reply with the numbers to delete, e.g. "1, 2, 3".
3. **Waits** for you to pick. Nothing is deleted until you reply. For personal files you can ask for a compressed backup (`back up 5`) or the Trash (`trash 5`) instead of deleting.
4. **Checks** each pick right before deleting: running builds, uncommitted git work, release files inside build folders.
5. **Deletes** with each tool's own command where one exists (`xcrun simctl runtime delete`, `apt-get clean`, `winget uninstall`, `docker builder prune`).
6. **Repairs** what a cleanup can break, such as Xcode packages after a Flutter build folder is removed, and shows free space before and after.

## Usage

In Claude Code, type the command:

```
/storage-cleanup            full report (same as "all")
/storage-cleanup quick      fast summary of the usual heavy spots
/storage-cleanup dev        developer caches and build folders only
/storage-cleanup large      biggest files on the disk
/storage-cleanup apps       installed programs by size
/storage-cleanup system     logs, temp files, trash, old updates
```

In Codex, type `$storage-cleanup` instead, with the same modes: `$storage-cleanup dev`.

Or just ask in your own words, like the prompt above. The skill starts by itself.

## What it looks at

| Option | You can ask for |
|---|---|
| Developer caches | Xcode DerivedData, simulator runtimes and devices, DeviceSupport, Android SDK images and emulators, Docker, WSL disks, npm/yarn/pnpm/bun, Gradle, Maven, CocoaPods, SwiftPM, pip/uv, Go, Cargo, JetBrains, Playwright, `node_modules`, `.venv`, `build` and `target` folders |
| Largest files | "Show me the biggest files on my computer" |
| Heavy programs | "Which apps are taking the most space?" |
| System leftovers | Logs, temp files, trash, installers in Downloads, old kernels and snaps (Linux), Windows Update cache (Windows) |
| Quick scan | "What's using my space?" |
| Full report | All of the above |

## What it never does

- Delete anything you didn't pick from the list.
- Remove a program by deleting its folder. It uses the uninstaller or package manager.
- Touch system-protected folders (`/System`, `C:\Windows\WinSxS`, `/usr`), Docker volumes (your databases), photos, mail, chat data or iCloud Drive.
- Run `sudo` or admin commands without asking. If you'd rather run them yourself, it gives you the exact command.

## Install

Works with Claude Code and Codex. Both use the same skill folder, so they get the same scans and the same report. Click your tool to open its guide.

<details>
<summary><b>Claude Code</b></summary>

![Installing: claude plugin marketplace add, claude plugin install, then typing /storage-cleanup in Claude Code](assets/install-claude-code.gif)

From your terminal:

```bash
claude plugin marketplace add mrkhoa99/storage-cleanup-skill
claude plugin install storage-cleanup@storage-cleanup
```

Or inside Claude Code:

```
/plugin marketplace add mrkhoa99/storage-cleanup-skill
/plugin install storage-cleanup@storage-cleanup
```

Then type `/storage-cleanup`, or just ask about your disk space.

Or copy the skill folder by hand:

```bash
git clone https://github.com/mrkhoa99/storage-cleanup-skill
cp -r storage-cleanup-skill/skills/storage-cleanup ~/.claude/skills/
```

To update later:

```bash
claude plugin marketplace update storage-cleanup
claude plugin update storage-cleanup@storage-cleanup
```

</details>

<details>
<summary><b>Codex</b></summary>

![Installing for Codex: git clone, link the skill into ~/.agents/skills, then typing $storage-cleanup in Codex](assets/install-codex.gif)

Codex reads skills from `~/.agents/skills`. Clone the repo and link the skill folder there, so a `git pull` later updates it:

```bash
git clone https://github.com/mrkhoa99/storage-cleanup-skill ~/storage-cleanup-skill
mkdir -p ~/.agents/skills
ln -s ~/storage-cleanup-skill/skills/storage-cleanup ~/.agents/skills/storage-cleanup
```

On Windows, copy `skills\storage-cleanup` into `%USERPROFILE%\.agents\skills\` instead.

Restart Codex, then type `$storage-cleanup` (or `$storage-cleanup dev`), pick it from `/skills`, or just ask about your disk space. Recent Codex versions hide skill descriptions from the model by default, so starting it with `$storage-cleanup` is the most reliable way.

To update: `git -C ~/storage-cleanup-skill pull`.

</details>

## Run a scan yourself

The scan scripts also work on their own, without an AI tool:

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

| Tool | Tested |
|---|---|
| Claude Code | ✅ install, update and `/storage-cleanup` |
| Codex | ✅ `$storage-cleanup large` on macOS (Codex CLI 0.178): skill found, mode read, report in tables, nothing deleted |

Issues and pull requests are welcome, especially for paths this misses on your machine.

## License

MIT
