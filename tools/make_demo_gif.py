"""Render the README demo GIF: /storage-cleanup replaying the real cleanup session (items, sizes and result from it; paths generic)."""
import sys
from PIL import Image, ImageDraw, ImageFont

OUT = sys.argv[1]
W, ROWS = 960, 27
FONT = ImageFont.truetype("/System/Library/Fonts/Menlo.ttc", 14)
BOLD = ImageFont.truetype("/System/Library/Fonts/Menlo.ttc", 14, index=1)
LH, PAD, TOP = 20, 22, 44
H = TOP + ROWS * LH + PAD

BG, BAR = (24, 26, 33), (40, 43, 52)
FG, DIM, NOTE = (220, 223, 228), (128, 134, 148), (178, 183, 194)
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


BOX = set("─│┌┬┐├┼┤└┴┘")
LEFT, RIGHT = set("─┬┼┴┐┤┘"), set("─┬┼┴┌├└")
UP, DOWN = set("│├┼┤└┴┘"), set("│├┼┤┌┬┐")


def draw_box(d, text, x, y, color):
    """Draw box-drawing characters as lines so borders join across rows."""
    cw = d.textlength("─", font=FONT)
    ym = y + LH // 2
    for c in text:
        xm = x + cw / 2
        if c in LEFT:
            d.line([(x, ym), (xm, ym)], fill=color)
        if c in RIGHT:
            d.line([(xm, ym), (x + cw, ym)], fill=color)
        if c in UP:
            d.line([(xm, y), (xm, ym)], fill=color)
        if c in DOWN:
            d.line([(xm, ym), (xm, y + LH)], fill=color)
        x += cw
    return x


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
            if text and set(text) <= BOX:
                x = draw_box(d, text, x, y, color)
                continue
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

# 3. Recommendations, as the bordered tables Claude Code draws
WIDTHS = (2, 44, 6, 40)


def border(left, mid, right):
    return [(left + mid.join("─" * (w + 2) for w in WIDTHS) + right, DIM, False)]


def cells(values, styles):
    out = [("│", DIM, False)]
    for v, w, (color, bold) in zip(values, WIDTHS, styles):
        out += [(" " + v.ljust(w) + " ", color, bold), ("│", DIM, False)]
    return out


HEAD = [(FG, True)] * 4
BODY = [(DIM, False), (FG, False), (YELLOW, True), (NOTE, False)]


def table(title, color, rows):
    add([(title, color, True)], 350)
    add(border("┌", "┬", "┐"), 90)
    add(cells(("#", "Item", "Size", "Notes"), HEAD), 90)
    add(border("├", "┼", "┤"), 90)
    for r in rows:
        assert all(len(v) <= w for v, w in zip(r, WIDTHS)), r
        add(cells(r, BODY), 230)
    add(border("└", "┴", "┘"), 120)


add(L(("Free: ", DIM), ("143 GB", ORANGE, True), (" of 926 GB (85% used)", DIM)), 400)
add([])
table("Safe to delete: rebuilds itself or nothing uses it (about 99 GB)", GREEN, [
    ("1", "Simulator runtimes iOS 17.x + watchOS 11.2", "~31 GB", "No simulators use them. 18.2, 26.5 stay"),
    ("2", "iPad restore file .ipsw (~/Library/iTunes)", "9.8 GB", "Apple re-downloads it if ever needed"),
    ("3", "iOS DeviceSupport for 27.0 beta", "~6 GB", "Phone runs 27.2.1; those files stay"),
    ("4", "JetBrains caches (~/Library/Caches)", "18 GB", "Rebuilt; IDEs re-index once"),
    ("5", "Gradle caches (~/.gradle/caches)", "7.3 GB", "Re-downloaded; gradle.properties stays"),
    ("6", "Flutter build/ and .dart_tool/", "27 GB", "Rebuilt; .aab/.ipa release files kept"),
])
add([])
table("Your call: may hold something you want (about 11 GB)", ORANGE, [
    ("7", "~/Downloads/old-macbook-backup.zip", "7.9 GB", "Old Mac backup, modified 10 Sep"),
    ("8", "5 old git worktrees", "~3 GB", "Merged, no unsaved work; branches stay"),
])
add([])
add(L(("Deleting all the safe items frees about 99 GB. Reply with the numbers to delete.", FG, True)), 4200)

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
