extends CanvasLayer
## Keeps the game at sixty pictures a second. It watches how long each one really
## takes, and when the machine cannot keep up it draws fewer shadows and shells first,
## and only then a little less sharply: a soft picture is what people notice. Words and boards stay sharp, and
## nothing of the game itself changes.

const Settings := preload("res://slice/settings.gd")
const Look := preload("res://slice/look.gd")
## Each step: how sharp, and how many levels below the chosen graphics.
const STEPS := [[1.0, 0], [1.0, 1], [0.9, 1], [0.9, 2], [0.8, 2], [0.72, 2]]
const SLOW := 18.4               # milliseconds: below 54 a second
const COUNT := 40                # pictures looked at before judging
const MOST := 3700000.0          # points on the largest picture worth drawing in full
const MOST_WEB := 2100000.0      # a browser on a fine screen would draw four times that

var game: Node
var step := 0
var _times := PackedFloat32Array()
var _last := 0
var _rest := 2.0                 # seconds to let things settle before judging
var _good := 0.0                 # seconds it has gone well
var _patience := 20.0            # before trying to look better again
var _tried := false              # just went up a step: is it still smooth?
var _began := 0.0                # how slow it was before the first step down
var _words := Look.words("", 18, Look.bold())
var _show_in := 0.0

func setup(owner_game: Node) -> void:
	game = owner_game
	layer = 50
	Look.outline(_words, 6)
	_words.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	_words.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_words)
	apply()

## Puts the present step into effect.
func apply() -> void:
	if not Settings.value("steady"):
		step = 0
	var size := Vector2(get_tree().root.size)
	var most := MOST_WEB if OS.has_feature("web") else MOST
	var fits := minf(1.0, sqrt(most / maxf(size.x * size.y, 1.0)))
	var sharp := clampf(float(Settings.value("picture")) * fits * STEPS[step][0], 0.4, 1.0)
	if not is_equal_approx(get_tree().root.scaling_3d_scale, sharp):
		get_tree().root.scaling_3d_scale = sharp
	if game.quality.drop != STEPS[step][1]:
		game.quality.drop = STEPS[step][1]
		game.quality.apply()
	_words.visible = Settings.value("frames")

func _process(_delta: float) -> void:
	var now := Time.get_ticks_usec()
	var took := (now - _last) / 1000.0
	_last = now
	if took > 400.0:                             # another window, or something loading: says nothing
		_times.clear()
		return
	note(took)

## One more picture, and how many milliseconds it took.
func note(took: float) -> void:
	_rest -= took / 1000.0
	_times.append(took)
	if _times.size() < COUNT:
		return
	var sorted := _times.duplicate()
	sorted.sort()
	var usual := sorted[COUNT / 2]
	var worst := sorted[COUNT - 2]
	var span := 0.0
	for one in _times:
		span += one / 1000.0
	_times.clear()
	if _words.visible:
		_words.text = "%d a second   slowest %d ms   sharpness %d%%" % [roundi(1000.0 / usual), roundi(worst), roundi(get_tree().root.scaling_3d_scale * 100.0)]
	if _rest <= 0.0 and Settings.value("steady"):
		_judge(usual, span)

func _judge(usual: float, span: float) -> void:
	if usual > SLOW:
		_good = 0.0
		if _tried:                               # going up was too much
			_patience = minf(_patience * 2.0, 300.0)
		_tried = false
		if step == 0:
			_began = usual
		if step < STEPS.size() - 1:
			_go(step + 1)
		elif usual > _began * 0.93:              # it is not the drawing that is slow: do not spoil the picture for nothing
			_go(0)
			_rest = 120.0
		return
	_good += span
	if _tried and _good > 5.0:
		_tried = false
	if step > 0 and _good > (_patience if usual > 9.0 else 4.0):
		_go(step - 1)
		_tried = true

func _go(to: int) -> void:
	step = to
	_good = 0.0
	_rest = 0.7
	apply()
