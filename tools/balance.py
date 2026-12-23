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
REGIONS = [("right hand", 1465, 1.09, 1.05), ("left hand", 1428, 1.10, 1.05), ("right arm", 1379, 1.70, 1.29),
           ("left arm", 1353, 1.62, 1.24), ("right leg", 3655, 2.37, 1.54), ("left leg", 3667, 2.26, 1.49),
           ("chest and back", 5793, 3.20, 1.90), ("head", 3630, 4.37, 2.42)]
MOUNTAIN = [("front right leg", 997, 12.80, 2.06),
            ("front left leg", 989, 12.77, 2.06),
            ("back right leg", 445, 14.97, 2.38),
            ("back left leg", 437, 16.66, 2.61),
            ("southern slope", 5990, 15.23, 2.37),
            ("northern slope", 5137, 14.79, 2.31),
            ("head", 1465, 17.93, 2.72)]
MOUNTAIN_SCHEDULE = [("keen_eye", 0.02), ("stone_grip", 0.06), ("runed_scraper", 0.12), ("charm1", 0.21), ("stride", 0.30),
                     ("elders", 0.40), ("charm2", 0.49), ("deep_hands", 0.58), ("sun_staff", 0.67), ("charm3", 0.78)]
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
PIXIE = {"elders": 0.8, "pixie1": 0.08, "pixies": 0.16, "bright": 0.35, "swarm": 0.7, "greater": 0.3}  # m2/s added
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
    later = set(re.findall(r'"id": "(\w+)",[^}]*?"land": 2', text))
    for name in later:
        prices.pop(name)
    return tools, prices, needs


def everything():
    """what the mountain sells, on top of the valley"""
    text = UPGRADES.read_text()
    return {m[1]: int(m[2]) for m in re.finditer(r'"id": "(\w+)",[^}]*?"price": (\d+)[^}]*?"land": 2', text)}


def rates(owned, tools, toughness, value):
    """magic per second and coat per second with what is owned"""
    ceiling = max(rate for name, rate in tools.items() if name in owned or name == "hands")
    if ceiling == tools["hands"] and "quick1" not in owned:
        ceiling *= 0.8
    ceiling *= (1.0 + 0.3 * ("dexterity" in owned) + 0.15 * ("quick2" in owned)) * (1.0 + 0.15 * ("deep_hands" in owned)) * (1.0 + 0.08 * sum(k in owned for k in ("charm1", "charm2", "charm3")))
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


def play(tools, needs, order, prices=None, schedule=None, regions=None, start=()):
    """Plays the whole giant. With a schedule it returns the prices that fit it;
    with prices it returns when each thing was bought."""
    owned, bought, out = set(start), [], {}
    REGIONS = regions or globals()["REGIONS"]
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


def mountain(write):
    """Guardian II, starting with everything from the valley."""
    tools, prices, needs = load()
    start = set(prices) | {"hands", "pouch"}
    order = [k for k, _ in MOUNTAIN_SCHEDULE]
    planned, total, _, _ = play(tools, needs, order, schedule=dict(MOUNTAIN_SCHEDULE), regions=MOUNTAIN, start=start)
    if write:
        text = UPGRADES.read_text()
        for name, price in planned.items():
            text = re.sub(r'("id": "%s",[^}]*?"price": )\d+' % name, r"\g<1>%d" % price, text, count=1)
        UPGRADES.write_text(text)
    later = everything()
    when, total, missed, _ = play(tools, needs, order, prices=later, regions=MOUNTAIN, start=start)
    print("MOUNTAIN finishes %4.0f min, %d of %d bought, total price %d" % (total, len(when), len(order), sum(later.values())))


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
    mountain("--write" in sys.argv)
