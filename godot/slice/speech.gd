extends CanvasLayer
## Talking with the wizard, or whoever else has something to say to you. When you speak
## to them you turn to them and they answer in a box with their name on it, line by line. What he calls out while you work hangs in the same kind
## of box under the job at the top of the screen (`near`, which the HUD holds).

const Look := preload("res://slice/look.gd")
const Folk := preload("res://slice/folk.gd")
const Box := preload("res://slice/speech_box.gd")

var game: Node
var on := false                   # you stand and listen
var near := Box.new(560.0)
var box := Box.new(720.0, true)
var _lines: Array = []
var _then := Callable()
var _who: Node3D = null           # you talk to them; nobody: the wizard
var _shut := 1.0
var _left := 0.0                  # seconds the words in `near` still hang there
var _aside := false               # he asks which part, beside the choice itself

func setup(owner_game: Node) -> void:
	game = owner_game
	layer = 3
	var root := Control.new()
	root.theme = Look.theme()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(box)

## He says these one after another; `then` comes when you have heard the last.
func talk(lines: Array, then := Callable(), who: Node3D = null, name_ := "The wizard") -> void:
	_who = who
	box.called(name_, who == null)
	_lines = lines.duplicate()
	_then = then
	on = true
	_aside = false
	if who is Folk:
		(who as Folk).grunt()
	near.visible = false
	game.player.frozen = true
	_next()

func _next() -> void:
	var text: String = _lines.pop_front()
	box._foot.visible = true
	box.tell(text, _lines.is_empty() and not _then.is_valid())
	(_who if _who != null else game.scenery.wizard).talk(clampf(text.length() / 22.0, 1.5, 6.0))
	_settle()

## He asks something while you choose.
func aside(text: String) -> void:
	_aside = true
	box.called("The wizard", true)
	near.visible = false
	box._foot.visible = false
	box.tell(text)
	_settle()

## What he calls out while you go on with your work.
func call_out(text: String, seconds: float) -> void:
	near.tell(text)
	_left = maxf(seconds, 2.0)

func key(code: int) -> void:
	if code == KEY_ESCAPE and not _then.is_valid():
		_lines.clear()
		box.finish()
	if code in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		go_on()

func go_on() -> void:
	if not on:
		return
	if not box.said():                       # in a hurry: the whole line at once
		box.finish()
	elif not _lines.is_empty():
		_next()
	else:
		on = false
		_shut = 0.0
		box.visible = false
		game.player.frozen = false
		game._clicked = false
		if _then.is_valid():
			_then.call()

## Listening, or closed by the very press that is still held down.
func busy() -> bool:
	return on or _shut < 0.25

func _settle() -> void:
	var room := box.get_viewport_rect().size if box.is_inside_tree() else Vector2(1280, 720)
	var middle := (room.x - 430.0) / 2.0 if _aside else room.x / 2.0
	box.reset_size()
	box.position = Vector2(middle - box.size.x / 2.0, room.y - box.size.y - 34.0)

func _process(delta: float) -> void:
	_shut += delta
	_left -= delta
	if _left <= 0.0:
		near.visible = false
	near.modulate.a = clampf(_left * 3.0, 0.0, 1.0)
	if _aside and not game.chooser.visible:
		_aside = false
		box.visible = on
	if box.visible:
		_settle()
	if on:                                   # you turn to him, as you would
		var camera: Camera3D = game.player.camera
		var to: Vector3 = (_who.at("Head") + Vector3(0, 0.02, 0) if is_instance_valid(_who) else game.scenery.wizard.global_position + Vector3(0, 1.45, 0)) - camera.global_position
		var f := 1.0 - exp(-7.0 * delta)
		game.player.rotation.y = lerp_angle(game.player.rotation.y, atan2(-to.x, -to.z), f)
		camera.rotation.x = lerp_angle(camera.rotation.x, clampf(atan2(to.y, Vector2(to.x, to.z).length()), -1.0, 0.6), f)
