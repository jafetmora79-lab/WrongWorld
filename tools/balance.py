"""Balancing model for both guardians. Prices and how hard each part grips are worked
out here and written into the game.

    python3 tools/balance.py            # report
    python3 tools/balance.py --fit      # work out prices and hardness again, and write them

What Bodkin sells opens as whole parts get clean (`opens` in upgrades.gd). Each part pays
for what opened before it: its moss is shared out over that list. How hard
the moss grips once so many parts are clean is then chosen so that the next one takes the
minutes in MINUTES with what you can own by then.
"""
import pathlib
import re
import sys

SLICE = pathlib.Path(__file__).parent.parent / "godot" / "slice"
UPGRADES = SLICE / "upgrades.gd"
AIM = 0.6            # share of a tool's ceiling a real player reaches
UNIT = 0.25          # square metres per moss
BONUS = 150          # for a restored part
# (part, square metres of coat, what a square metre of it really costs, mean value) in the order played.
# The cost is what the tools of that stage pay: wide flat patches and moss that suits a tool come cheaper
# than their mean toughness. Measured in the game, point by point.
VALLEY = [("right hand", 1431, 1.03, 1.05), ("left hand", 1365, 1.01, 1.06), ("right arm", 1872, 1.17, 1.27), ("left arm", 1863, 1.20, 1.26),
          ("right leg", 4220, 1.50, 1.53), ("left leg", 4207, 1.49, 1.48), ("chest and back", 5755, 1.82, 1.94), ("head", 3842, 2.11, 2.42)]
MOUNTAIN = [("front right leg", 997, 1.86, 2.13), ("front left leg", 989, 1.86, 2.10), ("back right leg", 445, 2.32, 2.41), ("back left leg", 437, 2.10, 2.50),
            ("southern slope", 5990, 1.63, 2.37), ("northern slope", 5137, 1.80, 2.31), ("head", 1465, 2.40, 2.72)]
# How long each part should take, in minutes. The first hand is as it was.
MINUTES = {1: [None, 11, 16, 18, 28, 30, 42, 36], 2: [14, 14, 5, 5, 58, 46, 28]}
# What a player buys beside each part, in that order, with how dear it is next to the others.
RUNE = (0.25, 0.35, 0.50)            # what a tool's three runes cost, next to the tool
PLAN = {
    1: [None,                        # the first hand: prices set by hand, see FIRST
        "wide_scraper:1350 wide_scraper* brush:1800 brush* mitts1:1350 wings1:1400 clover1:1500 climb2:1650 backpack2:1650",
        "rotary:2350 rotary* rotary2:2350 rotary2* spice1:1650 pixies:1650 legs:1650 mitts2:2050 sprint2:2200 flow2:2350 burst2:3350",
        "vacuum:3500 vacuum* dexterity:2900 portable:1650 climb3:2350 backpack3:2350 bright:2350 spice2:2800",
        "cyclone:4400 cyclone* grapple:3150 courier:3850 spider:3850 bottomless:4300 swarm:5050 cloak:4900",
        "sprayer:5400 sprayer* wind_boots:5350 compression:5600 mitts3:5750",
        "sprayer2:5600 sprayer2* wind_staff:6800 wind_staff* connection:6650 greater:6750 levitation:6850",
        "ancient_staff:9000 ancient_staff*"],
    2: ["keen_eye:3000 flow3:3750 mitts4:3400 stone_grip:3400",
        "runed_scraper:4600 runed_scraper* spice3:4100 charm1:4600",
        "dexterity2:6100 wings3:4600",
        "sun_staff:5100 sun_staff* elders:4600",
        "burst3:4600 clover2:4600 stride:4600 deep_hands:4600 spice4:4600 charm2:4600 charm3:6900 swarm2:7350 spice5:8350 burst4:9100 charm4:9800",
        "star_sprayer:10500 star_sprayer* mitts5:10500",
        "deep_hands2:6000 charm5:6500"],
}
FIRST = {"quick1": 40, "hands_1": 60, "sprint": 70, "cloth_bag": 100, "hands_2": 120, "climb1": 180, "hands_3": 200, "gloves": 230, "gloves_1": 80, "boots": 330, "flow1": 390,
         "gloves_2": 140, "scraper": 450, "scraper_1": 120, "gloves_3": 240, "pixie1": 670, "backpack": 750, "scraper_2": 200, "scraper_3": 320, "burst1": 1000, "quick2": 1200}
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
THRIFT = 0.86        # so that nobody needs luck to buy it all
POWER, MASTERY = 1.12, 1.10          # a rune of power, and about what a mastery is worth


def pixie_rate(owned):
    """m2/s of soft moss from all of them, as in slice/pixies.gd"""
    if "pixie1" not in owned:
        return 0.0
    out = 0.6 * (10 if "swarm2" in owned else 7 if "swarm" in owned else 3 if "pixies" in owned else 1) * PIXIE_AIM
    for k, v in list(MITTS.items()) + list(WINGS.items()) + [("elders", 2.0)]:
        out *= v if k in owned else 1.0
    return out


TEXT = UPGRADES.read_text()
BAGS = {m[1]: int(m[2]) for m in re.finditer(r'"id": "(\w+)".*?"capacity": (\d+)', TEXT)}
TOOLS = {m[1]: float(m[2]) / float(m[3]) for m in re.finditer(r'"id": "(\w+)", "area": ([\d.]+),.*?"cooldown": ([\d.]+)', TEXT)}
OPENS = {m[1]: int(m[2]) for m in re.finditer(r'"id": "(\w+)",[^}]*?"opens": (\d+)', TEXT)}


def prices_now():
    out = {m[1]: int(m[2]) for m in re.finditer(r'"id": "(\w+)",[^}]*?"price": (\d+)', TEXT)}
    for m in re.finditer(r'"(\w+)": \[(\d+), (\d+), (\d+)\]', TEXT):
        out.update({"%s_%d" % (m[1], n + 1): int(m[n + 2]) for n in range(3)})
    return out


def rate(tool, owned):
    """square metres of soft moss a second, at best"""
    quick = 0.6 if "quick2" in owned else 0.7 if "quick1" in owned else 1.0
    out = TOOLS[tool] / (quick if tool in ("hands", "gloves", "scraper", "wide_scraper") else 1.0)
    out *= (POWER if tool + "_1" in owned else 1.0) * (POWER if tool + "_2" in owned else 1.0)
    return out * (MASTERY if tool + "_3" in owned else 1.0)


def yields(owned):
    """what everything beside the moss itself adds to the magic"""
    luck = SURPRISE * (1.7 if "clover2" in owned else 1.4 if "clover1" in owned else 1.0)
    return (1.0 + luck + TENTHS) * (1.0 + 0.1 * sum(k in owned for k in SPICE))


def work(owned):
    """square metres of soft moss a second, all in all"""
    out = max(rate(t, owned) for t in TOOLS if t in owned or t == "hands")
    if "quick1" not in owned:
        out *= 0.9                           # a click for every handful
    out *= 1.5 if "dexterity2" in owned else 1.3 if "dexterity" in owned else 1.0
    out *= 1.0 + 0.15 * sum(k in owned for k in ("deep_hands", "deep_hands2"))
    out *= 1.0 + sum(v for k, v in CHARMS.items() if k in owned)
    out *= 1.0 + FLOW_AIM * max([0.2] + [v for k, v in FLOW.items() if k in owned])
    out *= 1.0 + max([0.0] + [CLAP / v for k, v in BURST.items() if k in owned])
    return out * AIM


def moves(owned, coat, value):
    """share of the time spent cleaning: the rest goes on the way to a cauldron"""
    lost = 0.0
    if "connection" not in owned:
        bag = max([BAGS["pouch"]] + [v for k, v in BAGS.items() if k in owned])
        trip = 14.0 * (0.75 if "boots" in owned else 1.0) * (0.7 if "sprint" in owned else 1.0)
        if "portable" in owned or "courier" in owned:
            trip = 1.5
        lost = coat * value / UNIT / bag * trip
    share = 1.0 / (1.0 + lost)
    if "climb1" not in owned:
        share *= 0.85
    return share * (1.0 + 0.04 * sum(k in owned for k in ("climb2", "climb3", "grapple", "spider", "legs", "cloak", "levitation", "wind_boots", "sprint2")))


def wants(land):
    """[(what, weight)] for each part"""
    out = []
    for line in PLAN[land]:
        if line is None:
            out.append(sorted(((k, v) for k, v in FIRST.items()), key=lambda p: list(FIRST).index(p[0])))
            continue
        items = []
        dear = 0
        for word in line.split():
            if word.endswith("*"):
                items += [("%s_%d" % (word[:-1], n + 1), dear * RUNE[n]) for n in range(3)]
            else:
                name, weight = word.split(":")
                dear = float(weight)
                items.append((name, dear))
        out.append(items)
    return out


def nice(price):
    step = 10 if price < 1000 else 50 if price < 10000 else 250
    return int(round(price / step)) * step


def fit_prices():
    out = dict(FIRST)
    owned = {"hands", "pouch"}
    for land, regions in ((1, VALLEY), (2, MOUNTAIN)):
        spare = 0.0
        for n, (items, region) in enumerate(zip(wants(land), regions)):
            income = region[1] * region[3] / UNIT * yields(owned) + BONUS
            if land == 1 and n == 0:
                spare = max(income * THRIFT - sum(FIRST.values()), 0.0)
            elif items:
                total = sum(w for _, w in items)
                money = income * THRIFT + spare
                # one scale for the whole list, but never absurdly dear nor cheap: what is over helps the next part
                scale = min(max(money / total, 0.45), 2.0)
                spare = max(money - scale * total, 0.0)
                for name, weight in items:
                    out[name] = nice(weight * scale)
            owned |= {k for k, _ in items}
    return out


# how much of your own pace the pixies kept up with before tools were locked and runes came:
# they are helped along (pixie_ease) to go on doing so
BESIDE = {1: [0.07, 0.08, 0.20, 0.20, 0.35, 0.38, 0.35, 0.34], 2: [0.35, 0.34, 0.36, 0.40, 0.40, 0.40, 0.40]}


def fit_ease(land, owned):
    out, owned = [], set(owned)
    for n, items in enumerate(wants(land)):
        owned |= {k for k, _ in items}
        out.append(max(round(BESIDE[land][n] * work(owned) / pixie_rate(owned), 1), out[-1] if out else 1.0))
    return out


def rising(prices):
    """nothing is cheaper than what it builds on"""
    lands = {m[1]: int(m[2]) for m in re.finditer(r'"id": "(\w+)",[^}]*?"land": (\d+)', TEXT)}
    chain = [(m[1], re.findall(r'"(\w+)"', m[2])) for m in re.finditer(r'"id": "(\w+)",[^}]*?"needs": \[(.*?)\]', TEXT)]
    ladder = list(TOOLS)
    chain += [(b, [a]) for a, b in zip(ladder, ladder[1:])]
    for _ in range(8):
        for name, needs in chain:
            for before in needs:
                if before in prices and name in prices and lands.get(name, 1) == lands.get(before, 1):
                    prices[name] = max(prices[name], prices[before])
    return prices


def part(land, n, region, grip, ease, prices, state):
    """one part from start to end: (when things were bought, minutes, what you have after it)"""
    owned, money, queue, t = set(state[0]), state[1], list(state[2]), state[3]
    queue += [k for k, _ in wants(land)[n]]
    when, start = {}, t
    _, area, tough, value = region
    left = float(area)
    while left > 0.0:
        coat = (work(owned) + pixie_rate(owned) * ease) / (tough * grip)
        coat *= moves(owned, coat, value)
        left -= coat * STEP
        t += STEP
        money += coat * STEP * value / UNIT * yields(owned)
        while queue and money >= prices[queue[0]]:
            item = queue.pop(0)
            money -= prices[item]
            owned.add(item)
            when[item] = t / 60.0
    return when, (t - start) / 60.0, (owned, money + BONUS, queue, t + 60.0)


STEP = 3.0


def play(land, regions, hard, ease, prices, owned):
    when, took, state = {}, [], (set(owned), 0.0, [], 0.0)
    for n, region in enumerate(regions):
        bought, minutes, state = part(land, n, region, hard[n], ease[n], prices, state)
        when.update(bought)
        took.append(minutes)
    return when, took, state[2], state[1]


NAMES = {1: ("giant.gd", "GRIP", "PIXIE_EASE"), 2: ("turtle.gd", "HILL_GRIP", "HILL_PIXIE_EASE")}


def row_now(land, which):
    text = (SLICE / NAMES[land][0]).read_text()
    return [float(x) for x in re.search(r"const %s := \[(.*?)\]" % NAMES[land][which], text)[1].split(",")]


def fit_hardness(land, regions, ease, prices, owned):
    hard, state = [], (set(owned), 0.0, [], 0.0)
    for n, want in enumerate(MINUTES[land]):
        low, high = (hard[-1] if hard else 1.0), 6000.0
        for _ in range(12 if want else 0):
            middle = (low * high) ** 0.5
            took = part(land, n, regions[n], middle, ease[n], prices, state)[1]
            low, high = (middle, high) if took < want else (low, middle)
        hard.append(float("%.3g" % low) if want else 1.0)
        state = part(land, n, regions[n], hard[n], ease[n], prices, state)[2]
    return hard


def write(prices, hard, ease):
    text = TEXT
    for name, price in prices.items():
        text = re.sub(r'("id": "%s",[^}]*?"price": )\d+' % name, r"\g<1>%d" % price, text, count=1)
    for tool in TOOLS:
        text = re.sub(r'"%s": \[\d+, \d+, \d+\]' % tool, '"%s": [%d, %d, %d]' % ((tool,) + tuple(prices["%s_%d" % (tool, n + 1)] for n in range(3))), text, count=1)
    UPGRADES.write_text(text)
    for land, (file, grips, eases) in NAMES.items():
        path = SLICE / file
        text = path.read_text()
        for name, row in ((grips, hard[land]), (eases, ease[land])):
            text = re.sub(r"const %s := \[.*?\]" % name, "const %s := [%s]" % (name, ", ".join("%.1f" % h for h in row)), text, count=1)
        path.write_text(text)


def main():
    global SURPRISE
    prices, hard, ease = prices_now(), {n: row_now(n, 1) for n in (1, 2)}, {n: row_now(n, 2) for n in (1, 2)}
    start = {"hands", "pouch"}
    valley = start | {k for items in wants(1) for k, _ in items}
    missing = set(prices) - valley - {k for items in wants(2) for k, _ in items}
    assert not missing, "not in the plan: %s" % missing
    for land in (1, 2):
        for n, items in enumerate(wants(land)):
            for k, _ in items:
                base = k[:-2] if k[-2:] in ("_1", "_2", "_3") else k
                assert OPENS.get(base, 0) <= n, "%s is bought before it opens" % k
    if "--fit" in sys.argv:
        prices.update(rising(fit_prices()))
        ease = {1: fit_ease(1, start), 2: fit_ease(2, valley)}
        hard = {1: fit_hardness(1, VALLEY, ease[1], prices, start), 2: fit_hardness(2, MOUNTAIN, ease[2], prices, valley)}
        write(prices, hard, ease)
    # every new tool beats the last one with all its runes in it, whatever potions you have
    ladder = list(TOOLS)
    for brew in ([], ["quick1"], ["quick1", "quick2"]):
        for a, b in zip(ladder, ladder[1:]):
            full = rate(a, set(brew) | {"%s_%d" % (a, n) for n in (1, 2, 3)})
            assert rate(b, set(brew)) >= full, "%s (%.1f) is no better than %s with its runes (%.1f), %s" % (b, rate(b, set(brew)), a, full, brew)
    for lucky in (True, False):
        was = SURPRISE
        SURPRISE = SURPRISE if lucky else 0.0
        for land, regions, own in ((1, VALLEY, start), (2, MOUNTAIN, valley)):
            when, took, left, money = play(land, regions, hard[land], ease[land], prices, own)
            print("%s %s: %d min (%s), %d bought, %d not, %d magic over" % ("valley  " if land == 1 else "mountain", "" if lucky else "without any luck", sum(took) + len(took),
                  " ".join("%.0f" % x for x in took), len(when), len(left), money), left[:6])
            if lucky:
                times = [0.0] + sorted(when.values())
                gaps = sorted(((b - a, k) for a, b, k in zip(times, times[1:], sorted(when, key=when.get))), reverse=True)[:3]
                print("   longest waits:", ", ".join("%.1f min for %s" % g for g in gaps), "| hardness", hard[land], "| pixies", ease[land])
                print("   ", " ".join("%s %.0f" % (k, v) for k, v in when.items()))
        SURPRISE = was


if __name__ == "__main__":
    main()
