"""Render the README demo GIF: /storage-cleanup replaying the real cleanup session (items, sizes and result from it; paths generic)."""
import sys
from PIL import Image, ImageDraw, ImageFont

OUT = sys.argv[1]
W, ROWS = 940, 24
FONT = ImageFont.truetype("/System/Library/Fonts/Menlo.ttc", 15)
BOLD = ImageFont.truetype("/System/Library/Fonts/Menlo.ttc", 15, index=1)
LH, PAD, TOP = 22, 22, 44
H = TOP + ROWS * LH + PAD

BG, BAR = (24, 26, 33), (40, 43, 52)
FG, DIM = (220, 223, 228), (128, 134, 148)
GREEN, YELLOW, BLUE, ORANGE, CYAN = (126, 211, 133), (235, 200, 110), (120, 170, 255), (232, 145, 95), (110, 205, 215)

COMMAND = "/storage-cleanup"
HINT = "  [quick | large | apps | dev | system | all]"
REPLY = "1, 2, 3, 4, 5, 6, 8"

frames, durations = [], []
lines = []  # each line: list of (text, color, bold)


def L(*segs):
    out = []
    for s in segs:
        if isinstance(s, str):
            out.append((s, FG, False))
        else:
            out.append((s[0], s[1], len(s) > 2 and s[2]))
    return out


def render(cursor=False):
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, W, 30], fill=BAR)
    for i, c in enumerate([(237, 106, 94), (245, 191, 79), (98, 197, 84)]):
        d.ellipse([14 + i * 20, 9, 26 + i * 20, 21], fill=c)
    d.text((W // 2, 15), "claude  —  storage-cleanup", font=FONT, fill=DIM, anchor="mm")
    visible = lines[-ROWS:]
    y = TOP
    for i, line in enumerate(visible):
        x = PAD
        for text, color, bold in line:
            f = BOLD if bold else FONT
            d.text((x, y), text, font=f, fill=color)
            x += d.textlength(text, font=f)
        if cursor and i == len(visible) - 1:
            d.rectangle([x + 1, y + 1, x + 9, y + 18], fill=FG)
        y += LH
    return img


def snap(ms, cursor=False):
    frames.append(render(cursor))
    durations.append(ms)


def type_line(prefix, text, color=FG, per=35, chunk=3):
    lines.append(prefix + [("", color, False)])
    for i in range(0, len(text) + 1, chunk):
        lines[-1] = prefix + [(text[:i], color, False)]
        snap(per * chunk, cursor=True)
    lines[-1] = prefix + [(text, color, False)]


def add(line, ms=160):
    lines.append(line)
    snap(ms)


# 1. The command, with the argument hint Claude Code shows while typing
lines.append([])
snap(700, cursor=False)
lines.pop()
type_line([("> ", BLUE, True)], COMMAND, color=CYAN, per=90, chunk=1)
lines[-1] = [("> ", BLUE, True), (COMMAND, CYAN, True), (HINT, DIM, False)]
snap(1400, cursor=False)
lines[-1] = [("> ", BLUE, True), (COMMAND, CYAN, True)]
snap(400)
add([])

# 2. Read-only scan
for i, dots in enumerate([".", "..", "...", "....", ".....", "......"]):
    if i:
        lines.pop()
    lines.append(L(("● ", CYAN), ("Full scan: large files, apps, dev caches, system (read-only)" + dots, DIM)))
    snap(260)
lines[-1] = L(("● ", GREEN), ("Scan finished. Nothing was deleted.", DIM))
snap(500)
add([])

# 3. Recommendations
add(L(("Free: ", DIM), ("143 GB", ORANGE, True), (" of 926 GB", DIM)), 400)
add([])
add(L(("SAFE TO DELETE", GREEN, True), ("  rebuilds itself or nothing uses it", DIM)), 300)
rows = [
    ("1", "Unused simulator runtimes (iOS 17)", "31 GB", "no simulators use them"),
    ("2", "iPad restore file (.ipsw)", "9.8 GB", "re-downloads if needed"),
    ("3", "Old iOS DeviceSupport (27.0 beta)", "6 GB", "phone now runs 27.2.1"),
    ("4", "JetBrains caches", "18 GB", "rebuilt when IDE opens"),
    ("5", "Gradle caches", "7.3 GB", "re-downloads on build"),
    ("6", "Flutter build folders", "27 GB", "rebuilt; release files kept"),
]
for n, what, size, why in rows:
    add(L((f"  {n}. ", DIM), f"{what:<36}", (f"{size:>7}  ", YELLOW, True), (why, DIM)), 220)
add([])
add(L(("YOUR CALL", ORANGE, True), ("  may hold something you want", DIM)), 300)
add(L(("  7. ", DIM), f"{'Downloads/old-macbook-backup.zip':<36}", (f"{'7.9 GB':>7}  ", YELLOW, True), ("modified 10 Sep", DIM)), 220)
add(L(("  8. ", DIM), f"{'5 old git worktrees':<36}", (f"{'~3 GB':>7}  ", YELLOW, True), ("merged, no unsaved work", DIM)), 220)
add([])
add(L(("Reply with the numbers to delete.", FG, True)), 2600)

# 4. The user picks
add([])
type_line([("> ", BLUE, True)], REPLY, per=70, chunk=1)
snap(500)
add([])

# 5. Checks, then delete
for txt in ["No builds running", "Worktrees: no uncommitted or unmerged work",
            "Release files (.aab .ipa) found in build folder: keeping them"]:
    add(L(("  ✓ ", GREEN, True), (txt, DIM)), 450)
for txt in ["Deleted 5 simulator runtimes", "Deleted restore file and old DeviceSupport",
            "Cleared JetBrains and Gradle caches", "Cleared Flutter build caches",
            "Removed 5 worktrees (branches kept)", "Repaired Xcode packages after the build cleanup"]:
    add(L(("  ✓ ", GREEN, True), txt), 380)
add([])

# 6. Result
add(L(("Free space: ", FG, True), ("143 GB", ORANGE, True), ("  →  ", DIM), ("263 GB", GREEN, True),
      ("   (+120 GB)", GREEN)), 5000)

# GIF: shared adaptive palette keeps it small and the colours stable.
pal = frames[-1].quantize(colors=64, method=Image.Quantize.MEDIANCUT)
out = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in frames]
out[0].save(OUT, save_all=True, append_images=out[1:], duration=durations, loop=0, optimize=True, disposal=1)
print(f"{len(frames)} frames, {sum(durations) / 1000:.1f}s")
