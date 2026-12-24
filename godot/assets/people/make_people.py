"""The people of the valley, sculpted: python3 godot/assets/people/make_people.py [name ...] [--fast]   (needs: pip install bpy)

The bones are the ones slice/figure.gd has always used, same names and order, so
every pose in the game fits; only where a joint sits is measured to each body.
"""
import pathlib
import sys
import time

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
from sculpt import reset  # noqa: E402
from cast import CAST  # noqa: E402
from town import TOWN  # noqa: E402
from beasts import BEASTS  # noqa: E402

CAST = {**CAST, **TOWN, **BEASTS}

OUT = pathlib.Path(__file__).resolve().parent.parent / "folk"

if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    fast = "--fast" in sys.argv
    for name in [a for a in sys.argv[1:] if not a.startswith("--")] or CAST:
        t = time.time()
        reset()
        who = CAST[name]()
        used = who.finish(OUT, 512 if fast else getattr(who, "picture", 1024), 8 if fast else 32)
        print(f"MADE {name}: {who.tris} triangles, {who.verts} corners, {len(who.parts)} parts, picture {used:.0%} used, {time.time() - t:.0f} s", dict(sorted(who.table.items(), key=lambda q: -q[1])[:9]), flush=True)
