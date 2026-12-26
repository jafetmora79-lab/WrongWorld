"""The teller's voice for the opening film, spoken by ElevenLabs.

    python3 assets/make_narration.py            what would be spoken, and how many characters: costs nothing
    python3 assets/make_narration.py speak      make every line that has no recording yet
    python3 assets/make_narration.py speak tea_1 hero_4     make these again
    python3 assets/make_narration.py fit        only pace the recordings we have again: costs nothing

What comes back is kept whole in narration/takes; what the game plays is that, a little quicker.

The words come from slice/tale.gd, so the voice always says what is on the screen.
The key is read from ELEVENLABS_API_KEY, or from .env beside the repository; it is never printed.
"""
import json, os, re, subprocess, sys, urllib.error, urllib.request

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "narration")
TAKES = os.path.join(OUT, "takes")
VOICE = os.environ.get("NARRATOR", "L1aJrPa7pLJEyYlh3Ilq")      # chosen by the maker of the game
MODEL = "eleven_v4"

# how a line is said, where the words alone do not tell
MANNER = {
    "guardian_1": "[warmly]", "guardian_2": "[amused]", "tea_2": "[fondly]", "tea_3": "[fondly]",
    "map_1": "[lowering his voice]", "map_4": "[dryly]", "curse_2": "[dryly]", "curse_3": "[gravely]",
    "curse_4": "[softly]", "nap_1": "[softly]", "nap_2": "[wistfully]", "nap_5": "[dryly]",
    "hero_1": "[brightening]", "hero_4": "[amused]", "hero_5": "[warmly]",
}

# how much quicker than he spoke it (the pitch stays): the longer lines have pictures to keep up with
PACE = {"curse_1": 1.14, "curse_2": 1.14, "curse_3": 1.14, "nap_1": 1.14, "nap_2": 1.14, "nap_3": 1.12, "nap_4": 1.10, "nap_5": 1.10}
PACE_ELSE = 1.08


def lines():
    text = open(os.path.join(HERE, "..", "slice", "tale.gd"), encoding="utf-8").read()
    return [(name, words.replace("\\n", " "), float(long)) for long, words, name in
            re.findall(r'\[[\d.]+, ([\d.]+), "((?:[^"\\]|\\.)*)", "(\w+)"\]', text)]


def key():
    if os.environ.get("ELEVENLABS_API_KEY"):
        return os.environ["ELEVENLABS_API_KEY"]
    path = os.path.join(HERE, "..", "..", ".env")
    if os.path.exists(path):
        for row in open(path, encoding="utf-8"):
            if row.startswith("ELEVENLABS_API_KEY=") and row.split("=", 1)[1].strip():
                return row.split("=", 1)[1].strip().strip("\"'")
    sys.exit("Put a key in ELEVENLABS_API_KEY, or in .env")


def speak(name, words):
    said = (MANNER.get(name, "") + " " + words).strip()
    ask = urllib.request.Request(
        "https://api.elevenlabs.io/v1/text-to-speech/%s?output_format=mp3_44100_128" % VOICE,
        data=json.dumps({"text": said, "model_id": MODEL, "voice_settings": {"stability": 0.5, "similarity_boost": 0.75}}).encode(),
        headers={"xi-api-key": key(), "Content-Type": "application/json"})
    try:
        sound = urllib.request.urlopen(ask, timeout=90).read()
    except urllib.error.HTTPError as wrong:
        sys.exit("%s: %d %s" % (name, wrong.code, wrong.read().decode(errors="replace")[:400]))
    # no silence at either end, every line equally loud
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", "-", "-af",
        "silenceremove=start_periods=1:start_threshold=-45dB,areverse,silenceremove=start_periods=1:start_threshold=-45dB,areverse,"
        "loudnorm=I=-20:TP=-2:LRA=9", "-ar", "44100", "-ac", "1", "-c:a", "libvorbis", "-q:a", "5",
        os.path.join(TAKES, name + ".ogg")], input=sound, check=True)
    fit(name)


def fit(name):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", os.path.join(TAKES, name + ".ogg"), "-af", "atempo=%g" % PACE.get(name, PACE_ELSE),
        "-c:a", "libvorbis", "-q:a", "5", os.path.join(OUT, name + ".ogg")], check=True)


def seconds(name):
    return float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0",
        os.path.join(OUT, name + ".ogg")], capture_output=True, text=True, check=True).stdout)


if __name__ == "__main__":
    doing = len(sys.argv) > 1 and sys.argv[1] == "speak"
    chosen = sys.argv[2:]
    cost = 0
    for name, words, long in lines():
        have = os.path.exists(os.path.join(TAKES, name + ".ogg"))
        if chosen and name not in chosen:
            continue
        if have and "fit" in sys.argv[1:2]:
            fit(name)
        if not have or chosen:
            cost += len(MANNER.get(name, "") + " " + words)
            if doing:
                speak(name, words)
                have = True
        took = seconds(name) if have else 0.0
        print("%-11s %4.1f s on screen  %s  %s" % (name, long, "%4.1f s spoken%s" % (took, "  TOO LONG" if took > long else "") if have else "not recorded", words))
    print("%d characters %s" % (cost, "spoken" if doing else "to speak"))
