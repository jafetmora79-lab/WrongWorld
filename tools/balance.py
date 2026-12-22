"""Rough pacing estimate: how long each tool takes to pay for the next.

    python3 tools/balance.py [efficiency]

Areas are the measured moss of each part of him (tests print them).  `efficiency`
is the share of a tool's ideal rate a real player manages: aiming, walking, overlap.
A guess until someone plays it with a stopwatch.
"""
import re
import sys
import pathlib

MOSS = {"Right hand": 5778, "Left hand": 5666, "Right arm": 5147, "Left arm": 5056,
        "Right leg": 10070, "Left leg": 10048, "Chest and belly": 17716, "Head": 15662}
UNIT = 0.25  # m2 per unit

source = (pathlib.Path(__file__).resolve().parents[1] / "godot" / "slice" / "tools.gd").read_text()
tools = []
for line in re.findall(r'\{"name".*\}', source):
    get = lambda key, d=0.0: float(m.group(1)) if (m := re.search(rf'"{key}": ([\d.]+)', line)) else d
    tools.append({"name": re.search(r'"name": "([^"]+)"', line).group(1), "kind": re.search(r'"kind": "(\w+)"', line).group(1),
                  "price": get("price"), "radius": get("radius"), "width": get("width"), "reach": get("reach"),
                  "carry": get("carry"), "pixies": get("pixies"), "auto": '"auto": true' in line})


def ideal_rate(t):
    """Units of moss per second with nothing in the way."""
    r = t["radius"]
    if t["kind"] == "hand":
        rate = 3.14 * r * r / (0.28 if t["name"] != "Reinforced gloves" else 0.34) / UNIT * 0.5
    elif t["kind"] == "rake":
        rate = t["width"] * (t["reach"] - 1.8) / 0.8 / UNIT
    elif t["kind"] == "vacuum":
        rate = 2 * r * 8.0 / UNIT              # sweeping the nozzle at 8 m/s
    elif t["kind"] == "washer":
        rate = 2 * r * 12.0 / UNIT
    else:
        rate = 2 * r * t["reach"] * 0.6 / 1.1 / UNIT
    return rate + t["pixies"] * 4.0


def trip_share(t):
    """Fraction of time spent carrying moss to a cauldron (25 m each way)."""
    if t["auto"]:
        return 0.0
    if t["kind"] == "rake":
        return 0.3
    return 6.0, t["carry"]


efficiency = float(sys.argv[1]) if len(sys.argv) > 1 else 0.12
total = sum(MOSS.values())
done = clock = 0.0
print(f"moss {total}, all tools {sum(t['price'] for t in tools):.0f}, efficiency {efficiency}")
for i, t in enumerate(tools):
    need = tools[i + 1]["price"] if i + 1 < len(tools) else total - done
    need = min(need, total - done)
    rate = ideal_rate(t) * efficiency
    seconds = need / rate
    trip = trip_share(t)
    if isinstance(trip, tuple):
        seconds += need / trip[1] * trip[0]
    else:
        seconds /= 1.0 - trip
    done += need
    clock += seconds
    print(f"{t['name']:24s} {ideal_rate(t):7.0f}/s ideal   {need:6.0f} moss   {seconds / 60:5.1f} min   at {clock / 60:6.1f}")
for a, b in zip(tools, tools[1:]):
    if ideal_rate(b) <= ideal_rate(a):
        print(f"WARNING: {b['name']} is not faster than {a['name']}")
turns = 6 * 7
print(f"turning animations {turns / 60:.1f} min; total about {(clock + turns) / 3600:.1f} h")
