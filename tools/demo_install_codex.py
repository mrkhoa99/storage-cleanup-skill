"""assets/install-codex.gif: installing the skill for Codex.

The install commands are the ones in the README; git prints only the "Cloning into" line
when not attached to a terminal, mkdir and ln print nothing. The Codex part is a simplified
replay of starting the skill with $storage-cleanup (tested with Codex CLI 0.178).
Run from the repo root: python3 tools/demo_install_codex.py
"""
from termgif import Term, L, FG, DIM, GREEN, BLUE, CYAN, PURPLE

t = Term("Terminal  —  install storage-cleanup for Codex", rows=17)
SHELL = [("$ ", GREEN, True)]


def run(cmd, output, hold=700):
    t.pause(450)
    t.type_line(SHELL, cmd, per=40, chunk=2)
    t.snap(300)
    for line, ms in output:
        t.add(line, ms)
    t.snap(hold)


run("git clone https://github.com/mrkhoa99/storage-cleanup-skill ~/storage-cleanup-skill", [
    (L(("Cloning into '/Users/you/storage-cleanup-skill'...", DIM)), 900),
])
run("mkdir -p ~/.agents/skills", [], hold=300)
run("ln -s ~/storage-cleanup-skill/skills/storage-cleanup ~/.agents/skills/storage-cleanup",
    [], hold=500)
run("ls ~/.agents/skills", [
    (L(("storage-cleanup", CYAN, True)), 300),
], hold=900)

# Then use it inside Codex
t.add([])
t.pause(300)
t.type_line(SHELL, "codex", per=60, chunk=1)
t.snap(500)
t.add([])
t.pause(500)
t.type_line([("› ", BLUE, True)], "$storage-cleanup", color=CYAN, per=90, chunk=1)
t.add(L(("  storage-cleanup  ", CYAN, True),
        ("Find what fills your disk and delete only what you approve", DIM)), 1100)
t.lines.pop()
for word in ["", " ", " d", " de", " dev"]:
    t.lines[-1] = [("› ", BLUE, True), ("$storage-cleanup", CYAN, True), (word, FG, False)]
    t.snap(110, cursor=True)
t.snap(1200)
t.add([])
t.add(L(("Installed. Type ", PURPLE), ("$storage-cleanup", CYAN, True),
        (" in Codex, or ", PURPLE), ("$storage-cleanup dev", CYAN, True),
        (" for developer caches only.", PURPLE)), 4500)

t.save("assets/install-codex.gif")
