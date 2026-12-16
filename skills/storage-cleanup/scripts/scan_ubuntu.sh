#!/usr/bin/env bash
# Read-only storage scan for Ubuntu / Debian (works on most Linux). It never deletes or changes anything.
# Usage: bash scan_ubuntu.sh [quick|large|apps|dev|system|all]
# Env:   MIN_MB (large-file threshold, default 500), TOP (rows per list, default 25)
# Runs without sudo; some system folders are then reported smaller than they are.
set -u

MODE="${1:-all}"
MIN_MB="${MIN_MB:-500}"
TOP="${TOP:-25}"
H="$HOME"
have() { command -v "$1" >/dev/null 2>&1; }

case "$MODE" in quick|large|apps|dev|system|all) ;; *)
  echo "Unknown mode: $MODE (use quick, large, apps, dev, system or all)" >&2; exit 2 ;;
esac

hr() { awk -v k="${1:-0}" 'BEGIN { split("KB MB GB TB", u); i = 1
  while (k >= 1024 && i < 4) { k /= 1024; i++ }
  if (i == 1) printf "%d %s", k, u[i]; else printf "%.1f %s", k, u[i] }'; }
size_k() { du -sk "$1" 2>/dev/null | awk '{ print $1 }'; }
section() { printf '\n## %s\n' "$1"; }
row() {
  local p="$1" label="$2" k
  [ -e "$p" ] || return 0
  k=$(size_k "$p"); [ -n "$k" ] || return 0
  [ "$k" -gt 10240 ] || return 0
  printf '%10s  %-34s %s\n' "$(hr "$k")" "$label" "$p"
}
top_children() {
  local dir="$1" n="${2:-10}"
  [ -d "$dir" ] || return 0
  du -sk "$dir"/* "$dir"/.[!.]* 2>/dev/null | sort -rn | head -n "$n" |
    while read -r k p; do [ "$k" -gt 10240 ] && printf '%10s  %s\n' "$(hr "$k")" "$p"; done
}

disk() {
  section "Disk"
  df -k / | awk 'NR == 2 { printf "size_kb=%s used_kb=%s free_kb=%s used_pct=%s\n", $2, $3, $4, $5 }'
  df -h -x tmpfs -x devtmpfs -x squashfs -x overlay 2>/dev/null || df -h
  [ "$(id -u)" -eq 0 ] || echo "(Not running as root: folders you cannot read are skipped or undercounted.)"
}

large_files() {
  section "Largest files over ${MIN_MB} MB on the root filesystem (space on disk, last modified, path)"
  find / -xdev -type f -size +"${MIN_MB}"M \
    -not -path '/proc/*' -not -path '/sys/*' -not -path '/snap/*' -not -path '/var/lib/snapd/snaps/*' \
    -printf '%k\t%TY-%Tm-%Td\t%p\n' 2>/dev/null |
    sort -rn | head -n "$TOP" | while IFS=$'\t' read -r k m f; do
      printf '%10s  mod %s  %s\n' "$(hr "$k")" "$m" "$f"
    done
  if [ "$H" != /root ] && [ -d "$H" ] && ! [ "$(stat -c %d "$H")" = "$(stat -c %d /)" ]; then
    echo "(Home is on a separate filesystem; scanning it too)"
    find "$H" -xdev -type f -size +"${MIN_MB}"M -printf '%k\t%TY-%Tm-%Td\t%p\n' 2>/dev/null |
      sort -rn | head -n "$TOP" | while IFS=$'\t' read -r k m f; do printf '%10s  mod %s  %s\n' "$(hr "$k")" "$m" "$f"; done
  fi
}

apps() {
  if have dpkg-query; then
    section "Largest installed packages (apt/dpkg)"
    dpkg-query -W -f='${Installed-Size}\t${Package}\t${Status}\n' 2>/dev/null |
      awk -F'\t' '$3 ~ /installed/ { print $1 "\t" $2 }' | sort -rn | head -n "$TOP" |
      while IFS=$'\t' read -r k p; do printf '%10s  %s\n' "$(hr "$k")" "$p"; done
    have apt-mark && printf 'Manually installed packages: %s (the rest came in as dependencies)\n' "$(apt-mark showmanual 2>/dev/null | wc -l)"
    have apt-get && printf 'Packages apt would autoremove: %s\n' "$(apt-get -s autoremove 2>/dev/null | grep -c '^Remv')"
  elif have rpm; then
    section "Largest installed packages (rpm)"
    rpm -qa --queryformat '%{SIZE}\t%{NAME}\n' 2>/dev/null | sort -rn | head -n "$TOP" |
      while IFS=$'\t' read -r b p; do printf '%10s  %s\n' "$(hr $((b / 1024)))" "$p"; done
  fi
  if have snap; then
    section "Snaps (disabled = old revisions kept after updates)"
    snap list --all 2>/dev/null | awk 'NR > 1 { print $1 "\t" $3 "\t" $6 }' |
    while IFS=$'\t' read -r name rev notes; do
      f="/var/lib/snapd/snaps/${name}_${rev}.snap"
      k=$( [ -f "$f" ] && size_k "$f" || echo 0 )
      printf '%s\t%s\t%s\t%s\n' "$k" "$name" "$rev" "$notes"
    done | sort -rn | head -n "$TOP" | while IFS=$'\t' read -r k name rev notes; do
      printf '%10s  %-28s rev %-8s %s\n' "$(hr "$k")" "$name" "$rev" "$notes"
    done
  fi
  if have flatpak; then
    section "Flatpak apps and runtimes"
    flatpak list --columns=size,application,installation 2>/dev/null | head -n "$TOP"
    echo "(Unused runtimes: 'flatpak uninstall --unused' lists them and asks before removing.)"
  fi
  echo
  echo "(Linux does not record when apps were last opened; ask the user which large packages they still use.)"
}

dev() {
  section "Developer caches"
  row "$H/.cache/pip"                 "pip cache"
  row "$H/.cache/pypoetry"            "Poetry cache"
  row "$H/.cache/uv"                  "uv cache"
  row "$H/.cache/huggingface"         "Hugging Face models (your call)"
  row "$H/.ollama/models"             "Ollama models (your call)"
  row "/usr/share/ollama/.ollama/models" "Ollama models, system (your call)"
  row "$H/.npm"                       "npm cache"
  row "$H/.cache/yarn"                "Yarn cache"
  row "$H/.local/share/pnpm/store"    "pnpm store"
  row "$H/.bun/install/cache"         "Bun cache"
  row "$H/.gradle/caches"             "Gradle caches"
  row "$H/.gradle/wrapper/dists"      "Gradle wrapper downloads"
  row "$H/.m2/repository"             "Maven repository"
  row "$H/.cargo/registry"            "Cargo registry"
  row "$H/go/pkg/mod"                 "Go module cache"
  row "$H/.cache/go-build"            "Go build cache"
  row "$H/.pub-cache"                 "Dart/Flutter pub cache"
  row "$H/.cache/JetBrains"           "JetBrains caches"
  row "$H/.local/share/JetBrains"     "JetBrains plugins (your call)"
  row "$H/.cache/ms-playwright"       "Playwright browsers"
  row "$H/.cache/Cypress"             "Cypress binaries"
  row "$H/.android/avd"               "Android virtual devices"
  row "$H/Android/Sdk/system-images"  "Android emulator images"
  row "$H/.vscode-server"             "VS Code server (remote)"
  if have docker && docker info >/dev/null 2>&1; then
    section "Docker (volumes hold databases: never prune them without asking)"
    docker system df 2>/dev/null
  elif [ -d /var/lib/docker ]; then
    section "Docker"
    echo "Docker data at /var/lib/docker; run 'sudo docker system df' for the breakdown."
  fi
  if [ "$MODE" = quick ]; then
    echo; echo "(Quick mode skips project build folders; run the dev mode for those.)"; return 0
  fi
  section "Project build and dependency folders under $H (top $TOP)"
  find "$H" -xdev -maxdepth 6 \( -path "$H/.cache" -o -path "$H/.npm" -o -path "$H/.local/share/Trash" -o -path "$H/snap" -o -path "$H/.cargo" -o -path "$H/go" -o -path "$H/.gradle" -o -path "$H/.pub-cache" \) -prune -o -type d \
    \( -name node_modules -o -name .dart_tool -o -name .gradle -o -name target -o -name .next -o -name .venv -o -name venv -o -name __pycache__ -o \( -name build -a ! -path '*/node_modules/*' \) \) \
    -prune -print 2>/dev/null |
  while IFS= read -r d; do printf '%s\t%s\n' "$(size_k "$d")" "$d"; done |
  sort -rn | head -n "$TOP" | while IFS=$'\t' read -r k d; do
    [ "$k" -gt 102400 ] && printf '%10s  %s\n' "$(hr "$k")" "$d"
  done
  echo "(Before deleting any of these, check for release files and running builds. See references/ubuntu.md.)"
}

system_items() {
  section "System leftovers"
  row /var/cache/apt/archives        "apt downloaded packages"
  row /var/log                       "System logs (/var/log)"
  row /var/crash                     "Crash reports"
  row /var/lib/snapd/cache           "Snap cache"
  row /var/tmp                       "/var/tmp"
  row /tmp                           "/tmp"
  row "$H/.local/share/Trash"        "Trash"
  row "$H/.cache/thumbnails"         "Thumbnail cache"
  row "$H/.cache"                    "Whole ~/.cache (sum of user caches)"
  row "$H/snap"                      "Snap app data in ~/snap (your call)"
  if have journalctl; then
    printf 'systemd journal: %s\n' "$(journalctl --disk-usage 2>/dev/null | grep -oE '[0-9.]+[KMGT]?B?' | head -1)"
  fi
  if have dpkg-query; then
    section "Kernels (the running one must stay; keep one older as a fallback)"
    echo "Running: $(uname -r)"
    dpkg-query -W -f='${Status}\t${Package}\t${Installed-Size}\n' 'linux-image-[0-9]*' 'linux-modules-[0-9]*' 'linux-headers-[0-9]*' 2>/dev/null |
      awk -F'\t' '$1 ~ /installed/ { print $2 "\t" $3 }' | sort -V |
      while IFS=$'\t' read -r p k; do printf '%10s  %s\n' "$(hr "$k")" "$p"; done
    printf 'Removed packages with leftover config (rc): %s\n' "$(dpkg -l 2>/dev/null | grep -c '^rc')"
  fi
  if [ -f /swapfile ]; then printf 'Swap file: %s (system file, leave it)\n' "$(hr "$(size_k /swapfile)")"; fi
  section "Installers and archives in Downloads (over 100 MB)"
  find "$H/Downloads" -maxdepth 2 -type f \( -iname '*.deb' -o -iname '*.rpm' -o -iname '*.AppImage' -o -iname '*.iso' -o -iname '*.zip' -o -iname '*.tar*' -o -iname '*.7z' -o -iname '*.rar' -o -iname '*.run' \) -size +100M \
    -printf '%k\t%TY-%Tm-%Td\t%p\n' 2>/dev/null | sort -rn | head -n "$TOP" |
    while IFS=$'\t' read -r k m f; do printf '%10s  modified %s  %s\n' "$(hr "$k")" "$m" "$f"; done
  section "Biggest folders in ~/.cache"
  top_children "$H/.cache" 10
  section "Biggest folders in ~/.local/share"
  top_children "$H/.local/share" 10
  section "Biggest folders in ~/.config"
  top_children "$H/.config" 8
}

echo "# Storage scan (Linux: $( . /etc/os-release 2>/dev/null && echo "$PRETTY_NAME" || uname -sr ), mode: $MODE) — read-only"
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
