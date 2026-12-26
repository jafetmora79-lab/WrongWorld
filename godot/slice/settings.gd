extends RefCounted
## What the player chose in the menu. Kept in its own small file, never with the
## game, so nothing here can touch your progress.

static var file_name := "user://settings.json"
const FIRST := {"music": 0.6, "sound": 0.8, "mouse": 1.0, "view": 75.0, "picture": 1.0, "nights": true, "wide": false, "slot": 1, "graphics": -1, "steady": true, "frames": false, "keys": {}, "pads": {}, "stick": 1.0, "flip": false, "buzz": true}

static var now := {}

static func all() -> Dictionary:
	if now.is_empty():
		now = FIRST.duplicate()
		if FileAccess.file_exists(file_name):
			var read = JSON.parse_string(FileAccess.get_file_as_string(file_name))
			if read is Dictionary:
				for key: String in FIRST:
					if typeof(read.get(key)) == typeof(FIRST[key]) or (read.get(key) is float and FIRST[key] is int):
						now[key] = read[key]
		if int(now.graphics) < 0:            # not chosen yet: a browser has less to spare
			now.graphics = 1 if OS.has_feature("web") else 2
	return now

static func value(key: String) -> Variant:
	return all()[key]

static func choose(key: String, what: Variant) -> void:
	all()[key] = what
	var file := FileAccess.open(file_name, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(now))

## Two paths for sound, so music and the rest can be set apart.
## They are in default_bus_layout.tres: in a browser a bus added while the game runs ends
## up before the main one, which then feeds itself and is never heard. This is for tests.
static func buses() -> void:
	for bus in ["Music", "Sound"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")

static func apply(_tree: SceneTree) -> void:
	buses()
	for pair: Array in [["Music", "music"], ["Sound", "sound"]]:
		var bus := AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(float(value(pair[1])), 0.0001)))
		AudioServer.set_bus_mute(bus, float(value(pair[1])) < 0.01)

## Where a game in one of the three slots is kept. The first is where it always was.
static func path(base: String, slot: int) -> String:
	return base if slot <= 1 else base.trim_suffix(".json") + "_%d.json" % slot
