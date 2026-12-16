# Ubuntu / Debian: what is safe and how to delete it

Commands marked `sudo` change the system. Run them only if the user approves; otherwise give the exact command to run.

## Safe: rebuilds itself or nothing uses it

| Item | How to delete | Afterwards |
|---|---|---|
| Downloaded .deb packages (`/var/cache/apt/archives`) | `sudo apt-get clean` | Re-downloaded only if reinstalled |
| Packages no longer needed | `sudo apt-get autoremove --purge` (show the list from `apt-get -s autoremove` first) | None |
| Old kernels | Covered by `autoremove`, which keeps the running kernel and one fallback. Never remove the kernel shown by `uname -r` | None |
| Leftover config of removed packages (`rc`) | `sudo apt-get purge $(dpkg -l | awk '/^rc/ {print $2}')` | None |
| systemd journal | `sudo journalctl --vacuum-size=200M` (or `--vacuum-time=2weeks`) | Older logs gone |
| Rotated logs | `sudo find /var/log -type f \( -name '*.gz' -o -name '*.[0-9]' \) -delete`. Do not delete active `.log` files; truncate one with `sudo truncate -s 0 <file>` if needed | None |
| Crash reports | `sudo rm -f /var/crash/*` | None |
| Old snap revisions (`disabled` in the scan) | `sudo snap remove <name> --revision=<rev>` for each disabled revision; optionally `sudo snap set system refresh.retain=2` | None |
| Unused flatpak runtimes | `flatpak uninstall --unused` | None |
| Trash | `rm -rf ~/.local/share/Trash/*` (ask first) | Gone for good |
| Thumbnails | `rm -rf ~/.cache/thumbnails/*` | Regenerated |
| Package caches | `pip cache purge`, `uv cache clean`, `npm cache clean --force`, `yarn cache clean`, `pnpm store prune`, `go clean -cache -modcache`; plain `rm -rf` for `~/.cache/ms-playwright`, `~/.cache/Cypress`, `~/.cache/JetBrains` | Re-downloaded |
| Gradle | `rm -rf ~/.gradle/caches ~/.gradle/wrapper/dists ~/.gradle/daemon`. Keep `~/.gradle/gradle.properties` | First build slower |
| Docker build cache, dangling images, stopped containers | `docker builder prune -f`, `docker image prune -f`, `docker container prune -f` | Next build slower |

## Your call: ask, never put under Safe

- Files in Downloads, Documents, home folder: archives, ISOs, `.deb`/`.AppImage` installers (installers are usually safe once installed, but ask).
- `~/snap/<app>`: that app's data (browser profiles live here for snap Firefox/Chromium).
- AI models (`~/.ollama`, `/usr/share/ollama/.ollama/models`, `~/.cache/huggingface`).
- `/var/lib/docker` volumes: databases. Never `docker volume prune` or `docker system prune --volumes` without naming them.
- Virtual machines (`~/VirtualBox VMs`, `/var/lib/libvirt/images`).

## Programs

- Linux does not record when an app was last opened, so ask which of the largest packages the user still uses.
- Uninstall with the package manager that installed it: `sudo apt remove <pkg>` (then `autoremove`), `sudo snap remove <name>`, `flatpak uninstall <id>`. For an AppImage, delete the file and its `.desktop` launcher in `~/.local/share/applications`.
- Never uninstall packages that `apt` marks as essential, or desktop meta-packages (`ubuntu-desktop`, `gnome-shell`), or anything whose removal would also remove many others: check with `apt-get -s remove <pkg>` and show the list.

## Never touch

`/usr`, `/boot` (except through apt), `/etc`, `/var/lib/dpkg`, `/var/lib/apt`, `/var/lib/snapd` (except through `snap`), `/swapfile`, `/proc`, `/sys`, `lost+found`. Do not delete files under `/var/log` that a service has open.

## Repair after cleanup

Same as macOS for project folders: reinstall dependencies (`npm ci`, `pip install -r`, `flutter pub get`) so the project opens and builds. After `apt` removals, run `sudo apt-get -f install` if apt reports broken dependencies.
