"""assets/demo.gif: /storage-cleanup replaying the real cleanup session.

Items, sizes and the result come from that session; paths are generic.
Run from the repo root: python3 tools/demo_cleanup.py
"""
from termgif import Term, L, FG, DIM, NOTE, GREEN, YELLOW, BLUE, ORANGE, CYAN

t = Term("claude  —  storage-cleanup")

# 1. The command, with the argument hint Claude Code shows while typing
t.pause()
t.type_line([("> ", BLUE, True)], "/storage-cleanup", color=CYAN, per=90, chunk=1)
t.lines[-1] = [("> ", BLUE, True), ("/storage-cleanup", CYAN, True),
               ("  [quick | large | apps | dev | system | all]", DIM, False)]
t.snap(1400)
t.lines[-1] = [("> ", BLUE, True), ("/storage-cleanup", CYAN, True)]
t.snap(400)
t.add([])

# 2. Read-only scan
t.spinner("Full scan: large files, apps, dev caches, system (read-only)", "Scan finished. Nothing was deleted.")
t.add([])

# 3. Recommendations, as the bordered tables Claude Code draws
WIDTHS = (2, 44, 6, 40)
BODY = [(DIM, False), (FG, False), (YELLOW, True), (NOTE, False)]
HEAD = ("#", "Item", "Size", "Notes")
t.add(L(("Free: ", DIM), ("143 GB", ORANGE, True), (" of 926 GB (85% used)", DIM)), 400)
t.add([])
t.table("Safe to delete: rebuilds itself or nothing uses it (about 99 GB)", GREEN, HEAD, [
    ("1", "Simulator runtimes iOS 17.x + watchOS 11.2", "~31 GB", "No simulators use them. 18.2, 26.5 stay"),
    ("2", "iPad restore file .ipsw (~/Library/iTunes)", "9.8 GB", "Apple re-downloads it if ever needed"),
    ("3", "iOS DeviceSupport for 27.0 beta", "~6 GB", "Phone runs 27.2.1; those files stay"),
    ("4", "JetBrains caches (~/Library/Caches)", "18 GB", "Rebuilt; IDEs re-index once"),
    ("5", "Gradle caches (~/.gradle/caches)", "7.3 GB", "Re-downloaded; gradle.properties stays"),
    ("6", "Flutter build/ and .dart_tool/", "27 GB", "Rebuilt; .aab/.ipa release files kept"),
], WIDTHS, BODY)
t.add([])
t.table("Your call: may hold something you want (about 11 GB)", ORANGE, HEAD, [
    ("7", "~/Downloads/old-macbook-backup.zip", "7.9 GB", "Old Mac backup, modified 10 Sep"),
    ("8", "5 old git worktrees", "~3 GB", "Merged, no unsaved work; branches stay"),
], WIDTHS, BODY)
t.add([])
t.add(L(("Deleting all the safe items frees about 99 GB. Reply with the numbers to delete.", FG, True)), 4200)

# 4. The user picks
t.add([])
t.type_line([("> ", BLUE, True)], "1, 2, 3, 4, 5, 6, 8", per=70, chunk=1)
t.snap(500)
t.add([])

# 5. Checks, then delete
for txt in ["No builds running", "Worktrees: no uncommitted or unmerged work",
            "Release files (.aab .ipa) found in build folder: keeping them"]:
    t.add(L(("  ✓ ", GREEN, True), (txt, DIM)), 450)
for txt in ["Deleted 5 simulator runtimes", "Deleted restore file and old DeviceSupport",
            "Cleared JetBrains and Gradle caches", "Cleared Flutter build caches",
            "Removed 5 worktrees (branches kept)", "Repaired Xcode packages after the build cleanup"]:
    t.add(L(("  ✓ ", GREEN, True), txt), 380)
t.add([])

# 6. Result
t.add(L(("Free space: ", FG, True), ("143 GB", ORANGE, True), ("  →  ", DIM), ("263 GB", GREEN, True),
        ("   (+120 GB)", GREEN)), 5000)

t.save("assets/demo.gif")
