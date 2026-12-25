extends Control
## What is for sale. You buy from Bodkin himself, at his counter, and he shows you each
## thing (slice/counter.gd): there is no other way to buy anything.

const Upgrades := preload("res://slice/upgrades.gd")
const Look := preload("res://slice/look.gd")
const Counter := preload("res://slice/counter.gd")

var game: Node
var counter := Counter.new()      # speaking to him

func setup(owner_game: Node) -> void:
	game = owner_game
	theme = Look.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visible = false
	add_child(counter)
	counter.setup(game, self)

## What the keeper has to say.
func speak(text: String) -> void:
	counter.speak(text)

func open() -> void:
	visible = true
	counter.open()

## `now`: no walking back to yourself, something else is taking the picture.
func close(now := false) -> void:
	visible = false
	counter.close(now)

func key(code: int) -> void:
	counter.key(code)

## What is for sale here, cheapest first.
func _for_sale(c: int) -> Array:
	var out: Array = []
	for row in Upgrades.goods(c):
		if c == 4 and not row.needs.all(func(n): return game.owned.has(n)):
			continue                             # the next rune for a tool you have, and no others
		if not game.owned.has(row.id) and row.get("land", 1) <= game.guardian:
			out.append(Upgrades.find(row.id))
	out.sort_custom(func(x, y): return x.price < y.price)
	return out
