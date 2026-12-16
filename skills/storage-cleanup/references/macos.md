# macOS: what is safe and how to delete it

`~` is the user's home folder. "Rebuilds" means the tool recreates it on its next run; the only cost is time.

## Safe: rebuilds itself or nothing uses it

| Item | Path | How to delete | Afterwards |
|---|---|---|---|
| Xcode DerivedData | `~/Library/Developer/Xcode/DerivedData` | `rm -rf ~/Library/Developer/Xcode/DerivedData/*` (quit Xcode first) | Next build is slower |
| Simulator runtimes with `devices=0` | listed by the scan | `xcrun simctl runtime delete <id>` | Gone until reinstalled in Xcode > Settings > Components |
| Unavailable simulator devices | (devices whose runtime is gone) | `xcrun simctl delete unavailable` | None. Run this after deleting runtimes |
| Old iOS DeviceSupport | `~/Library/Developer/Xcode/iOS DeviceSupport/<device> <version>` | Delete folders for iOS versions no connected device runs any more; keep the newest | Re-copied when that device version connects |
| Simulator and Xcode caches | `~/Library/Developer/CoreSimulator/Caches`, `~/Library/Caches/com.apple.dt.Xcode` | `rm -rf` the folder contents | Rebuilt |
| IPSW restore files | `~/Library/iTunes/iPhone Software Updates/*.ipsw` and `iPad Software Updates` | `rm` the file | Re-downloaded if a restore needs it |
| Package caches | `~/.npm`, `~/Library/Caches/Yarn`, `~/Library/pnpm/store`, `~/Library/Caches/pip`, `~/.cargo/registry`, `~/go/pkg/mod`, `~/Library/Caches/go-build`, `~/Library/Caches/CocoaPods`, `~/Library/Caches/org.swift.swiftpm` | Prefer the tool: `npm cache clean --force`, `yarn cache clean`, `pnpm store prune`, `pip cache purge`, `go clean -cache -modcache`, `pod cache clean --all` | Re-downloaded on the next install |
| Gradle | `~/.gradle/caches`, `~/.gradle/wrapper/dists`, `~/.gradle/daemon`, `~/.gradle/native` | `rm -rf` those folders. **Keep** `~/.gradle/gradle.properties` (may hold signing keys) | First Android build re-downloads |
| JetBrains caches | `~/Library/Caches/JetBrains/*` | `rm -rf` with the IDEs closed | IDE re-indexes projects |
| Browser test binaries | `~/Library/Caches/ms-playwright`, `~/Library/Caches/Cypress`, `~/Library/Caches/electron` | `rm -rf` | Re-downloaded by the next test run |
| Homebrew downloads | `$(brew --cache)` | `brew cleanup --prune=all` | None |
| Trash | `~/.Trash` | Ask first, then empty it from Finder (or `rm -rf ~/.Trash/*`) | Gone for good |
| Logs and crash reports | `~/Library/Logs`, `~/Library/Logs/DiagnosticReports` | `rm -rf` contents | None |
| App caches | `~/Library/Caches/<app>` (Spotify, Chrome, etc.) | Quit the app, then `rm -rf` the folder | App rebuilds it |
| Docker build cache, dangling images, stopped containers | Docker Desktop disk | `docker builder prune -f`, `docker image prune -f` (add `-a` only if the user agrees to re-pull images), `docker container prune -f` | Next build or pull is slower |

The Docker Desktop disk (`Docker.raw`) does not shrink straight away after pruning. Docker Desktop reclaims the space in the background, or after a restart.

## Your call: ask, never put under Safe

- Xcode Archives (`~/Library/Developer/Xcode/Archives`): needed to symbolicate crashes from shipped builds.
- iPhone/iPad backups (`~/Library/Application Support/MobileSync/Backup`): may be the only copy.
- Large files in Downloads, Desktop, Documents, archives and old backups.
- AI models (`~/.ollama/models`, `~/.cache/huggingface`): large to re-download.
- Android virtual devices (`~/.android/avd`): delete one with `avdmanager delete avd -n <name>` or in Android Studio.
- Simulator devices that still work: `xcrun simctl delete <udid>` deletes its apps and data.
- JetBrains settings (`~/Library/Application Support/JetBrains`): old IDE version folders (e.g. `PhpStorm2023.1`) are safe once a newer version exists; the current one is not.
- Chat apps (Zalo, WhatsApp, Telegram, Slack): clear media inside the app, never by deleting folders.
- Docker volumes: databases. Name them and ask separately.

## Programs

- Offer apps the scan shows as large and not opened in 6+ months.
- Uninstall: quit the app, then move it to the Trash (`osascript -e 'tell application "Finder" to delete POSIX file "/Applications/X.app"'`), or `brew uninstall --cask <name>` if Homebrew installed it (`brew list --cask`). Mac App Store apps: Launchpad, or move to Trash.
- After uninstalling, offer its leftovers if large: `~/Library/Application Support/<App>`, `~/Library/Caches/<bundle id>`, `~/Library/Containers/<bundle id>`. These hold the app's data; ask.
- Never remove apps that are part of macOS (Safari, Mail, System Settings). Optional Apple apps (GarageBand, iMovie, Keynote, Pages, Numbers) can be removed and reinstalled from the App Store.

## Never touch

`/System`, `/usr` (except `/usr/local` contents the user installed), `/Library/Apple`, `~/Library/Mobile Documents` (iCloud Drive), `~/Library/Photos` and `.photoslibrary` bundles, Mail data, Keychains, `/private/var/vm` (swap), Time Machine snapshots (macOS frees those itself).

## Repair after cleanup

| What was deleted | Fix before the user opens the project |
|---|---|
| Flutter `build/` or `.dart_tool/` | `flutter pub get`; for iOS with Swift Package Manager also `flutter build ios --config-only --no-codesign`, then `xcodebuild -resolvePackageDependencies -workspace ios/Runner.xcworkspace -scheme Runner`. Some plugins are copied into `build/ios/SourcePackages`, and Xcode shows "Missing package product" until this runs. |
| CocoaPods `Pods/` | `pod install` in the `ios` folder |
| `node_modules` | `npm ci` / `yarn` / `pnpm install`, matching the lock file |
| Python `.venv` | Recreate from `requirements.txt` / `pyproject.toml` |
| Simulator runtimes | `xcrun simctl delete unavailable` to remove the orphaned devices |
| Release files inside build folders | Keep `.ipa`, `.aab`, `.apk`, `.xcarchive`: delete around them |
