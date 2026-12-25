extends Node
## Whatever is in your hands: keys you may change, and a controller. All of it is turned
## into the keys the game was written for before anything else sees it, so every screen
## works with either. Ask held() for what is kept pressed, and cap() for what to print
## on a key: it names the button of whatever you touched last.

const Settings := preload("res://slice/settings.gd")
const CLEAN := KEY_F13            # no such key on most boards: it stands for the click
const OURS := 99                  # the device of the keys made here
const TRIGGER := 100              # triggers are buttons too: this and their axis
const FREE := 0.18                # a stick at rest is never quite still

## id, what it does, its key, its button (-1: none)
const ACTIONS := [
	["forward", "Walk forward", KEY_W, -1],
	["back", "Walk back", KEY_S, -1],
	["left", "Walk left", KEY_A, -1],
	["right", "Walk right", KEY_D, -1],
	["jump", "Jump, glide, let go", KEY_SPACE, JOY_BUTTON_A],
	["run", "Run", KEY_SHIFT, JOY_BUTTON_LEFT_STICK],
	["clean", "Clean", CLEAN, TRIGGER + JOY_AXIS_TRIGGER_RIGHT],
	["use", "Use, talk, pour", KEY_E, JOY_BUTTON_X],
	["before", "Tool before", KEY_BRACKETLEFT, JOY_BUTTON_LEFT_SHOULDER],
	["next", "Next tool", KEY_BRACKETRIGHT, JOY_BUTTON_RIGHT_SHOULDER],
	["hook", "Grappling hook", KEY_Q, TRIGGER + JOY_AXIS_TRIGGER_LEFT],
	["brew", "Portable cauldron", KEY_C, JOY_BUTTON_Y],
	["broom", "Golden Broom", KEY_B, JOY_BUTTON_B],
	["rain", "Make it rain", KEY_F, JOY_BUTTON_DPAD_UP],
	["seek", "Show what is left", KEY_H, JOY_BUTTON_RIGHT_STICK],
	["map", "Big map", KEY_M, JOY_BUTTON_BACK],
	["skip", "Skip the tutorial", KEY_T, JOY_BUTTON_DPAD_DOWN],
	["home", "Back to the start", KEY_R, -1],
]
## What is printed on a key in the game's own words, and the action behind it.
const CAPS := {"E": "use", "H": "seek", "M": "map", "T": "skip", "B": "broom", "Q": "hook", "C": "brew", "F": "rain", "R": "home", "Space": "jump", "Shift": "run", "Click": "clean", "Hold click": "clean"}
const ARROWS := {JOY_BUTTON_DPAD_UP: KEY_UP, JOY_BUTTON_DPAD_DOWN: KEY_DOWN, JOY_BUTTON_DPAD_LEFT: KEY_LEFT, JOY_BUTTON_DPAD_RIGHT: KEY_RIGHT,
	JOY_BUTTON_LEFT_SHOULDER: KEY_LEFT, JOY_BUTTON_RIGHT_SHOULDER: KEY_RIGHT, JOY_BUTTON_A: KEY_SPACE, JOY_BUTTON_B: KEY_ESCAPE, JOY_BUTTON_START: KEY_ESCAPE}
const XBOX := {JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y", JOY_BUTTON_BACK: "View", JOY_BUTTON_START: "Menu", JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB", JOY_BUTTON_DPAD_UP: "Pad up", JOY_BUTTON_DPAD_DOWN: "Pad down", JOY_BUTTON_DPAD_LEFT: "Pad left", JOY_BUTTON_DPAD_RIGHT: "Pad right",
	TRIGGER + JOY_AXIS_TRIGGER_LEFT: "LT", TRIGGER + JOY_AXIS_TRIGGER_RIGHT: "RT"}
const SONY := {JOY_BUTTON_A: "Cross", JOY_BUTTON_B: "Circle", JOY_BUTTON_X: "Square", JOY_BUTTON_Y: "Triangle", JOY_BUTTON_BACK: "Share", JOY_BUTTON_START: "Options", JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
	TRIGGER + JOY_AXIS_TRIGGER_LEFT: "L2", TRIGGER + JOY_AXIS_TRIGGER_RIGHT: "R2"}
const NINTENDO := {JOY_BUTTON_A: "B", JOY_BUTTON_B: "A", JOY_BUTTON_X: "Y", JOY_BUTTON_Y: "X", JOY_BUTTON_BACK: "Minus", JOY_BUTTON_START: "Plus", JOY_BUTTON_LEFT_SHOULDER: "L", JOY_BUTTON_RIGHT_SHOULDER: "R",
	TRIGGER + JOY_AXIS_TRIGGER_LEFT: "ZL", TRIGGER + JOY_AXIS_TRIGGER_RIGHT: "ZR"}

static var pad := false           # a controller was touched last
static var redrawn := 0          # goes up when the caps have to be drawn anew
static var _names := XBOX
static var _running := false      # the stick was pressed: you run until you stop

var game: Node
var waiting := Callable()         # the settings want to know the next key: (is it a pad's, code)
var _pressed := {}                # triggers and stick, so that a pull counts once

func setup(owner_game: Node) -> void:
	game = owner_game
	process_mode = PROCESS_MODE_ALWAYS

# ---------- what is bound to what ----------

static func _row(id: String) -> Array:
	for row: Array in ACTIONS:
		if row[0] == id:
			return row
	return []

static func key_of(id: String) -> int:
	return int(Settings.value("keys").get(id, _row(id)[2]))

static func button_of(id: String) -> int:
	return int(Settings.value("pads").get(id, _row(id)[3]))

## Gives an action a new key or button. Whoever had it gets the old one instead.
static func bind(id: String, code: int, on_pad: bool) -> void:
	var of := button_of if on_pad else key_of
	var old: int = of.call(id)
	var all: Dictionary = (Settings.value("pads" if on_pad else "keys") as Dictionary).duplicate()
	for row: Array in ACTIONS:
		if row[0] != id and of.call(row[0]) == code:
			all[row[0]] = old
	all[id] = code
	Settings.choose("pads" if on_pad else "keys", all)
	redrawn += 1

static func forget() -> void:
	Settings.choose("keys", {})
	Settings.choose("pads", {})
	redrawn += 1

## May this key be given to something? Some are spoken for.
static func may(code: int) -> bool:
	return code != KEY_NONE and code != KEY_ESCAPE and not (code >= KEY_0 and code <= KEY_9) and not (code >= KEY_F1 and code <= KEY_F12) and not code in [KEY_META, KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_ENTER]

# ---------- what is pressed ----------

static func held(id: String) -> bool:
	if Input.is_physical_key_pressed(key_of(id) as Key) or id == "run" and _running:
		return true
	var b := button_of(id)
	if b < 0:
		return false
	for device in Input.get_connected_joypads():
		if Input.get_joy_axis(device, (b - TRIGGER) as JoyAxis) > 0.4 if b >= TRIGGER else Input.is_joy_button_pressed(device, b as JoyButton):
			return true
	return false

## A stick: 0 left, 1 right. Gentle in the middle, so you can aim.
static func stick(which: int) -> Vector2:
	var out := Vector2.ZERO
	for device in Input.get_connected_joypads():
		var at := Vector2(Input.get_joy_axis(device, (which * 2) as JoyAxis), Input.get_joy_axis(device, (which * 2 + 1) as JoyAxis))
		if at.length() > maxf(out.length(), FREE):
			out = at
	var much := clampf((out.length() - FREE) / (0.96 - FREE), 0.0, 1.0)
	return out.normalized() * much if out != Vector2.ZERO else out

static func walk() -> Vector2:
	var keys := Vector2(float(held("right")) - float(held("left")), float(held("forward")) - float(held("back")))
	var s := stick(0)
	return (keys + Vector2(s.x, -s.y)).limit_length(1.0)

static func buzz(soft: float, hard: float, seconds: float) -> void:
	if pad and Settings.value("buzz"):
		for device in Input.get_connected_joypads():
			Input.start_joy_vibration(device, soft, hard, seconds)

# ---------- what to print ----------

static func cap(text: String) -> String:
	if text == "W A S D":
		return "Left stick" if pad else " ".join(["forward", "left", "back", "right"].map(func(id: String) -> String: return key_name(key_of(id))))
	if text == "Mouse":
		return "Right stick" if pad else text
	if text == "Wheel":
		return "%s %s" % [button_name(button_of("before")), button_name(button_of("next"))] if pad else text
	if text == "1-9":
		return "Pad left, right" if pad else text
	if not CAPS.has(text):
		return text
	var id: String = CAPS[text]
	if pad and button_of(id) >= 0:
		return ("Hold " if text == "Hold click" else "") + button_name(button_of(id))
	return text if id == "clean" and key_of(id) == CLEAN else key_name(key_of(id))

## Words with keys in them: "Press {H}" names whatever does that now.
static func tell(text: String) -> String:
	if text.contains("{"):
		for name_: String in CAPS:
			text = text.replace("{%s}" % name_, cap(name_))
	return text

static func key_name(code: int) -> String:
	if code == CLEAN:
		return "Click"
	var printed := code
	if not OS.has_feature("web") and DisplayServer.get_name() != "headless":
		printed = DisplayServer.keyboard_get_label_from_physical(code as Key)      # what this board has printed there
	var out := OS.get_keycode_string((printed if printed != 0 else code) as Key)
	return {"BracketLeft": "[", "BracketRight": "]", "Comma": ",", "Period": ".", "Slash": "/", "Semicolon": ";", "Apostrophe": "'", "Minus": "-", "Equal": "=", "BackSlash": "\\", "QuoteLeft": "`"}.get(out, out)

static func button_name(code: int) -> String:
	return "" if code < 0 else _names.get(code, XBOX.get(code, "Button %d" % code))

## A cap colours itself: the four round buttons are known by it.
static func tint(text: String) -> Color:
	if not pad or _names != XBOX:
		return Color("f4ecd8")
	return {"A": Color("9fdc7c"), "B": Color("f29482"), "X": Color("8fc6f2"), "Y": Color("f5d56a")}.get(text, Color("f4ecd8"))

# ---------- turning it all into keys ----------

func _touched(is_pad: bool, device := 0) -> void:
	if is_pad:
		var name_ := Input.get_joy_name(device).to_lower()
		var names: Dictionary = SONY if name_.contains("ps") or name_.contains("sony") or name_.contains("dual") else NINTENDO if name_.contains("nintendo") or name_.contains("switch") or name_.contains("joy-con") else XBOX
		if names != _names:
			_names = names
			redrawn += 1
	if is_pad != pad:
		pad = is_pad
		redrawn += 1
		if not pad:
			_running = false
		if game != null and game.menu.visible:
			game.menu.focus()

func _send(code: int) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.device = OURS
		e.physical_keycode = code as Key
		e.keycode = code as Key
		e.pressed = down
		get_viewport().push_input(e)

func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.device != OURS:
			_key(event)
	elif event is InputEventMouseButton or event is InputEventMouseMotion and event.relative.length() > 3.0:
		_touched(false)
	elif event is InputEventJoypadButton:
		_touched(true, event.device)
		if event.pressed:
			_button(event.button_index)
	elif event is InputEventJoypadMotion:
		_motion(event)

func _key(event: InputEventKey) -> void:
	if event.pressed:
		_touched(false)
	var code := event.physical_keycode
	if waiting.is_valid():
		if event.pressed and not event.echo:
			get_viewport().set_input_as_handled()
			_answer(false, code)
		return
	if game.menu.visible:
		return
	for row: Array in ACTIONS:
		if key_of(row[0]) == code:
			if row[2] != code:
				get_viewport().set_input_as_handled()
				if event.pressed and not event.echo:
					_send(row[2])
			return
	for row: Array in ACTIONS:                   # it did something once, and does no more
		if row[2] == code:
			get_viewport().set_input_as_handled()

func _answer(on_pad: bool, code: int) -> void:
	var to := waiting
	waiting = Callable()
	to.call(on_pad, code)

func _motion(event: InputEventJoypadMotion) -> void:
	if absf(event.axis_value) > 0.5:
		_touched(true, event.device)
	if event.axis in [JOY_AXIS_TRIGGER_LEFT, JOY_AXIS_TRIGGER_RIGHT]:
		var b: int = TRIGGER + event.axis
		var down: bool = event.axis_value > (0.3 if _pressed.get(b, false) else 0.5)
		if down and not _pressed.get(b, false):
			_pressed[b] = true
			_button(b)
		_pressed[b] = down
	elif event.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:      # through lists, a push at a time
		var way: int = int(signf(event.axis_value)) if absf(event.axis_value) > (0.35 if _pressed.get(event.axis, 0) != 0 else 0.65) else 0
		if way != 0 and way != _pressed.get(event.axis, 0) and _listing():
			_send([KEY_LEFT, KEY_RIGHT][int(way > 0)] if event.axis == JOY_AXIS_LEFT_X else [KEY_UP, KEY_DOWN][int(way > 0)])
		_pressed[event.axis] = way

func _listing() -> bool:
	return not game.menu.visible and (game.shop.visible or game.chooser.visible)

func _button(b: int) -> void:
	if waiting.is_valid():
		get_viewport().set_input_as_handled()
		_answer(true, b)
		return
	if game.menu.visible:                        # its buttons know a controller themselves
		if b in [JOY_BUTTON_B, JOY_BUTTON_START]:
			_send(KEY_ESCAPE)
		return
	if game.overview.visible and b in [JOY_BUTTON_B, JOY_BUTTON_A]:
		_send(KEY_M)
		return
	if game.engaged() and ARROWS.has(b):
		_send(ARROWS[b])
		return
	if b == JOY_BUTTON_START:
		_send(KEY_ESCAPE)
		return
	if b in [JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_RIGHT] and not game.engaged():
		var by := 1 if b == JOY_BUTTON_DPAD_RIGHT else -1
		if not game.travel_on(by):
			game.switch_tool(by)
		return
	for row: Array in ACTIONS:
		if button_of(row[0]) == b:
			if row[0] == "run":
				_running = not _running
			_send(row[2])
			return

func _process(delta: float) -> void:
	if not pad or game == null:
		return
	if _running and stick(0).length() < 0.2:
		_running = false
	if get_tree().paused or game.menu.visible or game.player.frozen or game.overview.visible:
		return
	var s := stick(1)
	var much := s * s.length() * delta * float(Settings.value("stick")) * Vector2(3.1, 2.1)
	if Settings.value("flip"):
		much.y = -much.y
	game.player.turn_by(much)
