"""Tiny terminal-replay GIF renderer shared by the README demos (Pillow + macOS Menlo)."""
from PIL import Image, ImageDraw, ImageFont

BG, BAR = (24, 26, 33), (40, 43, 52)
FG, DIM, NOTE = (220, 223, 228), (128, 134, 148), (178, 183, 194)
GREEN, YELLOW, BLUE = (126, 211, 133), (235, 200, 110), (120, 170, 255)
ORANGE, CYAN, PURPLE = (232, 145, 95), (110, 205, 215), (190, 150, 240)

BOX = set("─│┌┬┐├┼┤└┴┘")
LEFT, RIGHT = set("─┬┼┴┐┤┘"), set("─┬┼┴┌├└")
UP, DOWN = set("│├┼┤└┴┘"), set("│├┼┤┌┬┐")


def L(*segs):
    """Build a line from strings (default colour) and (text, colour[, bold]) tuples."""
    out = []
    for s in segs:
        if isinstance(s, str):
            out.append((s, FG, False))
        else:
            out.append((s[0], s[1], len(s) > 2 and s[2]))
    return out


class Term:
    def __init__(self, title, width=960, rows=27, size=14):
        self.title, self.W, self.ROWS = title, width, rows
        self.font = ImageFont.truetype("/System/Library/Fonts/Menlo.ttc", size)
        self.bold = ImageFont.truetype("/System/Library/Fonts/Menlo.ttc", size, index=1)
        self.LH, self.PAD, self.TOP = 20, 22, 44
        self.H = self.TOP + rows * self.LH + self.PAD
        self.lines, self.frames, self.durations = [], [], []

    # drawing -------------------------------------------------------------
    def _box(self, d, text, x, y, color):
        """Draw box-drawing characters as lines so borders join across rows."""
        cw, LH = d.textlength("─", font=self.font), self.LH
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

    def render(self, cursor=False):
        img = Image.new("RGB", (self.W, self.H), BG)
        d = ImageDraw.Draw(img)
        d.rectangle([0, 0, self.W, 30], fill=BAR)
        for i, c in enumerate([(237, 106, 94), (245, 191, 79), (98, 197, 84)]):
            d.ellipse([14 + i * 20, 9, 26 + i * 20, 21], fill=c)
        d.text((self.W // 2, 15), self.title, font=self.font, fill=DIM, anchor="mm")
        visible = self.lines[-self.ROWS:]
        y = self.TOP
        for i, line in enumerate(visible):
            x = self.PAD
            for text, color, bold in line:
                f = self.bold if bold else self.font
                if text and set(text) <= BOX:
                    x = self._box(d, text, x, y, color)
                    continue
                d.text((x, y), text, font=f, fill=color)
                x += d.textlength(text, font=f)
            if cursor and i == len(visible) - 1:
                d.rectangle([x + 1, y + 1, x + 9, y + 18], fill=FG)
            y += self.LH
        return img

    # timeline ------------------------------------------------------------
    def snap(self, ms, cursor=False):
        self.frames.append(self.render(cursor))
        self.durations.append(ms)

    def add(self, line, ms=160):
        self.lines.append(line)
        self.snap(ms)

    def type_line(self, prefix, text, color=FG, per=35, chunk=3, bold=False):
        self.lines.append(prefix + [("", color, bold)])
        for i in range(0, len(text) + 1, chunk):
            self.lines[-1] = prefix + [(text[:i], color, bold)]
            self.snap(per * chunk, cursor=True)
        self.lines[-1] = prefix + [(text, color, bold)]

    def pause(self, ms=700):
        """Empty prompt with a blinking-cursor feel before typing starts."""
        self.lines.append([])
        self.snap(ms)
        self.lines.pop()

    def spinner(self, text, done, steps=6, ms=260):
        for i in range(steps):
            line = L(("● ", CYAN), (text + "." * (i + 1), DIM))
            if i:
                self.lines[-1] = line
            else:
                self.lines.append(line)
            self.snap(ms)
        self.lines[-1] = L(("● ", GREEN), (done, DIM))
        self.snap(500)

    def table(self, title, color, header, rows, widths, body_styles):
        def border(left, mid, right):
            return [(left + mid.join("─" * (w + 2) for w in widths) + right, DIM, False)]

        def cells(values, styles):
            out = [("│", DIM, False)]
            for v, w, (c, b) in zip(values, widths, styles):
                out += [(" " + v.ljust(w) + " ", c, b), ("│", DIM, False)]
            return out

        self.add([(title, color, True)], 350)
        self.add(border("┌", "┬", "┐"), 90)
        self.add(cells(header, [(FG, True)] * len(widths)), 90)
        self.add(border("├", "┼", "┤"), 90)
        for r in rows:
            assert all(len(v) <= w for v, w in zip(r, widths)), r
            self.add(cells(r, body_styles), 230)
        self.add(border("└", "┴", "┘"), 120)

    # output --------------------------------------------------------------
    def save(self, path):
        """Shared adaptive palette keeps the GIF small and the colours stable."""
        # Build the palette from the last frame plus solid swatches of every theme colour,
        # so small areas (the window buttons) keep their exact colour.
        swatches = [(237, 106, 94), (245, 191, 79), (98, 197, 84), FG, DIM, NOTE,
                    GREEN, YELLOW, BLUE, ORANGE, CYAN, PURPLE, BG, BAR]
        ref = Image.new("RGB", (self.W, self.H + 40), BG)
        ref.paste(self.frames[-1], (0, 0))
        sw = self.W // len(swatches)
        for i, c in enumerate(swatches):
            ref.paste(c, (i * sw, self.H, (i + 1) * sw, self.H + 40))
        pal = ref.quantize(colors=128, method=Image.Quantize.MEDIANCUT)
        out = [f.quantize(palette=pal, dither=Image.Dither.NONE) for f in self.frames]
        out[0].save(path, save_all=True, append_images=out[1:], duration=self.durations,
                    loop=0, optimize=True, disposal=1)
        print(f"{path}: {len(self.frames)} frames, {sum(self.durations) / 1000:.1f}s")
