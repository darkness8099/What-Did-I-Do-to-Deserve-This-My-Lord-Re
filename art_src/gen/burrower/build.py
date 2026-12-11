# Writes specs/characters/burrower/burrower.yaml: the template beside this file with the plates of the dome
# (plates.py) filled in. The spec is generated, so change the template or plates.py and run this again:
#   .venv\Scripts\python.exe gen/burrower/build.py
import io, subprocess, sys, os
here = os.path.dirname(os.path.abspath(__file__))
plates = subprocess.run([sys.executable, os.path.join(here, "plates.py")], capture_output=True, text=True, check=True).stdout.rstrip("\n")
tpl = io.open(os.path.join(here, "burrower.tpl.yaml"), encoding="utf-8").read()
assert "#PLATES#" in tpl
out = os.path.join(here, "..", "..", "specs", "characters", "burrower", "burrower.yaml")
io.open(out, "w", encoding="utf-8", newline="\n").write(tpl.replace("#PLATES#", plates))
print("written", os.path.normpath(out))
