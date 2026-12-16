#!/usr/bin/env bash
# Read-only storage scan for macOS. It never deletes or changes anything.
# Usage: bash scan_macos.sh [quick|large|apps|dev|system|all]
# Env:   MIN_MB (large-file threshold, default 500), TOP (rows per list, default 25)
set -u

MODE="${1:-all}"
MIN_MB="${MIN_MB:-500}"
TOP="${TOP:-25}"
H="$HOME"

case "$MODE" in quick|large|apps|dev|system|all) ;; *)
  echo "Unknown mode: $MODE (use quick, large, apps, dev, system or all)" >&2; exit 2 ;;
esac

# Human-readable size from kilobytes.
hr() { awk -v k="${1:-0}" 'BEGIN { split("KB MB GB TB", u); i = 1
  while (k >= 1024 && i < 4) { k /= 1024; i++ }
  if (i == 1) printf "%d %s", k, u[i]; else printf "%.1f %s", k, u[i] }'; }
size_k() { du -sk "$1" 2>/dev/null | awk '{ print $1 }'; }
section() { printf '\n## %s\n' "$1"; }

# Print one row if the path exists and is over 10 MB.
row() {
  local p="$1" label="$2" k
  [ -e "$p" ] || return 0
  k=$(size_k "$p"); [ -n "$k" ] || return 0
  [ "$k" -gt 10240 ] || return 0
  printf '%10s  %-34s %s\n' "$(hr "$k")" "$label" "$p"
}

# Largest children of a folder, biggest first.
top_children() {
  local dir="$1" n="${2:-10}"
  [ -d "$dir" ] || return 0
  du -sk "$dir"/* "$dir"/.[!.]* 2>/dev/null | sort -rn | head -n "$n" |
    while read -r k p; do [ "$k" -gt 10240 ] && printf '%10s  %s\n' "$(hr "$k")" "$p"; done
}

last_used() { mdls -raw -name kMDItemLastUsedDate "$1" 2>/dev/null | awk '$1 != "(null)" { print $1; exit }'; }

disk() {
  section "Disk"
  local vol=/System/Volumes/Data; [ -d "$vol" ] || vol=/
  df -k "$vol" | awk 'NR == 2 { printf "size_kb=%s used_kb=%s free_kb=%s used_pct=%s\n", $2, $3, $4, $5 }'
  df -h "$vol" | awk 'NR == 2 { printf "Size %s, used %s, free %s (%s used)\n", $2, $3, $4, $5 }'
  if command -v tmutil >/dev/null 2>&1; then
    local snaps; snaps=$(tmutil listlocalsnapshots / 2>/dev/null | grep -c 'com.apple')
    echo "Time Machine local snapshots: ${snaps:-0} (macOS frees these itself when space runs low)"
  fi
}

large_files() {
  section "Largest files over ${MIN_MB} MB (space on disk, last used or modified, path)"
  local bytes=$((MIN_MB * 1024 * 1024)) list
  # Spotlight is fast; fall back to find when it is off or returns nothing.
  list=$(mdfind "kMDItemFSSize > $bytes" 2>/dev/null | grep -v -e '^/System/' -e '^/Library/Developer/CoreSimulator/Volumes/' -e '\.app/' -e '\.photoslibrary/')
  if [ -z "$list" ]; then
    echo "(Spotlight returned nothing; searching the home folder with find, this can take a while)"
    list=$(find "$H" -xdev -type f -size +"${MIN_MB}"M 2>/dev/null)
  fi
  printf '%s\n' "$list" | while IFS= read -r f; do
    # du gives real space used, so sparse disk images (Docker.raw) are not overstated.
    [ -f "$f" ] && printf '%s\t%s\n' "$(size_k "$f")" "$f"
  done | sort -rn | head -n "$TOP" | while IFS=$'\t' read -r k f; do
    local when; when=$(last_used "$f")
    [ -n "$when" ] && when="used $when" || when="mod  $(stat -f '%Sm' -t '%Y-%m-%d' "$f" 2>/dev/null)"
    printf '%10s  %-15s  %s\n' "$(hr "$k")" "$when" "$f"
  done
}

apps() {
  section "Installed apps by size (size, last opened, app)"
  local d
  for d in /Applications "$H/Applications"; do
    [ -d "$d" ] || continue
    for a in "$d"/*.app "$d"/*/*.app; do
      [ -d "$a" ] || continue
      printf '%s\t%s\n' "$(size_k "$a")" "$a"
    done
  done | sort -rn | head -n "$TOP" | while IFS=$'\t' read -r k a; do
    printf '%10s  %-10s  %s\n' "$(hr "$k")" "$(last_used "$a" || echo never)" "$a"
  done
  echo "(\"never\" can also mean Spotlight has no record; check before calling an app unused)"
  if command -v brew >/dev/null 2>&1; then
    printf '\nHomebrew cache: '; hr "$(size_k "$(brew --cache 2>/dev/null)")"; echo
  fi
}

simulators() {
  command -v xcrun >/dev/null 2>&1 || return 0
  xcrun simctl help >/dev/null 2>&1 || return 0
  section "Simulator runtimes (devices using each)"
  # Count devices under each "-- iOS 17.0 --" header.
  local used; used=$(xcrun simctl list devices 2>/dev/null | awk '
    /^-- / { if (h != "") print h "\t" n; h = $0; gsub(/^-- | --$/, "", h); n = 0; next }
    /\(/ { n++ } END { if (h != "") print h "\t" n }')
  xcrun simctl runtime list -v 2>/dev/null | awk '
    /^(iOS|watchOS|tvOS|visionOS|xrOS) [0-9]/ { name = $1 " " $2; id = $0; sub(/.* - /, "", id); sub(/ .*/, "", id) }
    /Size:/ && name != "" { print name "\t" $2 "\t" id; name = "" }' |
  while IFS=$'\t' read -r name size id; do
    n=$(printf '%s\n' "$used" | awk -F'\t' -v r="$name" '$1 == r { print $2 }')
    printf '%10s  %-14s devices=%-3s id=%s\n' "$size" "$name" "${n:-0}" "$id"
  done
  local unavail; unavail=$(xcrun simctl list devices unavailable 2>/dev/null | grep -c '(')
  echo "Unavailable simulator devices: ${unavail:-0}"
  echo "Simulator devices by size:"
  xcrun simctl list devices 2>/dev/null | awk -F'[()]' '/\(/ { print $2 "\t" $1 }' |
  while IFS=$'\t' read -r udid name; do
    local p="$H/Library/Developer/CoreSimulator/Devices/$udid"
    [ -d "$p" ] && printf '%s\t%s\t%s\n' "$(size_k "$p")" "$name" "$udid"
  done | sort -rn | head -n 10 | while IFS=$'\t' read -r k name udid; do
    printf '%10s  %s (%s)\n' "$(hr "$k")" "$(echo "$name" | sed 's/^ *//; s/ *$//')" "$udid"
  done
}

dev() {
  section "Developer caches"
  local L="$H/Library"
  row "$L/Developer/Xcode/DerivedData"          "Xcode DerivedData"
  row "$L/Developer/Xcode/Archives"             "Xcode Archives (your call)"
  row "$L/Developer/Xcode/iOS DeviceSupport"    "iOS DeviceSupport"
  row "$L/Developer/Xcode/watchOS DeviceSupport" "watchOS DeviceSupport"
  row "$L/Developer/CoreSimulator/Caches"       "Simulator caches"
  row "$L/Caches/com.apple.dt.Xcode"            "Xcode cache"
  row "$L/Caches/org.swift.swiftpm"             "SwiftPM cache"
  row "$L/Caches/CocoaPods"                     "CocoaPods cache"
  row "$H/.gradle/caches"                       "Gradle caches"
  row "$H/.gradle/wrapper/dists"                "Gradle wrapper downloads"
  row "$H/.m2/repository"                       "Maven repository"
  row "$L/Android/sdk/system-images"            "Android emulator images"
  row "$H/.android/avd"                         "Android virtual devices"
  row "$H/.npm"                                 "npm cache"
  row "$L/Caches/Yarn"                          "Yarn cache"
  row "$L/pnpm/store"                           "pnpm store"
  row "$H/.bun/install/cache"                   "Bun cache"
  row "$H/.pub-cache"                           "Dart/Flutter pub cache"
  row "$L/Caches/pip"                           "pip cache"
  row "$H/.cache/huggingface"                   "Hugging Face models (your call)"
  row "$H/.ollama/models"                       "Ollama models (your call)"
  row "$H/.cargo/registry"                      "Cargo registry"
  row "$H/go/pkg/mod"                           "Go module cache"
  row "$L/Caches/go-build"                      "Go build cache"
  row "$L/Caches/JetBrains"                     "JetBrains caches"
  row "$L/Application Support/JetBrains"        "JetBrains settings+plugins (your call)"
  row "$L/Caches/ms-playwright"                 "Playwright browsers"
  row "$L/Caches/Cypress"                       "Cypress binaries"
  row "$L/Caches/electron"                      "Electron downloads"
  row "$L/Caches/Homebrew"                      "Homebrew downloads"
  row "$L/Containers/com.docker.docker"         "Docker Desktop disk"
  row "$L/Containers/com.orbstack.OrbStack"     "OrbStack disk"
  simulators
  if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    section "Docker (volumes hold databases: never prune them without asking)"
    docker system df 2>/dev/null
  fi
  if [ "$MODE" = quick ]; then
    echo; echo "(Quick mode skips project build folders; run the dev mode for those.)"; return 0
  fi
  section "Project build and dependency folders under $H (top $TOP)"
  find "$H" -xdev -maxdepth 6 \( -path "$H/Library" -o -path "$H/.Trash" -o -path "$H/.npm" -o -path "$H/.cache" -o -path "$H/.pub-cache" -o -path "$H/.gradle" -o -path "$H/.cargo" -o -path "$H/go" \) -prune -o -type d \
    \( -name node_modules -o -name .dart_tool -o -name Pods -o -name .gradle -o -name target -o -name .next -o -name .venv -o -name venv -o \( -name build -a ! -path '*/node_modules/*' \) \) \
    -prune -print 2>/dev/null |
  while IFS= read -r d; do printf '%s\t%s\n' "$(size_k "$d")" "$d"; done |
  sort -rn | head -n "$TOP" | while IFS=$'\t' read -r k d; do
    [ "$k" -gt 102400 ] && printf '%10s  %s\n' "$(hr "$k")" "$d"
  done
  echo "(Before deleting any of these, check for release files and running builds. See references/macos.md.)"
}

system_items() {
  section "System leftovers"
  local L="$H/Library"
  row "$H/.Trash"                                 "Trash"
  row "$L/Logs"                                   "User logs"
  row "$L/Logs/DiagnosticReports"                 "Crash reports"
  row "$L/iTunes/iPhone Software Updates"         "iPhone restore files (IPSW)"
  row "$L/iTunes/iPad Software Updates"           "iPad restore files (IPSW)"
  row "$L/Application Support/MobileSync/Backup"  "iPhone/iPad backups (your call)"
  row "$L/Containers/com.apple.mail/Data/Library/Mail Downloads" "Mail attachments cache"
  row "$L/Caches/com.apple.Music"                 "Music cache"
  row "$L/Caches/com.spotify.client"              "Spotify cache"
  row "/Library/Updates"                          "Downloaded macOS updates"
  section "Installers and archives in Downloads (over 100 MB)"
  find "$H/Downloads" -maxdepth 2 -type f \( -iname '*.dmg' -o -iname '*.pkg' -o -iname '*.zip' -o -iname '*.iso' -o -iname '*.ipsw' -o -iname '*.xip' -o -iname '*.tar*' -o -iname '*.7z' -o -iname '*.rar' \) -size +100M 2>/dev/null |
  while IFS= read -r f; do printf '%s\t%s\t%s\n' "$(stat -f '%z' "$f")" "$(stat -f '%Sm' -t '%Y-%m-%d' "$f")" "$f"; done |
  sort -rn | head -n "$TOP" | while IFS=$'\t' read -r b m f; do printf '%10s  modified %s  %s\n' "$(hr $((b / 1024)))" "$m" "$f"; done
  section "Biggest folders in ~/Library/Caches"
  top_children "$L/Caches" 10
  section "Biggest folders in ~/Library/Application Support"
  top_children "$L/Application Support" 10
  section "Biggest folders in ~/Library/Containers"
  top_children "$L/Containers" 8
}

echo "# Storage scan (macOS, mode: $MODE) — read-only"
disk
case "$MODE" in
  quick)  dev; system_items ;;
  large)  large_files ;;
  apps)   apps ;;
  dev)    dev ;;
  system) system_items ;;
  all)    large_files; apps; dev; system_items ;;
esac
echo
echo "# Scan finished. Nothing was deleted."
