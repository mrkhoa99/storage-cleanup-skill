# Windows 10/11: what is safe and how to delete it

Run commands in PowerShell. Items marked **admin** need an elevated PowerShell ("Run as administrator"). Only run them if the user approves; otherwise give the exact command.

## Safe: rebuilds itself or nothing uses it

| Item | How to delete | Afterwards |
|---|---|---|
| User temp (`%TEMP%`) | `Get-ChildItem $env:TEMP -Force | Remove-Item -Recurse -Force -ErrorAction SilentlyContinue` (files in use are skipped) | None |
| Windows temp (`C:\Windows\Temp`) | Same as above on that path. **admin** | None |
| Windows Update downloads | **admin**: `Stop-Service wuauserv,bits; Remove-Item C:\Windows\SoftwareDistribution\Download\* -Recurse -Force; Start-Service wuauserv,bits` | Re-downloaded if still needed |
| Delivery Optimization cache | Settings > System > Storage > Temporary files, or **admin** `Delete-DeliveryOptimizationCache -Force` | None |
| Component store (WinSxS) | **admin**: `Dism /Online /Cleanup-Image /StartComponentCleanup`. Never delete inside WinSxS by hand | None |
| Previous Windows install (`Windows.old`) | Settings > System > Storage > Temporary files > "Previous Windows installation(s)". Not by hand: it is protected | Rollback to the old version is no longer possible: say so |
| Recycle Bin | `Clear-RecycleBin -Force` (ask first) | Gone for good |
| Crash dumps | `Remove-Item $env:LOCALAPPDATA\CrashDumps\* -Force`; **admin** for `C:\Windows\MEMORY.DMP` and `C:\Windows\Minidump\*` | None |
| Thumbnail and shader caches | Disk Cleanup (`cleanmgr`) > Thumbnails / DirectX Shader Cache | Rebuilt |
| Package caches | `npm cache clean --force`, `yarn cache clean`, `pnpm store prune`, `pip cache purge`, `uv cache clean`, `dotnet nuget locals all --clear`, `go clean -cache -modcache` | Re-downloaded |
| Gradle | `Remove-Item $env:USERPROFILE\.gradle\caches, $env:USERPROFILE\.gradle\wrapper\dists -Recurse -Force`. Keep `gradle.properties` | First build slower |
| JetBrains caches | Close the IDEs, then remove `%LOCALAPPDATA%\JetBrains\<Product><version>\caches`, or old version folders when a newer one exists | IDE re-indexes |
| Browser test binaries | `%LOCALAPPDATA%\ms-playwright`, `%LOCALAPPDATA%\Cypress\Cache` | Re-downloaded |
| Docker build cache, dangling images, stopped containers | `docker builder prune -f`, `docker image prune -f`, `docker container prune -f` | Next build slower |

Settings > System > Storage > **Temporary files** covers several rows above safely and is a good thing to suggest to non-technical users.

## Shrinking WSL and Docker disks

`.vhdx` files grow but never shrink by themselves. After pruning inside, compact them (ask first; close Docker Desktop):

1. `wsl --shutdown`
2. **admin**: `Optimize-VHD -Path <file.vhdx> -Mode Full` (needs Hyper-V tools), or with `diskpart`: `select vdisk file="<file.vhdx>"`, `attach vdisk readonly`, `compact vdisk`, `detach vdisk`.

Never delete a WSL `ext4.vhdx`: it is the whole Linux install. To remove a distro: `wsl --unregister <name>` (deletes everything in it: ask explicitly).

## Your call: ask, never put under Safe

- Large files in Downloads, Desktop, Documents, Videos; installers (`.exe`, `.msi`, `.iso`) are usually safe once installed, but ask.
- iPhone backups (`%APPDATA%\Apple Computer\MobileSync\Backup`).
- AI models (`%USERPROFILE%\.ollama`, `.cache\huggingface`).
- Docker volumes: databases.
- Game libraries (Steam, Epic, Xbox): uninstall games from their launcher, never by folder.

## Programs

- Windows does not record when a program was last opened. Show the largest programs and ask which are still used.
- Uninstall with `winget uninstall --id <Id>` (find ids with `winget list`), or Settings > Apps > Installed apps. Never delete a program's folder in `Program Files`.
- Store apps: `Get-AppxPackage <name> | Remove-AppxPackage`, or Settings. Never remove framework packages or system apps.

## Never touch

`C:\Windows\WinSxS`, `C:\Windows\Installer`, `C:\Windows\System32`, `C:\ProgramData\Package Cache` (needed to repair and uninstall programs), `System Volume Information`, `pagefile.sys`, `swapfile.sys`, `hiberfil.sys` (only `powercfg /h off` removes hibernation, and only if the user asks for exactly that), and other users' profiles.

## Repair after cleanup

Same as macOS for project folders: reinstall dependencies (`npm ci`, `pip install -r`, `flutter pub get`, `dotnet restore`) so the project opens and builds.
