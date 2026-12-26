"""The little noises people make when you speak to them: a hum, an "ohh", a chuckle. Never words.

    python3 assets/make_grunts.py               what would be made, and how many characters: costs nothing
    python3 assets/make_grunts.py speak         make every one that is missing (ElevenLabs)
    python3 assets/make_grunts.py speak wizard0 make these again

The key is found the way make_narration.py finds it, and is never printed.
"""
import json, os, subprocess, sys, urllib.error, urllib.request
from concurrent.futures import ThreadPoolExecutor
from make_narration import MODEL, key

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "grunts")
# who: [voice, longest in seconds, what they utter]
WHO = {
    "wizard": ["pqHfZKP75CvOlQylNhV4", 1.5, ["Ohhh!", "Hmmm...", "Ah-ha!", "Mm-hmm.", "Ohoho!"]],
    "bodkin": ["N2lVS1w4EtoT3dr4eOWO", 1.6, ["Hm-hm-hm-hmm.", "Heh-heh-heh.", "Hmmmm?", "Ohh-hoh.", "Mm-mm-mmm!"]],
    "man": ["JBFqnCBsd6RMkjVDRZzb", 1.2, ["Hm!", "Ohh!", "Mm-hm.", "Ah!"]],
    "woman": ["pFZP5JQG7iQjIQuC4Bku", 1.2, ["Ooh!", "Mm-hm!", "Ahh!", "Hmm?"]],
    "child": ["cgSgspJ2msm6clMCkdW9", 1.1, ["Ooh!", "Hihihi!", "Uh-huh!"]],
}


def make(name, voice, longest, sound):
    ask = urllib.request.Request("https://api.elevenlabs.io/v1/text-to-speech/%s?output_format=mp3_44100_128" % voice,
        data=json.dumps({"text": sound, "model_id": MODEL, "voice_settings": {"stability": 0.5, "similarity_boost": 0.75}}).encode(),
        headers={"xi-api-key": key(), "Content-Type": "application/json"})
    try:
        heard = urllib.request.urlopen(ask, timeout=90).read()
    except urllib.error.HTTPError as wrong:
        return "%s: %d %s" % (name, wrong.code, wrong.read().decode(errors="replace")[:300])
    trim = "silenceremove=start_periods=1:start_threshold=-42dB"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", "-", "-af",
        "%s,areverse,%s,areverse,atrim=0:%g,highpass=f=70,lowpass=f=7500,afade=t=in:d=0.02,areverse,afade=t=in:d=0.12,areverse" % (trim, trim, longest),
        "-ar", "44100", "-ac", "1", "-c:a", "libvorbis", "-q:a", "4", os.path.join(OUT, name + ".ogg")], input=heard, check=True)
    level(name)
    return name + " made"


def level(name):
    """All equally loud, by the parts where there is something to hear (too short for loudnorm)."""
    import numpy as np
    path = os.path.join(OUT, name + ".ogg")
    x = np.frombuffer(subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-f", "f32le", "-ac", "1", "-"], capture_output=True, check=True).stdout, "<f4")
    loud = np.sort(np.abs(x))[len(x) // 3:]
    much = min(0.095 / np.sqrt(np.mean(loud ** 2)), 0.6 / np.abs(x).max())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", path, "-af", "volume=%g" % much, "-c:a", "libvorbis", "-q:a", "4", path + ".new.ogg"], check=True)
    os.replace(path + ".new.ogg", path)


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    if sys.argv[1:2] == ["level"]:
        sys.exit([level(f[:-4]) for f in sorted(os.listdir(OUT)) if f.endswith(".ogg")] and None)
    chosen = sys.argv[2:]
    todo = []
    for who, (voice, longest, sounds) in WHO.items():
        for n, sound in enumerate(sounds):
            name = "%s%d" % (who, n)
            if name in chosen or not chosen and not os.path.exists(os.path.join(OUT, name + ".ogg")):
                todo.append((name, voice, longest, sound))
    print("%d sounds, %d characters" % (len(todo), sum(len(row[3]) for row in todo)))
    if sys.argv[1:2] == ["speak"]:
        for said in ThreadPoolExecutor(3).map(lambda row: make(*row), todo):
            print(said)
