"""Balancing model for Guardian I. The prices are set by hand below;
the strategies then check that no order of buying is a trap.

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
REGIONS = [("right hand", 1465, 1.09, 1.05), ("left hand", 1428, 1.10, 1.05), ("right arm", 1379, 2.22, 1.29),
           ("left arm", 1353, 2.39, 1.24), ("right leg", 3655, 3.83, 1.54), ("left leg", 3667, 4.17, 1.49),
           ("chest and back", 5793, 6.64, 1.90), ("head", 3630, 9.36, 2.42)]
MOUNTAIN = [("front right leg", 997, 23.04, 2.06),
            ("front left leg", 989, 22.99, 2.06),
            ("back right leg", 445, 26.95, 2.38),
            ("back left leg", 437, 29.99, 2.61),
            ("southern slope", 5990, 27.41, 2.37),
            ("northern slope", 5137, 26.62, 2.31),
            ("head", 1465, 32.27, 2.72)]
TURN_SECONDS, TURNS = 30.0, 6
# What everything costs, in the order a balanced player buys it. Every price is at
# least the one before it, so each list in the shop runs from cheap to dear.
PRICES = [
    ("quick1", 40), ("sprint", 80), ("cloth_bag", 140), ("climb1", 240), ("gloves", 400),
    ("boots", 650), ("backpack", 850), ("scraper", 900), ("pixie1", 1000), ("quick2", 1200), ("mitts1", 1700),
    ("wide_scraper", 2000), ("wings1", 2200), ("climb2", 2450), ("pixies", 2600), ("legs", 2700), ("backpack2", 2900), ("brush", 3050), ("mitts2", 3100),
    ("sprint2", 3150), ("portable", 3250), ("rotary", 3350), ("climb3", 3450), ("bright", 3500),
    ("rotary2", 3600), ("dexterity", 3650), ("grapple", 3700), ("backpack3", 3750), ("vacuum", 3800),
    ("courier", 3850), ("spider", 3900), ("cyclone", 3950), ("bottomless", 4050),
    ("sprayer", 4100), ("cloak", 4150), ("compression", 4200), ("sprayer2", 4250), ("swarm", 4300),
    ("wind_boots", 4350), ("connection", 4400), ("mitts3", 4400), ("wind_staff", 4450), ("greater", 4500), ("levitation", 4600),
    ("ancient_staff", 4800),
]
MOUNTAIN_PRICES = [("keen_eye", 3000), ("stone_grip", 5500), ("runed_scraper", 7500), ("charm1", 10000), ("stride", 11500),
                   ("elders", 12500), ("charm2", 13500), ("deep_hands", 14500), ("sun_staff", 15500), ("charm3", 16500)]
PIXIES = ["pixie1", "mitts1", "wings1", "pixies", "mitts2", "bright", "swarm", "mitts3", "greater", "elders"]
PIXIE_AIM = 0.7      # share of the time a pixie is at a patch and not on the way
MITTS = {"mitts1": 1.4, "mitts2": 1.3, "mitts3": 1.25}
WINGS = {"wings1": 1.3, "bright": 1.3}


def pixie_rate(owned):
    """m2/s of soft moss from all of them, as in slice/pixies.gd"""
    if "pixie1" not in owned:
        return 0.0
    out = 0.6 * (7 if "swarm" in owned else 3 if "pixies" in owned else 1) * PIXIE_AIM
    for k, v in list(MITTS.items()) + list(WINGS.items()) + [("elders", 2.0)]:
        out *= v if k in owned else 1.0
    return out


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
    quick = 0.6 if "quick2" in owned else 0.7 if "quick1" in owned else 1.0
    ceiling = max(rate / (quick if name in ("hands", "gloves", "scraper", "wide_scraper") else 1.0)
                  for name, rate in tools.items() if name in owned or name == "hands")
    if "quick1" not in owned:
        ceiling *= 0.9                           # a click for every handful
    ceiling *= (1.0 + 0.3 * ("dexterity" in owned)) * (1.0 + 0.15 * ("deep_hands" in owned)) * (1.0 + 0.08 * sum(k in owned for k in ("charm1", "charm2", "charm3")))
    coat = (ceiling * AIM + pixie_rate(owned)) / toughness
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


def write(prices):
    text = UPGRADES.read_text()
    for name, price in prices:
        text = re.sub(r'("id": "%s",[^}]*?"price": )\d+' % name, r"\g<1>%d" % price, text, count=1)
    UPGRADES.write_text(text)


def mountain():
    """Guardian II, starting with everything from the valley."""
    tools, prices, needs = load()
    start = set(prices) | {"hands", "pouch"}
    order = [k for k, _ in MOUNTAIN_PRICES]
    later = everything()
    when, total, missed, _ = play(tools, needs, order, prices=later, regions=MOUNTAIN, start=start)
    print("MOUNTAIN finishes %4.0f min, %d of %d bought, total price %d" % (total, len(when), len(order), sum(later.values())))
    print("  bought at", " ".join("%s %.0f" % (k, t) for k, t in when.items()))


def main():
    for table in (PRICES, MOUNTAIN_PRICES):
        assert all(a[1] <= b[1] for a, b in zip(table, table[1:])), "prices must never fall"
    if "--write" in sys.argv:
        write(PRICES + MOUNTAIN_PRICES)
    tools, prices, needs = load()
    order = [k for k, _ in PRICES]
    print("total price of everything:", sum(prices.values()))
    tracks = {"balanced": order, "cheapest first": strategy(prices, needs, set()),
              "equipment first": strategy(prices, needs, set(tools)),
              "movement first": strategy(prices, needs, {"sprint", "sprint2", "boots", "legs", "climb1", "climb2", "climb3", "spider", "grapple", "cloak", "wind_boots", "levitation"}),
              "collection first": strategy(prices, needs, set(BAGS) | {"portable", "connection"}),
              "companions first": strategy(prices, needs, set(PIXIES) | {"courier"})}
    for name, track in tracks.items():
        when, total, missed, spare = play(tools, needs, track, prices=prices)
        times = sorted(when.values())
        gaps = [b - a for a, b in zip([0] + times, times)]
        print("%-17s finishes %4.0f min, %2d of %d bought, longest wait %4.1f min, climbing at %4.1f"
              % (name, total, len(when), len(track), max(gaps), when.get("climb1", -1)))
        if name == "balanced":
            print("  bought at", " ".join("%s %.1f" % (k, t) for k, t in when.items()))


if __name__ == "__main__":
    main()
    mountain()
