"""assets/install-claude-code.gif: installing the plugin in Claude Code.

The command output is what `claude plugin marketplace add` and `claude plugin install`
printed in a real run (Claude Code 2.1.347).
Run from the repo root: python3 tools/demo_install_claude.py
"""
from termgif import Term, L, DIM, GREEN, BLUE, CYAN, PURPLE

t = Term("Terminal  —  install storage-cleanup", rows=17)
SHELL = [("$ ", GREEN, True)]


def run(cmd, output, hold=900):
    t.pause(500)
    t.type_line(SHELL, cmd, per=40, chunk=2)
    t.snap(300)
    for line, ms in output:
        t.add(line, ms)
    t.snap(hold)
    t.add([])


run("claude plugin marketplace add mrkhoa99/storage-cleanup-skill", [
    (L(("Refreshing marketplace cache (timeout: 120s)…", DIM)), 350),
    (L(("Cloning repository (timeout: 120s): https://github.com/mrkhoa99/storage-cleanup-skill.git", DIM)), 700),
    (L(("Clone complete, validating marketplace…", DIM)), 450),
    (L(("✔ ", GREEN, True), "Successfully added marketplace: storage-cleanup (declared in user settings)"), 300),
])
run("claude plugin install storage-cleanup@storage-cleanup", [
    (L(("Installing plugin \"storage-cleanup@storage-cleanup\"...", DIM)), 600),
    (L(("✔ ", GREEN, True), "Successfully installed plugin: storage-cleanup@storage-cleanup (scope: user)"), 300),
])

# Then use it inside Claude Code
t.pause(400)
t.type_line(SHELL, "claude", per=60, chunk=1)
t.snap(500)
t.add([])
t.pause(500)
t.type_line([("> ", BLUE, True)], "/storage-cleanup", color=CYAN, per=90, chunk=1)
t.lines[-1] = [("> ", BLUE, True), ("/storage-cleanup", CYAN, True),
               ("  [quick | large | apps | dev | system | all]", DIM, False)]
t.snap(1200)
t.add([])
t.add(L(("Installed. Type ", PURPLE), ("/storage-cleanup", CYAN, True),
        (" in Claude Code, or just ask \"my disk is full, what can I delete?\"", PURPLE)), 4500)

t.save("assets/install-claude-code.gif")
