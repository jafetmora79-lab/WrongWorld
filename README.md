# Don't Wake Him

A first-person incremental cleaning game: a cursed, sleeping stone giant and the moss that covers him.
What the game is and where it is going: [GAME_BIBLE.md](GAME_BIBLE.md). Progress: [OVERHAUL_CHECKLIST.md](OVERHAUL_CHECKLIST.md).

## Play
Open `godot/` in Godot 4.7 and press play.

| | |
|---|---|
| WASD, Shift, Space | walk, run, jump |
| Mouse, left click | look, pull or rake |
| E | use the workshop bench, speak to the wizard |
| F | buy the next tool (after the first one) |
| Q | grappling rune (after your first restored part) |
| Space while falling | glide (later) |
| 1 to 9 at a cauldron | rune travel (later) |
| Right drag | look, if the mouse does not lock |
| R | return to the start |
| F5 | save now (it also saves by itself) |

## Develop
```bash
godot --headless --path godot --import
godot --headless --path godot -s res://tests/game_test.gd
python3 tools/balance.py
```
`godot/assets/prep_giant.py` rebuilds the giant's regions from `source_assets/` (needs numpy).
The previous version of the game is still in `godot/main.tscn`.
