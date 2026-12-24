"""Balancing model for Guardian I. The prices are set by hand below;
the strategies then check that no order of buying is a trap.

    python3 tools/balance.py            # report
    python3 tools/balance.py --write    # also write the prices into upgrades.gd
    python3 tools/balance.py --fit      # work the prices out again from the waits in WAIT
"""
import pathlib
import re
import sys

UPGRADES = pathlib.Path(__file__).parent.parent / "godot" / "slice" / "upgrades.gd"
AIM = 0.6            # share of a tool's ceiling a real player reaches
UNIT = 0.25          # square metres per moss
# (square metres of coat, mean toughness cost, mean value) in the order played
REGIONS = [("right hand", 1465, 1.09, 1.05), ("left hand", 1428, 1.54, 1.05), ("right arm", 1379, 4.29, 1.29),
           ("left arm", 1353, 4.78, 1.24), ("right leg", 3655, 8.57, 1.54), ("left leg", 3667, 9.73, 1.49),
           ("chest and back", 5793, 15.89, 1.90), ("head", 3630, 23.09, 2.42)]
MOUNTAIN = [("front right leg", 997, 23.04, 2.06),
            ("front left leg", 989, 25.54, 2.06),
            ("back right leg", 445, 32.93, 2.38),
            ("back left leg", 437, 41.65, 2.61),
            ("southern slope", 5990, 68.52, 2.37),
            ("northern slope", 5137, 79.86, 2.31),
            ("head", 1465, 129.08, 2.72)]
TURN_SECONDS, TURNS = 30.0, 6
# What everything costs, in the order a balanced player buys it. Every price is at
# least the one before it, so each list in the shop runs from cheap to dear.
PRICES = [
    ("quick1", 40), ("sprint", 70), ("cloth_bag", 100), ("climb1", 180), ("gloves", 230), ("boots", 330),
    ("flow1", 390), ("scraper", 450), ("pixie1", 670), ("backpack", 750), ("burst1", 1000), ("quick2", 1200),
    ("mitts1", 1350), ("wide_scraper", 1350), ("wings1", 1400), ("clover1", 1500), ("climb2", 1650), ("pixies", 1650),
    ("backpack2", 1650), ("spice1", 1650), ("legs", 1650), ("portable", 1650), ("brush", 1800), ("mitts2", 2050),
    ("sprint2", 2200), ("rotary", 2350), ("flow2", 2350), ("climb3", 2350), ("bright", 2350), ("backpack3", 2350),
    ("rotary2", 2350), ("dexterity", 2500), ("grapple", 3150), ("burst2", 3350), ("vacuum", 3500), ("courier", 3850),
    ("spider", 3850), ("cyclone", 3850), ("spice2", 3900), ("bottomless", 4300), ("sprayer", 4400), ("cloak", 4900),
    ("swarm", 5050), ("sprayer2", 5050), ("wind_boots", 5350), ("compression", 5600), ("mitts3", 5750), ("wind_staff", 6200),
    ("connection", 6650), ("greater", 6750), ("levitation", 6850), ("ancient_staff", 7150),
]
MOUNTAIN_PRICES = [
    ("keen_eye", 3550), ("flow3", 3750), ("mitts4", 4100), ("spice3", 4100), ("stone_grip", 4600), ("runed_scraper", 4600),
    ("burst3", 4600), ("charm1", 4600), ("wings3", 4600), ("clover2", 4600), ("stride", 4600), ("deep_hands", 4600),
    ("spice4", 4600), ("charm2", 4600), ("elders", 4600), ("sun_staff", 5100), ("dexterity2", 6100), ("charm3", 6900),
    ("swarm2", 7350), ("spice5", 8350), ("burst4", 9100), ("charm4", 9800), ("mitts5", 10500), ("deep_hands2", 10500),
    ("star_sprayer", 10500), ("charm5", 11250),
]
PIXIES = ["pixie1", "mitts1", "wings1", "pixies", "mitts2", "bright", "swarm", "mitts3", "greater", "elders", "mitts4", "wings3", "swarm2", "mitts5"]
PIXIE_AIM = 0.7      # share of the time a pixie is at a patch and not on the way
MITTS = {"mitts1": 1.4, "mitts2": 1.3, "mitts3": 1.25, "mitts4": 1.25, "mitts5": 1.25}
WINGS = {"wings1": 1.3, "bright": 1.3, "wings3": 1.3}


FLOW = {"flow1": 0.4, "flow2": 0.6, "flow3": 0.8}
FLOW_AIM = 0.6       # how full the rhythm is, on average
BURST = {"burst1": 9.0, "burst2": 7.0, "burst3": 5.0, "burst4": 3.5}
CLAP = 1.5           # seconds of work in one clap
CHARMS = {"charm1": 0.08, "charm2": 0.08, "charm3": 0.08, "charm4": 0.10, "charm5": 0.12}
SPICE = ["spice1", "spice2", "spice3", "spice4", "spice5"]
SURPRISE, TENTHS = 0.12, 0.08      # what surprises and every tenth cleaned pay, beside the moss
# Minutes to wait for the next thing: at the start of a guardian, and at its end.
THRIFT = 0.88        # so that nobody needs luck to buy it all
WAIT = {1: (0.42, 3.5), 2: (2.1, 3.6)}


def pixie_rate(owned):
    """m2/s of soft moss from all of them, as in slice/pixies.gd"""
    if "pixie1" not in owned:
        return 0.0
    out = 0.6 * (10 if "swarm2" in owned else 7 if "swarm" in owned else 3 if "pixies" in owned else 1) * PIXIE_AIM
    for k, v in list(MITTS.items()) + list(WINGS.items()) + [("elders", 2.0)]:
        out *= v if k in owned else 1.0
    return out


BAGS = {m[1]: int(m[2]) for m in re.finditer(r'"id": "(\w+)".*?"capacity": (\d+)', UPGRADES.read_text())}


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
    ceiling *= 1.5 if "dexterity2" in owned else 1.3 if "dexterity" in owned else 1.0
    ceiling *= 1.0 + 0.15 * sum(k in owned for k in ("deep_hands", "deep_hands2"))
    ceiling *= 1.0 + sum(v for k, v in CHARMS.items() if k in owned)
    ceiling *= 1.0 + FLOW_AIM * max([0.2] + [v for k, v in FLOW.items() if k in owned])
    ceiling *= 1.0 + max([0.0] + [CLAP / v for k, v in BURST.items() if k in owned])
    coat = (ceiling * AIM + pixie_rate(owned)) / toughness
    # time lost walking to empty the bag
    luck = SURPRISE * (1.7 if "clover2" in owned else 1.4 if "clover1" in owned else 1.0)
    magic = coat * value / UNIT * (1.0 + luck + TENTHS) * (1.0 + 0.1 * sum(k in owned for k in SPICE))
    lost = 0.0
    if "connection" not in owned:
        bag = max([BAGS["pouch"]] + [v for k, v in BAGS.items() if k in owned])
        trip = 14.0 * (0.75 if "boots" in owned else 1.0) * (0.7 if "sprint" in owned else 1.0)
        if "portable" in owned or "courier" in owned:
            trip = 1.5
        lost = (coat * value / UNIT / bag) * trip
    share = 1.0 / (1.0 + lost)
    # reaching moss higher up
    if "climb1" not in owned:
        share *= 0.85
    share *= 1.0 + 0.04 * sum(k in owned for k in ("climb2", "climb3", "grapple", "spider", "legs", "cloak", "levitation", "wind_boots", "sprint2"))
    return magic * share, coat * share


def nice(price):
    step = 10 if price < 1000 else 50 if price < 10000 else 250
    return int(round(price / step)) * step


def fit(land, order, start=()):
    """Prices such that each thing takes a little longer to earn than the one before."""
    tools = load()[0]
    regions = MOUNTAIN if land == 2 else REGIONS
    spans = []
    owned, out = set(start), []
    region, left, money, waited, least = 0, regions[0][1], 0.0, 0.0, 40
    first, last = WAIT[land]
    for n, item in enumerate(order):
        want = 60.0 * (first + (last - first) * (n / (len(order) - 1)) ** 0.8)
        got = 0.0
        while want > 0.0:
            _, area, toughness, value = regions[region]
            magic, coat = rates(owned, tools, toughness, value)
            got += magic
            left -= coat
            want -= 1.0
            if left <= 0.0 and region < len(regions) - 1:
                region += 1
                left += regions[region][1]
        least = max(least, nice(got * THRIFT))
        out.append((item, least))
        owned.add(item)
    return out


def keep(land, table):
    """write the prices into this file and into upgrades.gd"""
    here = pathlib.Path(__file__)
    text = here.read_text()
    for name, price in table:
        text = re.sub(r'\("%s", \d+\),' % name, '("%s", %d),' % (name, price), text, count=1)
    here.write_text(text)
    write(table)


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
    if "--fit" in sys.argv:
        PRICES[:] = fit(1, [k for k, _ in PRICES])
        MOUNTAIN_PRICES[:] = fit(2, [k for k, _ in MOUNTAIN_PRICES], {k for k, _ in PRICES} | {"hands", "pouch"})
        keep(1, PRICES)
        keep(2, MOUNTAIN_PRICES)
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


def unlucky():
    """No surprise ever caught, and the spices bought last: everything must still be affordable."""
    global SURPRISE
    was, SURPRISE = SURPRISE, 0.0
    tools, prices, needs = load()
    last = lambda table: [k for k, _ in table if k not in SPICE] + [k for k, _ in table if k in SPICE]
    one, _, left, spare = play(tools, needs, last(PRICES), prices=prices)
    print("UNLUCKY  valley: %d of %d bought, %d magic over" % (len(one), len(PRICES), spare))
    two, _, left, spare = play(tools, needs, last(MOUNTAIN_PRICES), prices=everything(), regions=MOUNTAIN, start=set(prices) | {"hands", "pouch"})
    print("UNLUCKY  mountain: %d of %d bought, %d magic over" % (len(two), len(MOUNTAIN_PRICES), spare))
    SURPRISE = was


if __name__ == "__main__":
    main()
    mountain()
    unlucky()
