extends RefCounted
## The opening film on paper: its scenes, when each shot begins, what the storyteller
## says and when, and what is heard. Everything here is safe to change; slice/film.gd
## plays it and slice/intro.gd shows it.
##
## seconds   how long the scene lasts
## shots     when each camera shot of it begins, in seconds from the start of the scene
## black     seconds of darkness it fades in from; 0 is a straight cut
## music     [when, piece], pieces as in slice/music.gd; "" is silence. scheme, curse and years
##           are written to the second for their scenes (assets/make_music.py)
## air       what is heard all through it: a loop from assets/film and how loud, 0 to 1
## lines     [when, how long, words, voice]
##
## Recorded narration: put a file for a line in assets/narration, named after its `voice`
## (guardian_1.ogg, .wav or .mp3). It is played when the line appears, and the music steps
## back for it. A line without a file is only shown.

const VOICES := "res://assets/narration/"

const SCENES := [
	{"name": "guardian", "seconds": 12.0, "shots": [0.0, 4.9, 6.7, 9.6], "black": 1.6,
		"music": [[0.0, "title"]], "air": {"birds": 0.9, "village": 1.0, "wind": 0.4},
		"lines": [
			[1.1, 6.7, "Once upon a time, tucked away between the mountains,\nthere was a little village with a very big secret.", "guardian_1"],
			[8.3, 3.4, "Well... he was rather difficult to keep secret.", "guardian_2"]]},
	{"name": "tea", "seconds": 13.4, "shots": [0.0, 3.6, 6.3, 8.6], "black": 0.5,
		"music": [], "air": {"birds": 0.7, "village": 0.7, "wind": 0.2},
		"lines": [
			[0.4, 5.97, "He kept us safe from monsters, mountain trolls, and anything else\nfoolish enough to wander into our valley.", "tea_1"],
			[6.4, 3.2, "But most afternoons, he simply stayed for tea.", "tea_2"],
			[10.2, 2.8, "We gave him the biggest cup we had.", "tea_3"]]},
	{"name": "map", "seconds": 13.4, "shots": [0.0, 1.7, 3.5, 5.6, 9.0, 11.6], "black": 0.6,
		"music": [[0.0, "scheme"]], "air": {"wind": 0.8},
		"lines": [
			[0.35, 4.8, "Then one day, a wizard came along\nwho wanted the entire valley for himself.", "map_1"],
			[5.2, 2.65, "He'd even picked the perfect spot for his tower.", "map_2"],
			[7.9, 1.4, "Right where we lived.", "map_3"],
			[9.8, 3.4, "There was just one rather large obstacle.", "map_4"]]},
	{"name": "curse", "seconds": 20.8, "shots": [0.0, 2.8, 4.7, 7.8, 10.2, 12.6], "black": 0.7,
		"music": [[0.0, "curse"], [20.2, ""]], "air": {"crickets": 0.9, "wind": 0.3},
		"lines": [
			[0.3, 3.8, "Now, defeating a giant made of stone is terribly difficult.", "curse_1"],
			[4.15, 4.15, "Fortunately for the wizard, putting one to sleep\nwas considerably easier.", "curse_2"],
			[8.3, 4.6, "With a single curse, he covered our guardian\nin a strange, heavy moss.", "curse_3"],
			[12.95, 3.3, "And the deeper it grew...\nthe deeper he slept.", "curse_4"]]},
	{"name": "nap", "seconds": 18.8, "shots": [0.0, 6.3, 8.2, 9.8, 12.1, 15.6], "black": 0.8,
		"music": [[0.0, "years"]], "air": {"wind": 0.7},
		"lines": [
			[0.3, 3.35, "Days became weeks. Weeks became years.", "nap_1"],
			[3.7, 5.95, "The wizard took our lands, and little by little,\nwe began to forget what it felt like to be safe.", "nap_2"],
			[9.75, 3, "Our own wizard discovered that the curse could be broken.", "nap_3"],
			[13.55, 2.5, "Someone simply had to clean the giant.", "nap_4"],
			[16.15, 2.35, "Volunteers were rather scarce.", "nap_5"]]},
	{"name": "hero", "seconds": 19.4, "shots": [0.0, 4.6, 14.3], "black": 0.8,
		"music": [[0.0, "day"], [13.6, ""]], "air": {"birds": 0.8, "village": 0.5, "wind": 0.3},
		"lines": [
			[0.5, 2.8, "And then, one morning, you arrived.", "hero_1"],
			[3.4, 6.65, "Nobody knew your name. You hadn't a coin in your pocket,\nand your greatest ambition was to become a folk hero.", "hero_2"],
			[10.1, 1.95, "All you needed was a chance.", "hero_3"],
			[12.2, 3.1, "Admittedly... you'd imagined a sword.", "hero_4"],
			[16.5, 2.85, "Still. Everyone has to start somewhere.", "hero_5"]]},
	{"name": "title", "seconds": 6.0, "shots": [0.0, 3.8], "black": 0.0,
		"music": [], "air": {"birds": 0.6, "wind": 0.4}, "lines": []},
]

static func length() -> float:
	var out := 0.0
	for scene: Dictionary in SCENES:
		out += scene.seconds
	return out

## When a scene begins, in seconds from the start of the film.
static func start(n: int) -> float:
	var out := 0.0
	for k in n:
		out += SCENES[k].seconds
	return out

## [scene, seconds into it] at a moment of the film.
static func at(time: float) -> Array:
	for n in SCENES.size():
		if time < SCENES[n].seconds or n == SCENES.size() - 1:
			return [n, time]
		time -= SCENES[n].seconds
	return [0, 0.0]

static func shot(n: int, t: float) -> int:
	var out := 0
	for k in SCENES[n].shots.size():
		if t >= SCENES[n].shots[k]:
			out = k
	return out

## The recorded words of a line, or null while there are none.
static func voice(id: String) -> AudioStream:
	for end: String in ["ogg", "wav", "mp3"]:
		if ResourceLoader.exists(VOICES + id + "." + end):
			return load(VOICES + id + "." + end)
	return null
