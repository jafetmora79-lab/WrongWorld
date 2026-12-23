"""Balancing model for Guardian I. Prices come from a target buying schedule;
the other strategies then check that no order of buying is a trap.

    python3 tools/balance.py            # report
    python3 tools/balance.py --write    # also write the prices into upgrades.gd
"""
import pathlib
import re
import sys

UPGRADES = pathlib.Path(__file__).parent.parent / "godot" / "slice" / "upgrades.gd"
AIM = 0.6            # share of a tool's ceiling a real player reaches
UNIT = 0.25          # square metres per moss
# (square metres of coat, mean toughness cost, mean value) in the order played
REGIONS = [("right hand", 1530, 1.2, 1.15), ("left hand", 1490, 1.2, 1.15), ("right arm", 1540, 1.55, 1.4),
           ("left arm", 1500, 1.55, 1.4), ("right leg", 4250, 1.6, 1.45), ("left leg", 4230, 1.6, 1.45),
           ("chest", 4530, 1.75, 1.55), ("head", 3840, 1.85, 1.6)]
TURN_SECONDS, TURNS = 30.0, 6
# how much of him a balanced player has cleaned when each thing comes within reach
SCHEDULE = [
    ("sprint", 0.002),
    ("quick1", 0.005),
    ("cloth_bag", 0.008),
    ("climb1", 0.012),
    ("gloves", 0.02),
    ("boots", 0.045),
    ("backpack", 0.06),
    ("scraper", 0.08),
    ("quick2", 0.1),
    ("pixie1", 0.12),
    ("wide_scraper", 0.145),
    ("climb2", 0.17),
    ("legs", 0.195),
    ("backpack2", 0.22),
    ("brush", 0.245),
    ("sprint2", 0.27),
    ("portable", 0.295),
    ("rotary", 0.325),
    ("climb3", 0.355),
    ("pixies", 0.385),
    ("rotary2", 0.415),
    ("dexterity", 0.44),
    ("grapple", 0.465),
    ("backpack3", 0.49),
    ("vacuum", 0.515),
    ("courier", 0.54),
    ("spider", 0.565),
    ("cyclone", 0.59),
    ("bright", 0.615),
    ("bottomless", 0.64),
    ("sprayer", 0.66),
    ("cloak", 0.685),
    ("compression", 0.71),
    ("sprayer2", 0.735),
    ("swarm", 0.76),
    ("wind_boots", 0.785),
    ("connection", 0.81),
    ("wind_staff", 0.835),
    ("greater", 0.86),
    ("levitation", 0.875),
    ("ancient_staff", 0.89),
]
PIXIE = {"pixie1": 0.08, "pixies": 0.16, "bright": 0.35, "swarm": 0.7, "greater": 0.3}  # m2/s added
BAGS = {"cloth_bag": 75, "backpack": 150, "backpack2": 350, "backpack3": 750, "bottomless": 1500, "compression": 3000}


def load():
    text = UPGRADES.read_text()
    tools = {m[1]: float(m[2]) / float(m[3]) for m in
             re.finditer(r'"id": "(\w+)", "area": ([\d.]+),.*?"cooldown": ([\d.]+)', text)}
    prices = {m[1]: int(m[2]) for m in re.finditer(r'"id": "(\w+)",.*?"price": (\d+)', text)}
    needs = {m[1]: re.findall(r'"(\w+)"', m[2]) for m in re.finditer(r'"id": "(\w+)",.*?"needs": \[(.*?)\]', text)}
    ladder = list(tools)
    for before, after in zip(ladder, ladder[1:]):
        needs[after] = [before]
    return tools, prices, needs


def rates(owned, tools, toughness, value):
    """magic per second and coat per second with what is owned"""
    ceiling = max(rate for name, rate in tools.items() if name in owned or name == "hands")
    if ceiling == tools["hands"] and "quick1" not in owned:
        ceiling *= 0.8
    ceiling *= 1.0 + 0.3 * ("dexterity" in owned) + 0.15 * ("quick2" in owned)
    coat = ceiling * AIM / toughness + sum(v for k, v in PIXIE.items() if k in owned) / toughness
    # time lost walking to empty the bag
    magic = coat * value / UNIT
    lost = 0.0
    if "connection" not in owned:
        bag = max([30] + [v for k, v in BAGS.items() if k in owned])
        trip = 14.0 * (0.75 if "boots" in owned else 1.0) * (0.7 if "sprint" in owned else 1.0)
        if "portable" in owned or "courier" in owned:
            trip = 1.5
        lost = (magic / bag) * trip
    share = 1.0 / (1.0 + lost)
    # reaching moss higher up
    if "climb1" not in owned:
        share *= 0.85
    share *= 1.0 + 0.04 * sum(k in owned for k in ("climb2", "climb3", "grapple", "spider", "legs", "cloak", "levitation", "wind_boots", "sprint2"))
    return magic * share, coat * share


def play(tools, needs, order, prices=None, schedule=None):
    """Plays the whole giant. With a schedule it returns the prices that fit it;
    with prices it returns when each thing was bought."""
    owned, bought, out = set(), [], {}
    money, t, region, left = 0.0, 0.0, 0, REGIONS[0][1]
    spent_at = 0.0
    queue = list(order)
    while region < len(REGIONS):
        name, area, toughness, value = REGIONS[region]
        magic, coat = rates(owned, tools, toughness, value)
        money += magic
        left -= coat
        t += 1.0
        while queue:
            item = queue[0]
            if schedule is not None:
                if 1.0 - (left + sum(r[1] for r in REGIONS[region + 1:])) / sum(r[1] for r in REGIONS) < schedule[item]:
                    break
                out[item] = max(int(round((money - spent_at) / 10.0)) * 10, 40)
                spent_at = money
            else:
                if money < prices[item]:
                    break
                money -= prices[item]
                out[item] = t / 60.0
            owned.add(item)
            queue.pop(0)
        if left <= 0.0:
            region += 1
            if region < len(REGIONS):
                left += REGIONS[region][1]
                t += TURN_SECONDS * TURNS / len(REGIONS) + 40.0
    return out, t / 60.0, queue, money


def strategy(prices, needs, first):
    """Buys the cheapest thing open, with one track favoured (60% of its price)."""
    order, owned = [], {"hands", "pouch"}
    while True:
        open_ = [k for k in prices if k not in owned and all(n in owned for n in needs.get(k, []))]
        if not open_:
            return order
        pick = min(open_, key=lambda k: prices[k] * (0.4 if k in first else 1.0))
        order.append(pick)
        owned.add(pick)


def main():
    tools, prices, needs = load()
    order = [k for k, _ in SCHEDULE]
    planned, total, missed, _ = play(tools, needs, order, schedule=dict(SCHEDULE))
    if "--write" in sys.argv:
        text = UPGRADES.read_text()
        for name, price in planned.items():
            text = re.sub(r'("id": "%s",.*?"price": )\d+' % name, r"\g<1>%d" % price, text, count=1)
        UPGRADES.write_text(text)
        tools, prices, needs = load()
    print("never reached by the schedule:", missed or "nothing")
    print("total price of everything:", sum(prices.values()))
    tracks = {"balanced": order, "cheapest first": strategy(prices, needs, set()),
              "equipment first": strategy(prices, needs, set(tools)),
              "movement first": strategy(prices, needs, {"sprint", "sprint2", "boots", "legs", "climb1", "climb2", "climb3", "spider", "grapple", "cloak", "wind_boots", "levitation"}),
              "collection first": strategy(prices, needs, set(BAGS) | {"portable", "connection"}),
              "companions first": strategy(prices, needs, set(PIXIE) | {"courier"})}
    for name, track in tracks.items():
        when, total, missed, spare = play(tools, needs, track, prices=prices)
        times = sorted(when.values())
        gaps = [b - a for a, b in zip([0] + times, times)]
        print("%-17s finishes %4.0f min, %2d of %d bought, longest wait %4.1f min, climbing at %4.1f"
              % (name, total, len(when), len(track), max(gaps), when.get("climb1", -1)))


if __name__ == "__main__":
    main()
