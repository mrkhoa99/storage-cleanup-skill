# Read-only storage scan for Windows 10/11. It never deletes or changes anything.
# Usage: powershell -ExecutionPolicy Bypass -File scan_windows.ps1 -Mode all [-MinMB 500] [-Top 25] [-Drive C:]
# Works without admin; some system folders are then reported smaller than they are.
param(
  [ValidateSet('quick', 'large', 'apps', 'dev', 'system', 'all')] [string]$Mode = 'all',
  [int]$MinMB = 500,
  [int]$Top = 25,
  [string]$Drive = $env:SystemDrive
)
$ErrorActionPreference = 'SilentlyContinue'
$U = $env:USERPROFILE
$LA = $env:LOCALAPPDATA
$RA = $env:APPDATA
if (-not $Drive) { $Drive = 'C:' }

function Fmt([double]$bytes) {
  $units = 'B', 'KB', 'MB', 'GB', 'TB'; $i = 0
  while ($bytes -ge 1024 -and $i -lt 4) { $bytes /= 1024; $i++ }
  if ($i -le 1) { return ('{0:N0} {1}' -f $bytes, $units[$i]) }
  return ('{0:N1} {1}' -f $bytes, $units[$i])
}
function Section($t) { Write-Output ''; Write-Output "## $t" }
function FolderBytes($p) {
  if (-not (Test-Path -LiteralPath $p)) { return 0 }
  $item = Get-Item -LiteralPath $p -Force
  if (-not $item.PSIsContainer) { return [double]$item.Length }
  $s = (Get-ChildItem -LiteralPath $p -Recurse -File -Force | Measure-Object -Property Length -Sum).Sum
  if ($s) { return [double]$s } else { return 0 }
}
function Row($p, $label) {
  if (-not $p -or -not (Test-Path -LiteralPath $p)) { return }
  $b = FolderBytes $p
  if ($b -lt 10MB) { return }
  Write-Output ('{0,10}  {1,-36} {2}' -f (Fmt $b), $label, $p)
}
function TopChildren($dir, [int]$n = 10) {
  if (-not (Test-Path -LiteralPath $dir)) { return }
  Get-ChildItem -LiteralPath $dir -Force -Directory |
    ForEach-Object { [pscustomobject]@{ B = (FolderBytes $_.FullName); P = $_.FullName } } |
    Where-Object { $_.B -gt 10MB } | Sort-Object B -Descending | Select-Object -First $n |
    ForEach-Object { Write-Output ('{0,10}  {1}' -f (Fmt $_.B), $_.P) }
}
$IsAdmin = $false
try {
  $IsAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
} catch {}

function Disk {
  Section 'Disk'
  Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' | ForEach-Object {
    $used = $_.Size - $_.FreeSpace
    Write-Output ('{0}  size {1}, used {2}, free {3} ({4:N0}% used)' -f $_.DeviceID, (Fmt $_.Size), (Fmt $used), (Fmt $_.FreeSpace), (100 * $used / [math]::Max($_.Size, 1)))
  }
  if (-not $IsAdmin) { Write-Output '(Not running as administrator: system folders are skipped or undercounted.)' }
}

function LargeFiles {
  Section "Largest files over $MinMB MB on $Drive (size, last accessed, last modified, path)"
  $skip = '\\Windows\\WinSxS\\|\\Windows\\Installer\\|\\System Volume Information\\|\\\$Recycle\.Bin\\'
  Get-ChildItem -LiteralPath "$Drive\" -Recurse -File -Force |
    Where-Object { $_.Length -gt ($MinMB * 1MB) -and $_.FullName -notmatch $skip } |
    Sort-Object Length -Descending | Select-Object -First $Top |
    ForEach-Object {
      Write-Output ('{0,10}  accessed {1:yyyy-MM-dd}  mod {2:yyyy-MM-dd}  {3}' -f (Fmt $_.Length), $_.LastAccessTime, $_.LastWriteTime, $_.FullName)
    }
  Write-Output '(pagefile.sys, hiberfil.sys and swapfile.sys are system files: leave them unless the user asks about them.)'
}

function Apps {
  Section 'Installed programs by size (size, installed, publisher, name)'
  $keys = 'HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
          'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
          'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*'
  Get-ItemProperty $keys |
    Where-Object { $_.DisplayName -and -not $_.SystemComponent -and -not $_.ParentKeyName } |
    Sort-Object DisplayName -Unique |
    ForEach-Object {
      $bytes = 0
      if ($_.EstimatedSize) { $bytes = [double]$_.EstimatedSize * 1KB }
      elseif ($_.InstallLocation -and (Test-Path -LiteralPath $_.InstallLocation)) { $bytes = FolderBytes $_.InstallLocation }
      $d = ''
      if ($_.InstallDate -match '^\d{8}$') { $d = $_.InstallDate.Substring(0, 4) + '-' + $_.InstallDate.Substring(4, 2) + '-' + $_.InstallDate.Substring(6, 2) }
      [pscustomobject]@{ B = $bytes; D = $d; Pub = $_.Publisher; N = $_.DisplayName }
    } | Sort-Object B -Descending | Select-Object -First $Top |
    ForEach-Object { Write-Output ('{0,10}  {1,-10}  {2,-24}  {3}' -f (Fmt $_.B), $_.D, ("$($_.Pub)".Substring(0, [math]::Min(24, "$($_.Pub)".Length))), $_.N) }
  Write-Output '(Sizes come from the installer and can be missing or rough. Windows does not record when a program was last opened.)'

  Section 'Store apps by size'
  Get-AppxPackage | Where-Object { -not $_.IsFramework -and $_.SignatureKind -ne 'System' -and $_.InstallLocation } |
    ForEach-Object { [pscustomobject]@{ B = (FolderBytes $_.InstallLocation); N = $_.Name } } |
    Sort-Object B -Descending | Select-Object -First 10 |
    ForEach-Object { Write-Output ('{0,10}  {1}' -f (Fmt $_.B), $_.N) }
  if (Get-Command winget -ErrorAction SilentlyContinue) {
    Write-Output '(winget is available: uninstall with "winget uninstall --id <Id>"; "winget list" shows ids.)'
  }
}

function Dev {
  Section 'Developer caches'
  Row "$LA\npm-cache"                 'npm cache'
  Row "$LA\Yarn\Cache"                'Yarn cache'
  Row "$LA\pnpm\store"                'pnpm store'
  Row "$LA\pip\Cache"                 'pip cache'
  Row "$LA\uv\cache"                  'uv cache'
  Row "$U\.cache\huggingface"         'Hugging Face models (your call)'
  Row "$U\.ollama\models"             'Ollama models (your call)'
  Row "$U\.nuget\packages"            'NuGet packages'
  Row "$U\.gradle\caches"             'Gradle caches'
  Row "$U\.gradle\wrapper\dists"      'Gradle wrapper downloads'
  Row "$U\.m2\repository"             'Maven repository'
  Row "$U\.cargo\registry"            'Cargo registry'
  Row "$LA\go-build"                  'Go build cache'
  Row "$U\go\pkg\mod"                 'Go module cache'
  Row "$LA\Pub\Cache"                 'Dart/Flutter pub cache'
  Row "$LA\JetBrains"                 'JetBrains caches'
  Row "$LA\Android\Sdk\system-images" 'Android emulator images'
  Row "$U\.android\avd"               'Android virtual devices'
  Row "$LA\ms-playwright"             'Playwright browsers'
  Row "$LA\Cypress\Cache"             'Cypress binaries'
  Row "$LA\Microsoft\VisualStudio\Packages" 'Visual Studio package cache'
  Row "$env:ProgramData\Package Cache" 'Installer package cache (leave; needed for repair/uninstall)'

  Section 'WSL and Docker virtual disks (they grow but do not shrink by themselves)'
  Get-ChildItem -LiteralPath "$LA\Packages" -Directory |
    ForEach-Object { Get-ChildItem -LiteralPath (Join-Path $_.FullName 'LocalState') -Filter *.vhdx -File -Force } |
    ForEach-Object { Write-Output ('{0,10}  {1}' -f (Fmt $_.Length), $_.FullName) }
  foreach ($p in "$LA\Docker\wsl", "$LA\wsl") {
    if (Test-Path -LiteralPath $p) {
      Get-ChildItem -LiteralPath $p -Recurse -Filter *.vhdx -File -Force |
        ForEach-Object { Write-Output ('{0,10}  {1}' -f (Fmt $_.Length), $_.FullName) }
    }
  }
  if (Get-Command docker -ErrorAction SilentlyContinue) {
    $df = docker system df 2>$null
    if ($LASTEXITCODE -eq 0 -and $df) { Section 'Docker (volumes hold databases: never prune them without asking)'; $df }
  }

  if ($Mode -eq 'quick') { Write-Output ''; Write-Output '(Quick mode skips project build folders; run the dev mode for those.)'; return }
  Section "Project build and dependency folders under $U (top $Top)"
  $names = 'node_modules', '.dart_tool', '.gradle', 'target', '.next', '.venv', 'venv', 'obj', 'build'
  $found = New-Object System.Collections.Generic.List[string]
  $queue = New-Object System.Collections.Generic.Queue[object]
  $queue.Enqueue(@($U, 0))
  while ($queue.Count -gt 0) {
    $cur = $queue.Dequeue(); $path = $cur[0]; $depth = $cur[1]
    foreach ($d in (Get-ChildItem -LiteralPath $path -Directory -Force)) {
      if ($d.Attributes -band [IO.FileAttributes]::ReparsePoint) { continue }
      if ($depth -eq 0 -and $d.Name -in 'AppData', '.cache', '.gradle', '.nuget', '.cargo', 'go') { continue }
      if ($d.Name -in $names) { $found.Add($d.FullName) }
      elseif ($depth -lt 5) { $queue.Enqueue(@($d.FullName, $depth + 1)) }
    }
  }
  $found | ForEach-Object { [pscustomobject]@{ B = (FolderBytes $_); P = $_ } } |
    Where-Object { $_.B -gt 100MB } | Sort-Object B -Descending | Select-Object -First $Top |
    ForEach-Object { Write-Output ('{0,10}  {1}' -f (Fmt $_.B), $_.P) }
  Write-Output '(Before deleting any of these, check for release files and running builds. See references/windows.md.)'
}

function SystemItems {
  Section 'System leftovers'
  Row $env:TEMP                                   'User temp folder'
  Row "$env:windir\Temp"                          'Windows temp folder'
  Row "$env:windir\SoftwareDistribution\Download" 'Windows Update downloads'
  Row "$env:windir\ServiceProfiles\NetworkService\AppData\Local\Microsoft\Windows\DeliveryOptimization\Cache" 'Delivery Optimization cache'
  Row "$Drive\Windows.old"                        'Previous Windows install (Windows.old)'
  Row "$Drive\`$Recycle.Bin"                       'Recycle Bin (all users)'
  Row "$LA\CrashDumps"                            'App crash dumps'
  Row "$env:windir\MEMORY.DMP"                    'System crash dump'
  Row "$env:windir\Minidump"                      'System minidumps'
  Row "$env:windir\Logs\CBS"                      'Component servicing logs'
  Row "$LA\Microsoft\Windows\INetCache"           'Internet cache'
  Row "$LA\Microsoft\Windows\Explorer"            'Thumbnail cache'
  Row "$LA\D3DSCache"                             'DirectX shader cache'
  Row "$LA\NVIDIA\DXCache"                        'NVIDIA shader cache'
  Row "$RA\Apple Computer\MobileSync\Backup"      'iPhone backups (your call)'
  Row "$U\Apple\MobileSync\Backup"                'iPhone backups, Store iTunes (your call)'
  foreach ($f in 'hiberfil.sys', 'pagefile.sys', 'swapfile.sys') {
    $i = Get-Item -LiteralPath "$Drive\$f" -Force
    if ($i) { Write-Output ('{0,10}  {1,-36} {2}' -f (Fmt $i.Length), "$f (system file, leave it)", $i.FullName) }
  }
  Write-Output '(WinSxS and Windows\Installer are never deleted by hand. Use "Dism /Online /Cleanup-Image /StartComponentCleanup" as admin, or Disk Cleanup.)'

  Section 'Installers and archives in Downloads (over 100 MB)'
  Get-ChildItem -LiteralPath "$U\Downloads" -File -Force -Recurse -Depth 1 -Include *.exe, *.msi, *.msix, *.iso, *.zip, *.7z, *.rar, *.tar, *.gz, *.img |
    Where-Object { $_.Length -gt 100MB } | Sort-Object Length -Descending | Select-Object -First $Top |
    ForEach-Object { Write-Output ('{0,10}  modified {1:yyyy-MM-dd}  {2}' -f (Fmt $_.Length), $_.LastWriteTime, $_.FullName) }

  Section 'Biggest folders in AppData\Local'
  TopChildren $LA 10
  Section 'Biggest folders in AppData\Roaming'
  TopChildren $RA 8
}

Write-Output "# Storage scan (Windows, mode: $Mode) - read-only"
Disk
switch ($Mode) {
  'quick'  { Dev; SystemItems }
  'large'  { LargeFiles }
  'apps'   { Apps }
  'dev'    { Dev }
  'system' { SystemItems }
  'all'    { LargeFiles; Apps; Dev; SystemItems }
}
Write-Output ''
Write-Output '# Scan finished. Nothing was deleted.'
